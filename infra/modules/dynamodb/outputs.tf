output "endpoints_table_name" {
  description = "Name of the endpoints table."
  value       = aws_dynamodb_table.endpoints.name
}

output "endpoints_table_arn" {
  description = "ARN of the endpoints table."
  value       = aws_dynamodb_table.endpoints.arn
}

output "latency_table_name" {
  description = "Name of the latency table."
  value       = aws_dynamodb_table.latency.name
}

output "latency_table_arn" {
  description = "ARN of the latency table."
  value       = aws_dynamodb_table.latency.arn
}

output "latency_url_index_name" {
  description = "Name of the URL/timestamp GSI on the latency table."
  value       = var.latency_url_index_name
}
