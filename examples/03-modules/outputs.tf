# =============================================================================
# 出力値
# =============================================================================

# VPC 関連
output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "vpc_cidr_block" {
  description = "VPC CIDR ブロック"
  value       = module.vpc.vpc_cidr_block
}

output "public_subnet_ids" {
  description = "パブリックサブネット ID のリスト"
  value       = module.vpc.public_subnet_ids
}

# EC2 関連
output "web_instance_id" {
  description = "Web サーバーのインスタンス ID"
  value       = module.web.instance_id
}

output "web_public_ip" {
  description = "Web サーバーのパブリック IP"
  value       = module.web.public_ip
}

output "web_private_ip" {
  description = "Web サーバーのプライベート IP"
  value       = module.web.private_ip
}

output "web_security_group_id" {
  description = "Web サーバーのセキュリティグループ ID"
  value       = module.web.security_group_id
}

# URL
output "web_url" {
  description = "Web サーバーの URL"
  value       = "http://${module.web.public_ip}"
}
