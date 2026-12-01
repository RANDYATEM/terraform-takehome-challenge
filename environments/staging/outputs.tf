output "api_url" {
  description = "URL to call the API"
  value       = module.api.invoke_url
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
