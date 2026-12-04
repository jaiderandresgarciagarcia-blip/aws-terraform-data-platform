output "raw_bucket" {
  value = module.csv_pipeline.raw_bucket
}

output "processed_bucket" {
  value = module.csv_pipeline.processed_bucket
}

output "state_machine_arn" {
  value = module.csv_pipeline.state_machine_arn
}

output "lambda_functions" {
  value = module.csv_pipeline.lambda_functions
}
