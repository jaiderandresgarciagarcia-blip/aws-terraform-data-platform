output "function_name" {
  description = "Nombre de la función."
  value       = aws_lambda_function.this.function_name
}

output "arn" {
  description = "ARN de la función."
  value       = aws_lambda_function.this.arn
}

output "role_arn" {
  description = "ARN del rol de ejecución."
  value       = module.role.arn
}

output "log_group_name" {
  description = "Log group de la función."
  value       = aws_cloudwatch_log_group.this.name
}
