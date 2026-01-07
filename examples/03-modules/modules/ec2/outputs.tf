# =============================================================================
# EC2 モジュール - 出力値
# =============================================================================

output "instance_id" {
  description = "EC2 インスタンス ID"
  value       = aws_instance.this.id
}

output "public_ip" {
  description = "パブリック IP アドレス"
  value       = aws_instance.this.public_ip
}

output "private_ip" {
  description = "プライベート IP アドレス"
  value       = aws_instance.this.private_ip
}

output "security_group_id" {
  description = "セキュリティグループ ID"
  value       = aws_security_group.this.id
}

output "ami_id" {
  description = "使用した AMI ID"
  value       = data.aws_ami.amazon_linux.id
}
