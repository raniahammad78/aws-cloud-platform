output "vpc_id" {
  value = aws_vpc.main.id
}

output "public_subnet_ids" {
  value = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  value = aws_subnet.private[*].id
}

output "alb_url" {
  description = "Public URL of your deployed FastAPI application"
  value       = "http://${aws_lb.main.dns_name}"
}

output "ecr_repository_url" {
  description = "AWS ECR registry URL for pushing your Docker image"
  value       = aws_ecr_repository.api.repository_url
}

output "rds_endpoint" {
  description = "Private PostgreSQL endpoint (reachable only inside the VPC)"
  value       = aws_db_instance.postgres.endpoint
}
output "github_actions_role_arn" {
  description = "IAM Role ARN to save as AWS_ROLE_ARN in GitHub Secrets"
  value       = aws_iam_role.github_actions.arn
}
output "sns_alerts_topic_arn" {
  description = "SNS Topic ARN receiving CloudWatch alarm notifications"
  value       = aws_sns_topic.alerts.arn
}