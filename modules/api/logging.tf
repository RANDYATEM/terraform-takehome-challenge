resource "aws_cloudwatch_log_group" "lambda" {
  name              = "/aws/lambda/${var.name}-lambda"
  retention_in_days = var.log_retention_days
}

resource "aws_cloudwatch_log_group" "api_access" {
  name              = "/aws/apigateway/${var.name}-http-api"
  retention_in_days = var.log_retention_days
}
