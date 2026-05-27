variable "name_prefix" {
  type        = string
  description = "Prefix used for alarm names."
}

variable "orders_lambda_name" {
  type = string
}

variable "admin_lambda_name" {
  type = string
}

variable "api_id" {
  type = string
}

variable "api_stage_name" {
  type = string
}

variable "ecs_cluster_name" {
  type = string
}

variable "ecs_service_name" {
  type = string
}

variable "rds_instance_identifier" {
  type = string
}
