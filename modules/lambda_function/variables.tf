variable "function_name" {
  description = "Nombre de la función."
  type        = string
}

variable "description" {
  description = "Descripción de la función."
  type        = string
  default     = ""
}

variable "source_dir" {
  description = "Carpeta con el código; se empaqueta en un zip."
  type        = string
}

variable "handler" {
  description = "Handler en formato modulo.funcion."
  type        = string
}

variable "runtime" {
  description = "Runtime de Lambda."
  type        = string
  default     = "python3.12"

  validation {
    condition     = can(regex("^python3\\.[0-9]+$", var.runtime))
    error_message = "Este módulo está pensado para runtimes de Python (python3.x)."
  }
}

variable "architecture" {
  description = "arm64 (Graviton) es ~20% más barato que x86_64 por GB-segundo."
  type        = string
  default     = "arm64"

  validation {
    condition     = contains(["arm64", "x86_64"], var.architecture)
    error_message = "Debe ser arm64 o x86_64."
  }
}

variable "memory_size" {
  description = "Memoria en MB."
  type        = number
  default     = 128
}

variable "timeout" {
  description = "Tiempo máximo en segundos."
  type        = number
  default     = 30
}

variable "environment_variables" {
  description = "Variables de entorno de la función."
  type        = map(string)
  default     = {}
}

variable "policy_statements" {
  description = "Permisos extra del rol, además de escribir en su propio log group."
  type = list(object({
    sid       = string
    effect    = optional(string, "Allow")
    actions   = list(string)
    resources = list(string)
  }))
  default = []
}

variable "log_retention_days" {
  description = "Retención de logs en CloudWatch."
  type        = number
  default     = 14
}

variable "tags" {
  description = "Tags de los recursos."
  type        = map(string)
  default     = {}
}
