output "api_endpoint" {
  description = "Base URL for the HTTP API."
  value       = module.network_latency_tracker.api_endpoint
}

output "register_url" {
  description = "Full URL for POST /register."
  value       = module.network_latency_tracker.register_url
}

output "results_url" {
  description = "Full URL for GET /results."
  value       = module.network_latency_tracker.results_url
}

output "endpoints_table_name" {
  description = "DynamoDB endpoints table name."
  value       = module.network_latency_tracker.endpoints_table_name
}

output "latency_table_name" {
  description = "DynamoDB latency table name."
  value       = module.network_latency_tracker.latency_table_name
}
