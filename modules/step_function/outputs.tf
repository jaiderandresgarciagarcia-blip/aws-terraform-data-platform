output "arn" {
  description = "ARN de la máquina de estados."
  value       = aws_sfn_state_machine.this.arn
}

output "name" {
  description = "Nombre de la máquina de estados."
  value       = aws_sfn_state_machine.this.name
}

output "role_arn" {
  description = "ARN del rol de la máquina de estados."
  value       = module.role.arn
}
