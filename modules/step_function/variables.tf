variable "name" {
  description = "Nombre de la máquina de estados."
  type        = string
}

variable "definition" {
  description = "Definición en Amazon States Language (JSON)."
  type        = string

  validation {
    condition     = can(jsondecode(var.definition))
    error_message = "La definición debe ser un JSON válido."
  }
}

variable "type" {
  description = "STANDARD (auditable, cobra por transición) o EXPRESS (alto volumen, cobra por duración)."
  type        = string
  default     = "STANDARD"

  validation {
    condition     = contains(["STANDARD", "EXPRESS"], var.type)
    error_message = "Debe ser STANDARD o EXPRESS."
  }
}

variable "lambda_arns" {
  description = "Lambdas que la máquina de estados puede invocar."
  type        = list(string)
  default     = []
}

variable "extra_policy_statements" {
  description = "Permisos adicionales, por ejemplo para integraciones directas con otros servicios."
  type = list(object({
    sid       = string
    effect    = optional(string, "Allow")
    actions   = list(string)
    resources = list(string)
  }))
  default = []
}

variable "log_level" {
  description = "Nivel de logs: ALL, ERROR, FATAL u OFF."
  type        = string
  default     = "ERROR"

  validation {
    condition     = contains(["ALL", "ERROR", "FATAL", "OFF"], var.log_level)
    error_message = "Debe ser ALL, ERROR, FATAL u OFF."
  }
}

variable "include_execution_data" {
  description = "Incluye la entrada/salida de cada paso en los logs. Evitar si hay datos sensibles."
  type        = bool
  default     = false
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
