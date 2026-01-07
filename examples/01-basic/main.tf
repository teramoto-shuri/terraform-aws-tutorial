# =============================================================================
# Terraform 基本サンプル
# AWS アカウント情報を取得して表示するだけのシンプルな例
# =============================================================================

# -----------------------------------------------------------------------------
# Terraform 設定
# -----------------------------------------------------------------------------
terraform {
  required_version = ">= 1.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# -----------------------------------------------------------------------------
# プロバイダー設定
# -----------------------------------------------------------------------------
provider "aws" {
  region = "ap-northeast-1"

  default_tags {
    tags = {
      Project   = "terraform-handson"
      ManagedBy = "Terraform"
    }
  }
}

# -----------------------------------------------------------------------------
# データソース
# -----------------------------------------------------------------------------

# 現在の AWS アカウント情報を取得
data "aws_caller_identity" "current" {}

# 現在のリージョン情報を取得
data "aws_region" "current" {}

# 利用可能な AZ を取得
data "aws_availability_zones" "available" {
  state = "available"
}

# -----------------------------------------------------------------------------
# ローカル変数
# -----------------------------------------------------------------------------
locals {
  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.name
  azs        = data.aws_availability_zones.available.names
}

# -----------------------------------------------------------------------------
# 出力
# -----------------------------------------------------------------------------
output "account_id" {
  description = "AWS アカウント ID"
  value       = local.account_id
}

output "region" {
  description = "現在のリージョン"
  value       = local.region
}

output "availability_zones" {
  description = "利用可能な AZ"
  value       = local.azs
}

output "caller_arn" {
  description = "呼び出し元の ARN"
  value       = data.aws_caller_identity.current.arn
}
