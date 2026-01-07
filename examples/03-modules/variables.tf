# =============================================================================
# 入力変数
# =============================================================================

variable "project_name" {
  description = "プロジェクト名"
  type        = string
  default     = "handson"
}

variable "environment" {
  description = "環境名 (dev/stg/prod)"
  type        = string
  default     = "dev"
}

variable "region" {
  description = "AWS リージョン"
  type        = string
  default     = "ap-northeast-1"
}

variable "vpc_cidr" {
  description = "VPC の CIDR ブロック"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "パブリックサブネットの CIDR リスト"
  type        = list(string)
  default     = ["10.0.1.0/24"]
}

variable "availability_zones" {
  description = "使用する AZ のリスト"
  type        = list(string)
  default     = ["ap-northeast-1a"]
}

variable "instance_type" {
  description = "EC2 インスタンスタイプ"
  type        = string
  default     = "t2.micro"
}

variable "allowed_ssh_cidr" {
  description = "SSH を許可する CIDR ブロックのリスト"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}
