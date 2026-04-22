locals {
  lambda_source_root = var.lambda_source_root != "" ? var.lambda_source_root : abspath("${path.module}/../src")
  name_prefix        = "${var.project_name}-${var.environment}"

  common_tags = merge(
    var.tags,
    {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
      System      = "Network Latency Tracker"
    }
  )
}

module "dynamodb" {
  source = "./modules/dynamodb"

  name_prefix                 = local.name_prefix
  latency_url_index_name      = var.latency_url_index_name
  deletion_protection_enabled = var.deletion_protection_enabled
  tags                        = local.common_tags
}

module "register_endpoint_lambda" {
  source = "./modules/lambda"

  function_name = "${local.name_prefix}-register-endpoint"
  description   = "Registers validated endpoint URLs for latency tracking."
  source_dir    = "${local.lambda_source_root}/register_endpoint"
  handler       = "app.handler"
  runtime       = var.lambda_runtime
  memory_size   = var.lambda_memory_size
  timeout       = var.api_lambda_timeout_seconds

  environment_variables = {
    ENDPOINTS_TABLE_NAME = module.dynamodb.endpoints_table_name
    ALLOWED_SCHEMES      = "http,https"
  }

  policy_statements = [
    {
      sid       = "WriteEndpointsTable"
      actions   = ["dynamodb:PutItem"]
      resources = [module.dynamodb.endpoints_table_arn]
    }
  ]

  log_retention_in_days = var.log_retention_in_days
  tags                  = local.common_tags
}

module "get_results_lambda" {
  source = "./modules/lambda"

  function_name = "${local.name_prefix}-get-results"
  description   = "Reads latency history and uptime metrics for a tracked URL."
  source_dir    = "${local.lambda_source_root}/get_results"
  handler       = "app.handler"
  runtime       = var.lambda_runtime
  memory_size   = var.lambda_memory_size
  timeout       = var.api_lambda_timeout_seconds

  environment_variables = {
    LATENCY_TABLE_NAME     = module.dynamodb.latency_table_name
    LATENCY_URL_INDEX_NAME = module.dynamodb.latency_url_index_name
    DEFAULT_QUERY_LIMIT    = tostring(var.default_query_limit)
    MAX_QUERY_LIMIT        = tostring(var.max_query_limit)
  }

  policy_statements = [
    {
      sid     = "QueryLatencyByUrl"
      actions = ["dynamodb:Query"]
      resources = [
        module.dynamodb.latency_table_arn,
        "${module.dynamodb.latency_table_arn}/index/${module.dynamodb.latency_url_index_name}"
      ]
    }
  ]

  log_retention_in_days = var.log_retention_in_days
  tags                  = local.common_tags
}

module "ping_endpoints_lambda" {
  source = "./modules/lambda"

  function_name = "${local.name_prefix}-ping-endpoints"
  description   = "Scheduled worker that measures endpoint availability and latency."
  source_dir    = "${local.lambda_source_root}/ping_endpoints"
  handler       = "app.handler"
  runtime       = var.lambda_runtime
  memory_size   = var.ping_lambda_memory_size
  timeout       = var.ping_lambda_timeout_seconds

  environment_variables = {
    ENDPOINTS_TABLE_NAME    = module.dynamodb.endpoints_table_name
    LATENCY_TABLE_NAME      = module.dynamodb.latency_table_name
    REQUEST_TIMEOUT_SECONDS = tostring(var.request_timeout_seconds)
    MAX_WORKERS             = tostring(var.ping_max_workers)
    USER_AGENT              = var.ping_user_agent
  }

  policy_statements = [
    {
      sid       = "ReadEndpointsTable"
      actions   = ["dynamodb:Scan"]
      resources = [module.dynamodb.endpoints_table_arn]
    },
    {
      sid       = "WriteLatencyTable"
      actions   = ["dynamodb:PutItem"]
      resources = [module.dynamodb.latency_table_arn]
    }
  ]

  log_retention_in_days = var.log_retention_in_days
  tags                  = local.common_tags
}

module "api_gateway" {
  source = "./modules/api_gateway"

  name                     = "${local.name_prefix}-api"
  description              = "HTTP API for Network Latency Tracker."
  cors_allow_origins       = var.cors_allow_origins
  log_retention_in_days    = var.log_retention_in_days
  throttling_burst_limit   = var.api_throttling_burst_limit
  throttling_rate_limit    = var.api_throttling_rate_limit
  detailed_metrics_enabled = var.api_detailed_metrics_enabled

  routes = {
    register = {
      route_key            = "POST /register"
      lambda_invoke_arn    = module.register_endpoint_lambda.invoke_arn
      lambda_function_name = module.register_endpoint_lambda.function_name
    }
    results = {
      route_key            = "GET /results"
      lambda_invoke_arn    = module.get_results_lambda.invoke_arn
      lambda_function_name = module.get_results_lambda.function_name
    }
  }

  tags = local.common_tags
}

module "scheduler" {
  source = "./modules/scheduler"

  name                 = "${local.name_prefix}-latency-collector"
  description          = "Runs endpoint latency collection every five minutes."
  schedule_expression  = var.schedule_expression
  lambda_arn           = module.ping_endpoints_lambda.arn
  lambda_function_name = module.ping_endpoints_lambda.function_name
  enabled              = var.scheduler_enabled
  tags                 = local.common_tags
}
