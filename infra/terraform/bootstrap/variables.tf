variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "eu-central-1"
}

variable "project" {
  description = "Project name used as a prefix for bootstrap resources"
  type        = string
  default     = "keycloak-identity-demo"
}

variable "state_bucket_name" {
  description = "Name of the S3 bucket for Terraform remote state"
  type        = string
}

variable "lock_table_name" {
  description = "Name of the DynamoDB table for Terraform state locking"
  type        = string
  default     = "terraform-state-lock"
}

variable "github_org" {
  description = "GitHub organisation name used in the OIDC trust policy"
  type        = string
}

variable "github_repo" {
  description = "GitHub repository name used in the OIDC trust policy"
  type        = string
  default     = "keycloak-identity-authorization-demo"
}
