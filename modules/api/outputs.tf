output "api_id" {
  description = "ID of the API Gateway"
  value       = aws_apigatewayv2_api.this.id
}

output "stage_name" {
  description = "Name of the deployed stage"
  value       = aws_apigatewayv2_stage.this.name
}

output "invoke_url" {
  description = "Invoke URL of the stage (real AWS endpoint format)"
  value       = aws_apigatewayv2_stage.this.invoke_url
}

output "lambda_function_name" {
  description = "Name of the Lambda function"
  value       = aws_lambda_function.api.function_name
}

output "lambda_role_arn" {
  description = "ARN of the Lambda execution role"
  value       = aws_iam_role.lambda.arn
}
