output "api_endpoint" {
  description = "Base URL for the HTTP API."
  value       = module.api_gateway.api_endpoint
}

output "register_url" {
  description = "Full URL for POST /register."
  value       = "${module.api_gateway.api_endpoint}/register"
}

output "results_url" {
  description = "Full URL for GET /results."
  value       = "${module.api_gateway.api_endpoint}/results"
}

output "endpoints_table_name" {
  description = "DynamoDB table storing registered endpoints."
  value       = module.dynamodb.endpoints_table_name
}

output "latency_table_name" {
  description = "DynamoDB table storing latency results."
  value       = module.dynamodb.latency_table_name
}

output "latency_url_index_name" {
  description = "DynamoDB GSI used for querying results by URL."
  value       = module.dynamodb.latency_url_index_name
}

output "register_lambda_name" {
  description = "Register Lambda function name."
  value       = module.register_endpoint_lambda.function_name
}

output "get_results_lambda_name" {
  description = "Results Lambda function name."
  value       = module.get_results_lambda.function_name
}

output "ping_lambda_name" {
  description = "Scheduled ping Lambda function name."
  value       = module.ping_endpoints_lambda.function_name
}

output "scheduler_rule_name" {
  description = "EventBridge scheduler rule name."
  value       = module.scheduler.rule_name
}
