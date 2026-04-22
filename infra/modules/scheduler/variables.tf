variable "name" {
  description = "EventBridge rule name."
  type        = string
}

variable "description" {
  description = "EventBridge rule description."
  type        = string
  default     = ""
}

variable "schedule_expression" {
  description = "EventBridge schedule expression."
  type        = string
  default     = "rate(5 minutes)"
}

variable "lambda_arn" {
  description = "Target Lambda ARN."
  type        = string
}

variable "lambda_function_name" {
  description = "Target Lambda function name for permission binding."
  type        = string
}

variable "enabled" {
  description = "Whether the schedule is enabled."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags applied to EventBridge resources."
  type        = map(string)
  default     = {}
}
