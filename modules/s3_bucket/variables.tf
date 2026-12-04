variable "bucket_name" {
  description = "Nombre global y único del bucket."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.bucket_name))
    error_message = "El nombre debe tener 3-63 caracteres: minúsculas, números, puntos o guiones."
  }
}

variable "force_destroy" {
  description = "Permite borrar el bucket aunque tenga objetos. Útil en dev, peligroso en prod."
  type        = bool
  default     = false
}

variable "versioning_enabled" {
  description = "Activa el versionado de objetos."
  type        = bool
  default     = true
}

variable "kms_key_arn" {
  description = "ARN de una llave KMS. Si es null se usa SSE-S3 (AES256), que no tiene costo."
  type        = string
  default     = null
}

variable "noncurrent_version_expiration_days" {
  description = "Días que se guardan las versiones anteriores de cada objeto."
  type        = number
  default     = 30
}

variable "expiration_days" {
  description = "Si se define, borra los objetos actuales después de N días."
  type        = number
  default     = null
}

variable "tags" {
  description = "Tags adicionales del bucket."
  type        = map(string)
  default     = {}
}
