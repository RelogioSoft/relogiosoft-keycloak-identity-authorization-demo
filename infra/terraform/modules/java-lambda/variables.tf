variable "name_prefix" {
  type        = string
  description = "Name prefix for Lambda IAM and log resources."
}

variable "function_name" {
  type        = string
  description = "Actual Lambda function name."
}

variable "artifact_path" {
  type        = string
  description = "Absolute path to the shaded Java Lambda jar."
}

variable "handler" {
  type        = string
  description = "Lambda handler."
}

variable "memory_size" {
  type        = number
  description = "Lambda memory size."
}

variable "timeout_seconds" {
  type        = number
  description = "Lambda timeout in seconds."
}
