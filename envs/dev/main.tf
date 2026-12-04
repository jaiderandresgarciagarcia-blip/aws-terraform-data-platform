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

  # Configuración parcial: bucket, key y tabla vienen de backend.hcl
  # (terraform init -backend-config=backend.hcl).
  backend "s3" {}
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project
      Environment = var.environment
      ManagedBy   = "terraform"
      Repository  = "aws-terraform-data-platform"
    }
  }
}

module "csv_pipeline" {
  source = "../../modules/csv_pipeline"

  project             = var.project
  environment         = var.environment
  required_columns    = var.required_columns
  max_file_size_mb    = var.max_file_size_mb
  lambda_memory_mb    = var.lambda_memory_mb
  log_retention_days  = var.log_retention_days
  sfn_log_level       = var.sfn_log_level
  force_destroy       = var.force_destroy
  raw_expiration_days = var.raw_expiration_days
}
