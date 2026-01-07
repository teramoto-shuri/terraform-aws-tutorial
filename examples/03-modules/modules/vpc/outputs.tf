# =============================================================================
# VPC モジュール - 出力値
# =============================================================================

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.this.id
}

output "vpc_cidr_block" {
  description = "VPC CIDR ブロック"
  value       = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  description = "パブリックサブネット ID のリスト"
  value       = aws_subnet.public[*].id
}

output "internet_gateway_id" {
  description = "インターネットゲートウェイ ID"
  value       = aws_internet_gateway.this.id
}
