terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = merge(
      var.tags,
      {
        Project     = var.project_name
        Environment = "prod"
        ManagedBy   = "Terraform"
      }
    )
  }
}

module "network_latency_tracker" {
  source = "../.."

  project_name       = var.project_name
  environment        = "prod"
  lambda_source_root = abspath("${path.module}/../../../src")

  lambda_memory_size          = 128
  ping_lambda_memory_size     = 256
  api_lambda_timeout_seconds  = 10
  ping_lambda_timeout_seconds = 180
  request_timeout_seconds     = 5
  ping_max_workers            = 20
  log_retention_in_days       = 30

  deletion_protection_enabled  = true
  api_detailed_metrics_enabled = false

  cors_allow_origins = var.cors_allow_origins
  tags               = var.tags
}
