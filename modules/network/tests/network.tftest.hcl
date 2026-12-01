mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = {
      names = ["us-east-1a", "us-east-1b", "us-east-1c"]
    }
  }
}

variables {
  name = "test"
}

run "defaults_give_two_azs_and_one_shared_nat" {
  command = plan

  assert {
    condition     = length(aws_subnet.public) == 2 && length(aws_subnet.private) == 2
    error_message = "Expected one public and one private subnet in each of 2 AZs."
  }

  assert {
    condition     = length(aws_nat_gateway.main) == 1
    error_message = "Expected a single shared NAT gateway by default."
  }
}

run "prod_style_gets_a_nat_gateway_per_az" {
  command = plan

  variables {
    az_count           = 3
    single_nat_gateway = false
  }

  assert {
    condition     = length(aws_subnet.private) == 3 && length(aws_nat_gateway.main) == 3
    error_message = "Expected 3 private subnets and a NAT gateway in each AZ."
  }

  assert {
    condition     = length(aws_route_table.private) == 3
    error_message = "Expected a private route table per AZ."
  }
}

run "subnets_are_carved_from_the_vpc_range" {
  command = plan

  variables {
    vpc_cidr = "10.50.0.0/16"
  }

  assert {
    condition     = aws_subnet.public[0].cidr_block == "10.50.1.0/24" && aws_subnet.private[0].cidr_block == "10.50.10.0/24"
    error_message = "Subnet ranges should be derived from vpc_cidr."
  }
}

run "rejects_an_invalid_az_count" {
  command = plan

  variables {
    az_count = 0
  }

  expect_failures = [var.az_count]
}
