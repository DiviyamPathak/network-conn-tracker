variable "project_name" {
  description = "Project name used for resource naming."
  type        = string
  default     = "network-latency-tracker"
}

variable "environment" {
  description = "Deployment environment name, for example dev or prod."
  type        = string
}

variable "lambda_source_root" {
  description = "Absolute path to the directory containing Lambda source folders. Leave empty when applying from infra/."
  type        = string
  default     = ""
}

variable "lambda_runtime" {
  description = "Python runtime for Lambda functions."
  type        = string
  default     = "python3.12"
}

variable "lambda_memory_size" {
  description = "Memory size in MB for request/response Lambda functions."
  type        = number
  default     = 128
}

variable "ping_lambda_memory_size" {
  description = "Memory size in MB for the scheduled ping Lambda."
  type        = number
  default     = 256
}

variable "api_lambda_timeout_seconds" {
  description = "Timeout in seconds for API-facing Lambda functions."
  type        = number
  default     = 10
}

variable "ping_lambda_timeout_seconds" {
  description = "Timeout in seconds for the scheduled ping Lambda."
  type        = number
  default     = 120
}

variable "request_timeout_seconds" {
  description = "Per-endpoint HTTP timeout for latency checks."
  type        = number
  default     = 5
}

variable "ping_max_workers" {
  description = "Maximum parallel HTTP checks performed by the scheduled Lambda."
  type        = number
  default     = 10
}

variable "ping_user_agent" {
  description = "User-Agent header used by the scheduled latency collector."
  type        = string
  default     = "network-latency-tracker/1.0"
}

variable "schedule_expression" {
  description = "EventBridge schedule expression for latency collection."
  type        = string
  default     = "rate(5 minutes)"
}

variable "scheduler_enabled" {
  description = "Whether the EventBridge schedule is enabled."
  type        = bool
  default     = true
}

variable "latency_url_index_name" {
  description = "Name of the DynamoDB GSI used to query latency results by URL."
  type        = string
  default     = "url-timestamp-index"
}

variable "default_query_limit" {
  description = "Default number of latency records returned by GET /results."
  type        = number
  default     = 100
}

variable "max_query_limit" {
  description = "Maximum number of latency records returned by GET /results."
  type        = number
  default     = 1000
}

variable "deletion_protection_enabled" {
  description = "Whether DynamoDB deletion protection is enabled."
  type        = bool
  default     = false
}

variable "log_retention_in_days" {
  description = "CloudWatch Logs retention in days."
  type        = number
  default     = 14
}

variable "cors_allow_origins" {
  description = "Allowed CORS origins for the HTTP API."
  type        = list(string)
  default     = ["*"]
}

variable "api_throttling_burst_limit" {
  description = "Default API Gateway route throttling burst limit."
  type        = number
  default     = 50
}

variable "api_throttling_rate_limit" {
  description = "Default API Gateway route throttling rate limit."
  type        = number
  default     = 25
}

variable "api_detailed_metrics_enabled" {
  description = "Enable detailed CloudWatch metrics for the API Gateway stage."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Additional tags applied to supported resources."
  type        = map(string)
  default     = {}
}
