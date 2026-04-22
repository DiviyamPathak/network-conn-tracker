output "api_id" {
  description = "HTTP API ID."
  value       = aws_apigatewayv2_api.this.id
}

output "api_endpoint" {
  description = "HTTP API endpoint."
  value       = aws_apigatewayv2_api.this.api_endpoint
}

output "execution_arn" {
  description = "HTTP API execution ARN."
  value       = aws_apigatewayv2_api.this.execution_arn
}

output "stage_name" {
  description = "Default stage name."
  value       = aws_apigatewayv2_stage.default.name
}

output "access_log_group_name" {
  description = "API Gateway access log group name."
  value       = aws_cloudwatch_log_group.access.name
}
