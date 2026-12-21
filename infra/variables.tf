variable "aws_region" {
  description = "AWS region to deploy resources into"
  type        = string
  default     = "eu-north-1"
}

variable "project_name" {
  description = "Prefix used for naming all AWS resources"
  type        = string
  default     = "ticket-platform"
}

variable "environment" {
  description = "Deployment environment name"
  type        = string
  default     = "dev"
}

variable "vpc_cidr" {
  description = "IP address range for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}
variable "github_owner" {
  description = "GitHub username or organization that owns the repository"
  type        = string
  default     = "raniahammad78"
}

variable "github_repo" {
  description = "GitHub repository name"
  type        = string
  default     = "aws-cloud-platform"
}
variable "alert_email" {
  description = "Optional email address to receive CloudWatch alarm alerts via SNS"
  type        = string
  default     = ""
}