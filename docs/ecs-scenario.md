# ECS scenario: running this service on ECS

## Assumptions

- A containerised web API on ECS Fargate behind an Application Load Balancer.
- Users are in North America, so traffic is busy on weekdays from about 7am Eastern to 7pm Pacific and quiet overnight and on weekends.
- Unexpected spikes happen on top of that pattern (a campaign, a customer batch job, a retry storm).
- Three environments (local, staging, prod), built from the same Terraform modules as this repo.

## 1. Environment setup

- **One AWS account per environment** (staging and prod at minimum), under AWS Organizations. A mistake in staging cannot touch prod, and IAM boundaries are simple.
- **Same modules, different tfvars.** An `ecs-service` module sits next to the `network` module and takes size, scaling limits and log retention as variables. Each environment folder has its own tfvars and its own S3 state key.
- **Network:** private subnets for tasks, public subnets for the ALB only. Prod spans 3 AZs. Staging uses 2 AZs and one NAT gateway to save cost.
- **Images:** built once in CI, pushed to ECR, tagged with the git SHA (immutable tags). The same image is promoted from staging to prod, never rebuilt.
- **IAM:** a task execution role (pull image, write logs) and a separate task role holding only what the app needs. No shared admin roles.
- **Secrets:** SSM Parameter Store or Secrets Manager, injected as task definition `secrets`, so values never appear in tfvars, state or the image.

## 2. Monitoring and alerting

What I would watch:

- **ALB:** 5xx rate, target response time (p95 and p99), request count, healthy host count.
- **ECS:** running tasks versus desired tasks, CPU and memory utilisation (Container Insights), task restarts.
- **App:** structured JSON logs in CloudWatch Logs with retention set, plus error-rate metrics from log filters.
- **Outside-in:** a synthetic check (CloudWatch Synthetics) hitting a health endpoint every minute from outside the VPC.

How I would alert:

- **Page a human for symptoms:** 5xx rate above 2% for 5 minutes, p95 latency above the target for 10 minutes, zero healthy targets, synthetic check failing.
- **Ticket or Slack for causes:** CPU above 80% for a long period, memory creeping up, tasks restarting, scaling stuck at max.
- Alarms go to SNS, then to PagerDuty (pages) and Slack (everything else). Every page has a runbook link.
- **Deployments:** ECS deployment circuit breaker with rollback on, so a bad release stops itself.
- One dashboard per environment: traffic, errors, latency, task count, CPU and memory on one screen.

## 3. Metrics and autoscaling

The load is predictable most of the time and unpredictable occasionally, so I would use both scheduled and reactive scaling.

- **Scheduled scaling for the workday.** Raise minimum capacity before people arrive and lower it after they leave. Weekdays only.
- **Target tracking for the day-to-day.** Scale on `ALBRequestCountPerTarget`, because it reacts to real demand. Keep CPU target tracking alongside it as a safety net. Whichever asks for more tasks wins.
- **Fast out, slow in.** Short scale-out cooldown, long scale-in cooldown (about 10 minutes), so a spike does not cause scale-in and scale-out flapping.
- **Headroom for spikes.** A new Fargate task takes one to two minutes to start. So the target is set so tasks run at about 50 to 60% of capacity, which absorbs a sudden jump while new tasks start.
- **Hard limits.** A maximum capacity caps cost and protects downstream systems (databases, third-party APIs). Hitting the maximum raises an alert.
- **Prove it.** Load test staging with a ramp and a sudden spike before trusting the numbers.

```hcl
resource "aws_appautoscaling_target" "service" {
service_namespace = "ecs"
resource_id = "service/${var.cluster_name}/${var.service_name}"
scalable_dimension = "ecs:service:DesiredCount"
min_capacity = var.min_tasks
max_capacity = var.max_tasks
}

resource "aws_appautoscaling_policy" "requests" {
name = "requests-per-target"
policy_type = "TargetTrackingScaling"
service_namespace = aws_appautoscaling_target.service.service_namespace
resource_id = aws_appautoscaling_target.service.resource_id
scalable_dimension = aws_appautoscaling_target.service.scalable_dimension

target_tracking_scaling_policy_configuration {
target_value = 400
scale_out_cooldown = 60
scale_in_cooldown = 600
predefined_metric_specification {
predefined_metric_type = "ALBRequestCountPerTarget"
resource_label = var.alb_resource_label
}
}
}

resource "aws_appautoscaling_scheduled_action" "workday_start" {
name = "workday-start"
service_namespace = aws_appautoscaling_target.service.service_namespace
resource_id = aws_appautoscaling_target.service.resource_id
scalable_dimension = aws_appautoscaling_target.service.scalable_dimension
schedule = "cron(0 6 ? * MON-FRI *)"
timezone = "America/Toronto"

scalable_target_action {
min_capacity = var.workday_min_tasks
max_capacity = var.max_tasks
}
}
```

A matching `workday_end` action at 10:30pm Eastern puts the minimum back to the off-hours value.

Cost: Fargate Spot for staging, and a Compute Savings Plan for the steady prod baseline.

## 4. Local development workflow

- `docker compose up` runs the app, built from the same Dockerfile as prod, next to an AWS emulator (MiniStack, as in this repo) for the AWS services it talks to.
- Source is mounted into the container for fast reload, and configuration comes from environment variables that match the task definition names.
- The local Terraform environment (`environments/local`) runs against the emulator, so infrastructure changes can be tried without an AWS account.
- Tests and linting run locally with the same commands CI uses.

## 5. CI and delivery

On every pull request:

1. `terraform fmt -check`, `validate` for every environment, and `terraform test` for the modules.
2. Security and lint scans (tflint, trivy or checkov, and an image vulnerability scan).
3. `terraform plan` for staging and prod, posted to the PR so the reviewer sees what would change.
4. Build the image and run unit tests.

On merge to main:

1. Build, scan and push the image to ECR, tagged with the git SHA.
2. Deploy to staging automatically (GitHub OIDC role, no stored AWS keys), then run a smoke test.
3. Prod needs a manual approval, then deploys the same image with a rolling deployment and the circuit breaker on.
4. Rollback is redeploying the previous task definition revision.

Infrastructure changes (`terraform apply`) go through their own pipeline with approval, separate from application deploys, so a code release never changes infrastructure by accident.

## Trade-offs and what I would do next

- Fargate costs more per CPU than EC2 but removes node patching and capacity planning. For a small team this is the right trade.
- Scheduled scaling needs a review every few months as usage patterns change. Predictive scaling could take over later.
- Next steps: tracing (X-Ray or OpenTelemetry), SLOs with error budgets, WAF in front of the ALB, and multi-region failover if the business needs it.
