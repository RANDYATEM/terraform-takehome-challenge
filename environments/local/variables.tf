variable "environment" {
  description = "Environment name, used as a prefix for resource names"
  type        = string
}

variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "api_stage" {
  description = "API Gateway stage name"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "az_count" {
  description = "Number of availability zones to spread across"
  type        = number
  default     = 2
}

variable "single_nat_gateway" {
  description = "One shared NAT gateway (cheaper) instead of one per AZ"
  type        = bool
  default     = true
}

variable "lambda_memory_size" {
  description = "Lambda memory in MB"
  type        = number
  default     = 128
}

variable "lambda_timeout" {
  description = "Lambda timeout in seconds"
  type        = number
  default     = 10
}

variable "log_retention_days" {
  description = "How long CloudWatch logs are kept"
  type        = number
  default     = 14
}

variable "throttling_rate_limit" {
  description = "Steady-state requests per second on the API stage"
  type        = number
  default     = 50
}

variable "throttling_burst_limit" {
  description = "Burst requests on the API stage"
  type        = number
  default     = 100
}
