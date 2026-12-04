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

data "archive_file" "package" {
  type        = "zip"
  source_dir  = var.source_dir
  output_path = "${path.root}/.build/${var.function_name}.zip"
  excludes    = ["__pycache__", "**/__pycache__/**", "*.pyc"]
}

# El log group se crea antes que la función para controlar la retención
# (si lo crea Lambda queda con retención infinita y fuera de Terraform).
resource "aws_cloudwatch_log_group" "this" {
  name              = "/aws/lambda/${var.function_name}"
  retention_in_days = var.log_retention_days
  tags              = var.tags
}

module "role" {
  source = "../iam_role"

  name             = "${var.function_name}-role"
  description      = "Rol de ejecución de la Lambda ${var.function_name}"
  trusted_services = ["lambda.amazonaws.com"]
  tags             = var.tags

  policy_statements = concat(
    [
      {
        sid       = "WriteOwnLogs"
        actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        resources = ["${aws_cloudwatch_log_group.this.arn}:*"]
      }
    ],
    var.policy_statements,
  )
}

resource "aws_lambda_function" "this" {
  function_name    = var.function_name
  description      = var.description
  role             = module.role.arn
  runtime          = var.runtime
  handler          = var.handler
  architectures    = [var.architecture]
  memory_size      = var.memory_size
  timeout          = var.timeout
  filename         = data.archive_file.package.output_path
  source_code_hash = data.archive_file.package.output_base64sha256

  environment {
    variables = var.environment_variables
  }

  logging_config {
    log_format = "Text"
    log_group  = aws_cloudwatch_log_group.this.name
  }

  tags = var.tags

  depends_on = [aws_cloudwatch_log_group.this]
}
