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
