# Se aplica UNA vez por cuenta, con estado local (el backend remoto aún no existe).
terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0, < 7.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project    = var.project
      Component  = "terraform-state"
      ManagedBy  = "terraform"
      Repository = "aws-terraform-data-platform"
    }
  }
}

data "aws_caller_identity" "current" {}

module "state_bucket" {
  source = "../modules/s3_bucket"

  bucket_name   = "${var.project}-tfstate-${data.aws_caller_identity.current.account_id}"
  force_destroy = var.force_destroy

  # Se guardan versiones viejas del estado para poder recuperarlo si se daña.
  versioning_enabled                 = true
  noncurrent_version_expiration_days = 90
}

# Tabla de bloqueo: evita que dos "terraform apply" escriban el mismo estado a la vez.
resource "aws_dynamodb_table" "lock" {
  name         = "${var.project}-tflock"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "LockID"

  attribute {
    name = "LockID"
    type = "S"
  }

  server_side_encryption {
    enabled = true
  }
}
