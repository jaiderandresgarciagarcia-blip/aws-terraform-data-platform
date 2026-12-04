variable "project" {
  description = "Prefijo de nombres de recursos."
  type        = string
}

variable "environment" {
  description = "Ambiente: dev, qa o prod."
  type        = string

  validation {
    condition     = contains(["dev", "qa", "prod"], var.environment)
    error_message = "El ambiente debe ser dev, qa o prod."
  }
}

variable "required_columns" {
  description = "Columnas que debe traer el encabezado del CSV."
  type        = list(string)
}

variable "max_file_size_mb" {
  description = "Tamaño máximo aceptado del archivo."
  type        = number
  default     = 50
}

variable "lambda_memory_mb" {
  description = "Memoria de las Lambdas."
  type        = number
  default     = 128
}

variable "log_retention_days" {
  description = "Retención de logs en CloudWatch."
  type        = number
  default     = 7
}

variable "sfn_log_level" {
  description = "Nivel de logs de Step Functions."
  type        = string
  default     = "ERROR"
}

variable "force_destroy" {
  description = "Permite que terraform destroy borre buckets con objetos."
  type        = bool
  default     = false
}

variable "raw_expiration_days" {
  description = "Días que se guardan los archivos en raw. null = sin expiración."
  type        = number
  default     = null
}
