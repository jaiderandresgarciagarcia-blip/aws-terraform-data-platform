terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0, < 7.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = ">= 2.4, < 3.0"
    }
  }
}

data "aws_caller_identity" "current" {}

locals {
  name_prefix = "${var.project}-${var.environment}"
  account_id  = data.aws_caller_identity.current.account_id
  lambda_src  = "${path.module}/../../src/lambdas"
}

module "raw_bucket" {
  source = "../s3_bucket"

  bucket_name     = "${local.name_prefix}-raw-${local.account_id}"
  force_destroy   = var.force_destroy
  expiration_days = var.raw_expiration_days
}

module "processed_bucket" {
  source = "../s3_bucket"

  bucket_name   = "${local.name_prefix}-processed-${local.account_id}"
  force_destroy = var.force_destroy
}

module "validate_lambda" {
  source = "../lambda_function"

  function_name      = "${local.name_prefix}-validate-csv"
  description        = "Valida encabezado, tamaño y filas de un CSV en el bucket raw"
  source_dir         = "${local.lambda_src}/validate_csv"
  handler            = "validate_csv.handler"
  memory_size        = var.lambda_memory_mb
  log_retention_days = var.log_retention_days

  environment_variables = {
    REQUIRED_COLUMNS    = join(",", var.required_columns)
    MAX_FILE_SIZE_BYTES = tostring(var.max_file_size_mb * 1024 * 1024)
  }

  # Solo lee objetos del bucket raw.
  policy_statements = [
    {
      sid       = "ReadRawObjects"
      actions   = ["s3:GetObject"]
      resources = ["${module.raw_bucket.arn}/*"]
    }
  ]
}

module "move_lambda" {
  source = "../lambda_function"

  function_name      = "${local.name_prefix}-move-object"
  description        = "Copia un objeto validado de raw a processed"
  source_dir         = "${local.lambda_src}/move_object"
  handler            = "move_object.handler"
  memory_size        = var.lambda_memory_mb
  log_retention_days = var.log_retention_days

  environment_variables = {
    DEST_BUCKET = module.processed_bucket.id
    DEST_PREFIX = "validated/"
  }

  # CopyObject necesita leer el origen (y sus tags) y escribir el destino (y sus tags).
  policy_statements = [
    {
      sid       = "ReadRawObjects"
      actions   = ["s3:GetObject", "s3:GetObjectTagging"]
      resources = ["${module.raw_bucket.arn}/*"]
    },
    {
      sid       = "WriteProcessedObjects"
      actions   = ["s3:PutObject", "s3:PutObjectTagging"]
      resources = ["${module.processed_bucket.arn}/validated/*"]
    }
  ]
}

module "state_machine" {
  source = "../step_function"

  name               = "${local.name_prefix}-csv-pipeline"
  log_level          = var.sfn_log_level
  log_retention_days = var.log_retention_days
  lambda_arns        = [module.validate_lambda.arn, module.move_lambda.arn]

  definition = templatefile("${path.module}/templates/csv_pipeline.asl.json", {
    validate_lambda_arn = module.validate_lambda.arn
    move_lambda_arn     = module.move_lambda.arn
  })
}
