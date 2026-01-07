# =============================================================================
# VPC モジュール - 入力変数
# =============================================================================

variable "name" {
  description = "リソースの名前プレフィックス"
  type        = string
}

variable "cidr_block" {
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

variable "tags" {
  description = "共通タグ"
  type        = map(string)
  default     = {}
}
