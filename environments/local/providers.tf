# The local environment always talks to the MiniStack emulator, never to real AWS.
variable "emulator_endpoint" {
  description = "URL of the local AWS emulator"
  type        = string
  default     = "http://localhost:4566"
}

provider "aws" {
  region                      = var.region
  access_key                  = "test"
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_metadata_api_check     = true

  endpoints {
    s3           = var.emulator_endpoint
    dynamodb     = var.emulator_endpoint
    ec2          = var.emulator_endpoint
    sts          = var.emulator_endpoint
    iam          = var.emulator_endpoint
    lambda       = var.emulator_endpoint
    apigateway   = var.emulator_endpoint
    apigatewayv2 = var.emulator_endpoint
    cloudwatch   = var.emulator_endpoint
    logs         = var.emulator_endpoint
  }

  default_tags {
    tags = {
      Environment = var.environment
      Project     = "build-id-api"
      ManagedBy   = "terraform"
    }
  }
}
