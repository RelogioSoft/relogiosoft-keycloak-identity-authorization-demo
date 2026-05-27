variable "name_prefix" {
  type        = string
  description = "Name prefix for API Gateway resources."
}

variable "allowed_origin" {
  type        = string
  description = "Only allowed browser origin for CORS."
}

variable "jwt_issuer" {
  type        = string
  description = "JWT issuer URL for the API Gateway authorizer."
}

variable "jwt_audience" {
  type        = string
  description = "Expected JWT audience for the API Gateway authorizer."
}

variable "orders_lambda_invoke_arn" {
  type        = string
  description = "Orders Lambda invoke ARN."
}

variable "orders_lambda_name" {
  type        = string
  description = "Orders Lambda function name."
}

variable "admin_lambda_invoke_arn" {
  type        = string
  description = "Admin Lambda invoke ARN."
}

variable "admin_lambda_name" {
  type        = string
  description = "Admin Lambda function name."
}
