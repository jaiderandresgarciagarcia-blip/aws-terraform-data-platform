variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "project" {
  type    = string
  default = "tfdp"
}

variable "environment" {
  type = string
}

variable "required_columns" {
  type = list(string)
}

variable "max_file_size_mb" {
  type = number
}

variable "lambda_memory_mb" {
  type = number
}

variable "log_retention_days" {
  type = number
}

variable "sfn_log_level" {
  type = string
}

variable "force_destroy" {
  type = bool
}

variable "raw_expiration_days" {
  type    = number
  default = null
}
