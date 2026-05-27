variable "name_prefix" {
  type        = string
  description = "Prefix used for Keycloak ECS resources."
}

variable "vpc_id" {
  type = string
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "private_app_subnet_ids" {
  type = list(string)
}

variable "private_db_subnet_ids" {
  type = list(string)
}

variable "alb_security_group_id" {
  type = string
}

variable "ecs_security_group_id" {
  type = string
}

variable "rds_security_group_id" {
  type = string
}

variable "frontend_base_url" {
  type        = string
  description = "Frontend CloudFront base URL for Keycloak redirect URIs."
}

variable "api_audience" {
  type        = string
  description = "Audience that Keycloak injects into access tokens."
}

variable "keycloak_image_uri" {
  type        = string
  description = "Optional explicit Keycloak image URI."
  default     = ""
}

variable "keycloak_admin_username" {
  type = string
}

variable "keycloak_admin_password" {
  type      = string
  sensitive = true
}

variable "db_username" {
  type = string
}

variable "db_password" {
  type      = string
  sensitive = true

  validation {
    condition     = length(var.db_password) >= 8
    error_message = "db_password must be at least 8 characters for RDS PostgreSQL."
  }
}

variable "db_engine_version" {
  type        = string
  description = "PostgreSQL engine version for RDS."
  default     = "16"
}
