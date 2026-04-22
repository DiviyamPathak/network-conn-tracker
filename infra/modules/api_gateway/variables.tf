variable "name" {
  description = "API Gateway name."
  type        = string
}

variable "description" {
  description = "API Gateway description."
  type        = string
  default     = ""
}

variable "routes" {
  description = "Map of HTTP API routes to Lambda integrations."
  type = map(object({
    route_key            = string
    lambda_invoke_arn    = string
    lambda_function_name = string
  }))
}

variable "cors_allow_origins" {
  description = "Allowed CORS origins."
  type        = list(string)
  default     = ["*"]
}

variable "cors_allow_methods" {
  description = "Allowed CORS methods."
  type        = list(string)
  default     = ["GET", "POST", "OPTIONS"]
}

variable "cors_allow_headers" {
  description = "Allowed CORS headers."
  type        = list(string)
  default     = ["content-type"]
}

variable "cors_max_age" {
  description = "CORS preflight cache duration in seconds."
  type        = number
  default     = 300
}

variable "integration_timeout_milliseconds" {
  description = "Lambda integration timeout in milliseconds."
  type        = number
  default     = 10000
}

variable "throttling_burst_limit" {
  description = "Default route throttling burst limit."
  type        = number
  default     = 50
}

variable "throttling_rate_limit" {
  description = "Default route throttling rate limit."
  type        = number
  default     = 25
}

variable "detailed_metrics_enabled" {
  description = "Enable detailed CloudWatch metrics for the default stage."
  type        = bool
  default     = false
}

variable "log_retention_in_days" {
  description = "CloudWatch access log retention in days."
  type        = number
  default     = 14
}

variable "tags" {
  description = "Tags applied to API Gateway resources."
  type        = map(string)
  default     = {}
}
