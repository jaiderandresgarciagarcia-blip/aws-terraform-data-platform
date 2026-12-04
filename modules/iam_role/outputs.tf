output "name" {
  description = "Nombre del rol."
  value       = aws_iam_role.this.name
}

output "arn" {
  description = "ARN del rol."
  value       = aws_iam_role.this.arn
}
