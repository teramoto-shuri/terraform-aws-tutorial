# =============================================================================
# 出力値
# =============================================================================

output "vpc_id" {
  description = "作成した VPC の ID"
  value       = aws_vpc.main.id
}

output "vpc_cidr_block" {
  description = "VPC の CIDR ブロック"
  value       = aws_vpc.main.cidr_block
}

output "public_subnet_id" {
  description = "パブリックサブネットの ID"
  value       = aws_subnet.public.id
}

output "internet_gateway_id" {
  description = "インターネットゲートウェイの ID"
  value       = aws_internet_gateway.main.id
}

output "security_group_id" {
  description = "Web サーバー用セキュリティグループの ID"
  value       = aws_security_group.web.id
}

output "instance_id" {
  description = "EC2 インスタンスの ID"
  value       = aws_instance.web.id
}

output "instance_public_ip" {
  description = "EC2 インスタンスのパブリック IP"
  value       = aws_instance.web.public_ip
}

output "instance_private_ip" {
  description = "EC2 インスタンスのプライベート IP"
  value       = aws_instance.web.private_ip
}

output "web_url" {
  description = "Web サーバーの URL"
  value       = "http://${aws_instance.web.public_ip}"
}

output "ami_id" {
  description = "使用した AMI ID"
  value       = data.aws_ami.amazon_linux.id
}
