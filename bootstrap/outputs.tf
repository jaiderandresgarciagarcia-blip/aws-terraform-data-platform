output "state_bucket" {
  description = "Bucket del estado remoto."
  value       = module.state_bucket.id
}

output "lock_table" {
  description = "Tabla DynamoDB de bloqueo."
  value       = aws_dynamodb_table.lock.name
}

output "backend_hcl" {
  description = "Contenido para envs/<ambiente>/backend.hcl (cambia la key por ambiente)."
  value       = <<-EOT
    bucket         = "${module.state_bucket.id}"
    key            = "<ambiente>/terraform.tfstate"
    region         = "${var.aws_region}"
    dynamodb_table = "${aws_dynamodb_table.lock.name}"
    encrypt        = true
  EOT
}
