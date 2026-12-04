variable "aws_region" {
  description = "Región donde viven el estado y la tabla de bloqueo."
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Prefijo de nombres."
  type        = string
  default     = "tfdp"
}

variable "force_destroy" {
  description = "Ponlo en true solo cuando vayas a destruir todo el proyecto."
  type        = bool
  default     = false
}

variable "monthly_budget_usd" {
  description = "Límite del presupuesto mensual en USD."
  type        = number
  default     = 5
}

variable "budget_alert_emails" {
  description = "Correos que reciben las alertas del presupuesto. Vacío = no se crea el presupuesto."
  type        = list(string)
  default     = []
}
