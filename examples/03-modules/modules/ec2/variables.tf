# =============================================================================
# EC2 モジュール - 入力変数
# =============================================================================

variable "name" {
  description = "インスタンスの名前"
  type        = string
}

variable "instance_type" {
  description = "インスタンスタイプ"
  type        = string
  default     = "t2.micro"
}

variable "subnet_id" {
  description = "配置するサブネット ID"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID（セキュリティグループ用）"
  type        = string
}

variable "user_data" {
  description = "User data スクリプト"
  type        = string
  default     = ""
}

variable "ingress_rules" {
  description = "インバウンドルールのリスト"
  type = list(object({
    from_port   = number
    to_port     = number
    protocol    = string
    cidr_blocks = list(string)
    description = string
  }))
  default = []
}

variable "tags" {
  description = "共通タグ"
  type        = map(string)
  default     = {}
}
