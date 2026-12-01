output "api_url" {
  description = "URL to call the API on the local emulator"
  value       = format("%s/_aws/execute-api/%s/%s", var.emulator_endpoint, module.api.api_id, module.api.stage_name)
}

output "api_id" {
  description = "ID of the API Gateway"
  value       = module.api.api_id
}

output "vpc_id" {
  description = "ID of the VPC"
  value       = module.network.vpc_id
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = module.network.private_subnet_ids
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = module.network.public_subnet_ids
}
