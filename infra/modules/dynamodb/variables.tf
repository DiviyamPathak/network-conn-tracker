variable "name_prefix" {
  description = "Prefix used when table names are not provided."
  type        = string
}

variable "endpoints_table_name" {
  description = "Optional explicit name for the endpoints table."
  type        = string
  default     = ""
}

variable "latency_table_name" {
  description = "Optional explicit name for the latency table."
  type        = string
  default     = ""
}

variable "latency_url_index_name" {
  description = "Name of the GSI used to query latency records by URL and timestamp."
  type        = string
  default     = "url-timestamp-index"
}

variable "deletion_protection_enabled" {
  description = "Whether DynamoDB deletion protection is enabled."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags applied to DynamoDB tables."
  type        = map(string)
  default     = {}
}
