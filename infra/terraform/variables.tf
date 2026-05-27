variable "aws_region" {
  type        = string
  description = "AWS region for all resources."
  default     = "eu-central-1"
}

variable "environment" {
  type        = string
  description = "Deployment environment name."
  default     = "dev"
}

variable "name_prefix" {
  type        = string
  description = "Logical name prefix shared by AWS resources."
  default     = "keycloak-identity-demo"
}

variable "orders_lambda_artifact_path" {
  type        = string
  description = "Path to the built orders Lambda shaded jar, relative to infra/terraform."
  default     = "../../backend/orders-lambda/target/orders-lambda.jar"
}

variable "admin_lambda_artifact_path" {
  type        = string
  description = "Path to the built admin Lambda shaded jar, relative to infra/terraform."
  default     = "../../backend/admin-lambda/target/admin-lambda.jar"
}

variable "keycloak_image_uri" {
  type        = string
  description = "Optional full container image URI for Keycloak. If empty, the module uses its ECR repo with the latest tag."
  default     = ""
}

variable "keycloak_admin_username" {
  type        = string
  description = "Initial Keycloak admin username."
  default     = "admin"
}

variable "keycloak_admin_password" {
  type        = string
  description = "Initial Keycloak admin password."
  sensitive   = true
}

variable "keycloak_db_username" {
  type        = string
  description = "RDS PostgreSQL username for Keycloak."
  default     = "keycloak"
}

variable "keycloak_db_password" {
  type        = string
  description = "RDS PostgreSQL password for Keycloak (minimum 8 characters)."
  sensitive   = true

  validation {
    condition     = length(var.keycloak_db_password) >= 8
    error_message = "keycloak_db_password must be at least 8 characters for RDS PostgreSQL."
  }
}

variable "keycloak_db_engine_version" {
  type        = string
  description = "RDS PostgreSQL engine version for Keycloak (major-only recommended, for example 16)."
  default     = "16"
}

variable "api_audience" {
  type        = string
  description = "Audience claim that API Gateway validates and Keycloak emits."
  default     = "api"
}

variable "deploy_api_http" {
  type        = bool
  description = "Whether to create the API Gateway HTTP API and its JWT authorizer."
  default     = false
}

variable "lambda_memory_mb" {
  type        = number
  description = "Memory size for the business Java Lambdas."
  default     = 1024
}

variable "lambda_timeout_seconds" {
  type        = number
  description = "Timeout for the business Java Lambdas."
  default     = 15
}
