output "raw_bucket" {
  description = "Bucket de entrada."
  value       = module.raw_bucket.id
}

output "processed_bucket" {
  description = "Bucket de salida."
  value       = module.processed_bucket.id
}

output "state_machine_arn" {
  description = "ARN de la máquina de estados."
  value       = module.state_machine.arn
}

output "lambda_functions" {
  description = "Nombres de las Lambdas."
  value = {
    validate = module.validate_lambda.function_name
    move     = module.move_lambda.function_name
  }
}
