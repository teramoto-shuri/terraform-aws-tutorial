# =============================================================================
# モジュール使用サンプル
# VPC モジュールと EC2 モジュールを組み合わせた構成
# =============================================================================

terraform {
  required_version = ">= 1.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = local.common_tags
  }
}

# -----------------------------------------------------------------------------
# ローカル変数
# -----------------------------------------------------------------------------
locals {
  name_prefix = "${var.project_name}-${var.environment}"

  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

# -----------------------------------------------------------------------------
# VPC モジュール
# -----------------------------------------------------------------------------
module "vpc" {
  source = "./modules/vpc"

  name                = local.name_prefix
  cidr_block          = var.vpc_cidr
  public_subnet_cidrs = var.public_subnet_cidrs
  availability_zones  = var.availability_zones

  tags = local.common_tags
}

# -----------------------------------------------------------------------------
# EC2 モジュール
# -----------------------------------------------------------------------------
module "web" {
  source = "./modules/ec2"

  name          = "${local.name_prefix}-web"
  instance_type = var.instance_type
  subnet_id     = module.vpc.public_subnet_ids[0]
  vpc_id        = module.vpc.vpc_id

  ingress_rules = [
    {
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = var.allowed_ssh_cidr
      description = "SSH"
    },
    {
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
      description = "HTTP"
    }
  ]

  user_data = <<-EOF
              #!/bin/bash
              yum update -y
              yum install -y httpd
              systemctl start httpd
              systemctl enable httpd
              echo "<h1>Hello from Terraform Module!</h1><p>Instance: $(hostname)</p>" > /var/www/html/index.html
              EOF

  tags = local.common_tags
}
