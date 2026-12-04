variable "name" {
  description = "Nombre del rol."
  type        = string
}

variable "description" {
  description = "Descripción del rol."
  type        = string
  default     = "Rol administrado por Terraform"
}

variable "trusted_services" {
  description = "Servicios que pueden asumir el rol, por ejemplo lambda.amazonaws.com."
  type        = list(string)

  validation {
    condition     = length(var.trusted_services) > 0 && alltrue([for s in var.trusted_services : endswith(s, ".amazonaws.com")])
    error_message = "Debe haber al menos un servicio y todos deben terminar en .amazonaws.com."
  }
}

variable "policy_statements" {
  description = "Permisos del rol. No se aceptan comodines totales en acciones (\"*\")."
  type = list(object({
    sid       = string
    effect    = optional(string, "Allow")
    actions   = list(string)
    resources = list(string)
  }))
  default = []

  validation {
    condition = alltrue([
      for s in var.policy_statements : !contains(s.actions, "*")
    ])
    error_message = "Una política con acción \"*\" rompe el mínimo privilegio."
  }
}

variable "tags" {
  description = "Tags del rol."
  type        = map(string)
  default     = {}
}
