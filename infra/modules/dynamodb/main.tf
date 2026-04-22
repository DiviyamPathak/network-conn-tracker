locals {
  endpoints_table_name = var.endpoints_table_name != "" ? var.endpoints_table_name : "${var.name_prefix}-endpoints"
  latency_table_name   = var.latency_table_name != "" ? var.latency_table_name : "${var.name_prefix}-latency"
}

resource "aws_dynamodb_table" "endpoints" {
  name                        = local.endpoints_table_name
  billing_mode                = "PAY_PER_REQUEST"
  hash_key                    = "url"
  deletion_protection_enabled = var.deletion_protection_enabled

  attribute {
    name = "url"
    type = "S"
  }

  server_side_encryption {
    enabled = true
  }

  tags = var.tags
}

resource "aws_dynamodb_table" "latency" {
  name                        = local.latency_table_name
  billing_mode                = "PAY_PER_REQUEST"
  hash_key                    = "id"
  deletion_protection_enabled = var.deletion_protection_enabled

  attribute {
    name = "id"
    type = "S"
  }

  attribute {
    name = "url"
    type = "S"
  }

  attribute {
    name = "timestamp"
    type = "S"
  }

  global_secondary_index {
    name            = var.latency_url_index_name
    hash_key        = "url"
    range_key       = "timestamp"
    projection_type = "ALL"
  }

  server_side_encryption {
    enabled = true
  }

  tags = var.tags
}
