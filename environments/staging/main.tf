module "network" {
  source = "../../modules/network"

  name               = var.environment
  vpc_cidr           = var.vpc_cidr
  az_count           = var.az_count
  single_nat_gateway = var.single_nat_gateway
}

module "api" {
  source = "../../modules/api"

  name       = var.environment
  stage_name = var.api_stage
  source_dir = "${path.root}/../../code"

  vpc_id     = module.network.vpc_id
  subnet_ids = module.network.private_subnet_ids

  memory_size            = var.lambda_memory_size
  timeout                = var.lambda_timeout
  log_retention_days     = var.log_retention_days
  throttling_rate_limit  = var.throttling_rate_limit
  throttling_burst_limit = var.throttling_burst_limit
}
