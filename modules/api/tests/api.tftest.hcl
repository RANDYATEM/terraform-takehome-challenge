mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

mock_provider "archive" {}

variables {
  name       = "test"
  stage_name = "dev"
  source_dir = "../../code"
  vpc_id     = "vpc-12345"
  subnet_ids = ["subnet-a", "subnet-b"]
}

run "names_use_the_environment_prefix" {
  command = plan

  assert {
    condition     = aws_lambda_function.api.function_name == "test-lambda"
    error_message = "Lambda name should be prefixed with the environment name."
  }

  assert {
    condition     = aws_apigatewayv2_stage.this.name == "dev"
    error_message = "Stage name should come from stage_name."
  }

  assert {
    condition     = aws_cloudwatch_log_group.lambda.name == "/aws/lambda/test-lambda"
    error_message = "Log group must match the function name."
  }
}

run "defaults_are_conservative" {
  command = plan

  assert {
    condition     = aws_lambda_function.api.memory_size == 128 && aws_lambda_function.api.timeout == 10
    error_message = "Unexpected Lambda defaults."
  }

  assert {
    condition     = aws_cloudwatch_log_group.lambda.retention_in_days == 14
    error_message = "Logs should expire by default."
  }

  assert {
    condition     = aws_apigatewayv2_stage.this.default_route_settings[0].throttling_rate_limit == 50
    error_message = "The API stage should be throttled by default."
  }
}

run "lambda_spans_every_subnet_it_is_given" {
  command = plan

  assert {
    condition     = length(aws_lambda_function.api.vpc_config[0].subnet_ids) == 2
    error_message = "Lambda should use all provided subnets for availability."
  }
}

run "lambda_only_allows_https_out" {
  command = plan

  assert {
    condition     = alltrue([for r in aws_security_group.lambda.egress : r.from_port == 443 && r.to_port == 443])
    error_message = "Lambda security group egress should be HTTPS only."
  }
}

run "overrides_are_applied" {
  command = plan

  variables {
    memory_size        = 512
    log_retention_days = 90
  }

  assert {
    condition     = aws_lambda_function.api.memory_size == 512 && aws_cloudwatch_log_group.lambda.retention_in_days == 90
    error_message = "Variable overrides were not applied."
  }
}
