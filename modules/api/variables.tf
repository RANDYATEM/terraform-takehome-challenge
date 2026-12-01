variable "name" {
  description = "Prefix used in resource names, for example local, staging or prod"
  type        = string
}

variable "stage_name" {
  description = "API Gateway stage name"
  type        = string
}

variable "source_dir" {
  description = "Path to the Lambda source code directory"
  type        = string
}

variable "vpc_id" {
  description = "VPC the Lambda runs in"
  type        = string
}

variable "subnet_ids" {
  description = "Private subnets the Lambda runs in (use more than one for availability)"
  type        = list(string)
}

variable "runtime" {
  description = "Lambda runtime"
  type        = string
  default     = "nodejs22.x"
}

variable "memory_size" {
  description = "Lambda memory in MB"
  type        = number
  default     = 128
}

variable "timeout" {
  description = "Lambda timeout in seconds"
  type        = number
  default     = 10
}

variable "environment_variables" {
  description = "Plain (non-secret) environment variables for the Lambda"
  type        = map(string)
  default     = {}
}

variable "log_retention_days" {
  description = "How long CloudWatch logs are kept"
  type        = number
  default     = 14
}

variable "throttling_rate_limit" {
  description = "Steady-state requests per second allowed on the stage"
  type        = number
  default     = 50
}

variable "throttling_burst_limit" {
  description = "Burst requests allowed on the stage"
  type        = number
  default     = 100
}
