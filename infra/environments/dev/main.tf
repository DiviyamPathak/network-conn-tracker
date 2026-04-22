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
        Environment = "dev"
        ManagedBy   = "Terraform"
      }
    )
  }
}

module "network_latency_tracker" {
  source = "../.."

  project_name       = var.project_name
  environment        = "dev"
  lambda_source_root = abspath("${path.module}/../../../src")

  lambda_memory_size          = 128
  ping_lambda_memory_size     = 256
  api_lambda_timeout_seconds  = 10
  ping_lambda_timeout_seconds = 120
  request_timeout_seconds     = 5
  ping_max_workers            = 10
  log_retention_in_days       = 14

  deletion_protection_enabled  = false
  api_detailed_metrics_enabled = false

  cors_allow_origins = var.cors_allow_origins
  tags               = var.tags
}
