# Chapter 6: モジュール化

このチャプターでは、Terraform のモジュールを使ってコードを再利用可能にする方法を学びます。

## 6.1 モジュールとは

モジュールは、複数のリソースをまとめて再利用可能なパッケージにしたものです。

```
┌──────────────────────────────────────────────────────────────┐
│                     Root Module (main.tf)                    │
│                                                              │
│   ┌─────────────────┐   ┌─────────────────┐                 │
│   │  module "vpc"   │   │  module "web"   │                 │
│   │                 │   │                 │                 │
│   │  ┌───────────┐  │   │  ┌───────────┐  │                 │
│   │  │ aws_vpc   │  │   │  │aws_instance│ │                 │
│   │  │ aws_subnet│  │   │  │ aws_sg    │  │                 │
│   │  │ aws_igw   │  │   │  └───────────┘  │                 │
│   │  └───────────┘  │   │                 │                 │
│   └─────────────────┘   └─────────────────┘                 │
│                                                              │
└──────────────────────────────────────────────────────────────┘
```

### モジュールのメリット

| メリット | 説明 |
|----------|------|
| 再利用性 | 同じコードを複数の場所で使える |
| カプセル化 | 複雑さを隠蔽できる |
| 標準化 | チーム内で統一されたリソース構成 |
| テスト | モジュール単位でテストできる |

## 6.2 モジュールの構造

### 基本的なディレクトリ構造

```
modules/
└── vpc/
    ├── main.tf         # リソース定義
    ├── variables.tf    # 入力変数
    ├── outputs.tf      # 出力値
    └── README.md       # ドキュメント（任意）
```

### 最小構成

モジュールは最低限 `.tf` ファイルが 1 つあれば作成できます。

## 6.3 VPC モジュールの作成

### modules/vpc/variables.tf

```hcl
variable "name" {
  description = "VPC の名前プレフィックス"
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
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "availability_zones" {
  description = "使用する AZ のリスト"
  type        = list(string)
  default     = ["ap-northeast-1a", "ap-northeast-1c"]
}

variable "tags" {
  description = "共通タグ"
  type        = map(string)
  default     = {}
}
```

### modules/vpc/main.tf

```hcl
# VPC
resource "aws_vpc" "this" {
  cidr_block           = var.cidr_block
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = merge(var.tags, {
    Name = "${var.name}-vpc"
  })
}

# パブリックサブネット
resource "aws_subnet" "public" {
  count = length(var.public_subnet_cidrs)

  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = var.availability_zones[count.index]
  map_public_ip_on_launch = true

  tags = merge(var.tags, {
    Name = "${var.name}-public-${count.index + 1}"
  })
}

# インターネットゲートウェイ
resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.name}-igw"
  })
}

# ルートテーブル
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  tags = merge(var.tags, {
    Name = "${var.name}-public-rt"
  })
}

# ルートテーブルの関連付け
resource "aws_route_table_association" "public" {
  count = length(var.public_subnet_cidrs)

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}
```

### modules/vpc/outputs.tf

```hcl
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
```

## 6.4 モジュールの使用

### 基本的な呼び出し

```hcl
# main.tf

module "vpc" {
  source = "./modules/vpc"

  name       = "handson"
  cidr_block = "10.0.0.0/16"

  public_subnet_cidrs = ["10.0.1.0/24", "10.0.2.0/24"]
  availability_zones  = ["ap-northeast-1a", "ap-northeast-1c"]

  tags = {
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}

# モジュールの出力を参照
output "vpc_id" {
  value = module.vpc.vpc_id
}

output "public_subnet_ids" {
  value = module.vpc.public_subnet_ids
}
```

### モジュール出力の参照

```hcl
# 別のリソースからモジュールの出力を使用
resource "aws_instance" "web" {
  ami           = data.aws_ami.amazon_linux.id
  instance_type = "t2.micro"

  # モジュールの出力を参照
  subnet_id = module.vpc.public_subnet_ids[0]

  tags = {
    Name = "web-server"
  }
}
```

## 6.5 EC2 モジュールの作成

### modules/ec2/variables.tf

```hcl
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
```

### modules/ec2/main.tf

```hcl
# 最新の Amazon Linux 2023 AMI
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# セキュリティグループ
resource "aws_security_group" "this" {
  name        = "${var.name}-sg"
  description = "Security group for ${var.name}"
  vpc_id      = var.vpc_id

  dynamic "ingress" {
    for_each = var.ingress_rules
    content {
      from_port   = ingress.value.from_port
      to_port     = ingress.value.to_port
      protocol    = ingress.value.protocol
      cidr_blocks = ingress.value.cidr_blocks
      description = ingress.value.description
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, {
    Name = "${var.name}-sg"
  })
}

# EC2 インスタンス
resource "aws_instance" "this" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [aws_security_group.this.id]
  user_data              = var.user_data != "" ? var.user_data : null

  tags = merge(var.tags, {
    Name = var.name
  })
}
```

### modules/ec2/outputs.tf

```hcl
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
```

## 6.6 モジュールを組み合わせる

```hcl
# main.tf

module "vpc" {
  source = "./modules/vpc"

  name                = "handson"
  cidr_block          = "10.0.0.0/16"
  public_subnet_cidrs = ["10.0.1.0/24"]
  availability_zones  = ["ap-northeast-1a"]

  tags = local.common_tags
}

module "web" {
  source = "./modules/ec2"

  name          = "handson-web"
  instance_type = "t2.micro"
  subnet_id     = module.vpc.public_subnet_ids[0]
  vpc_id        = module.vpc.vpc_id

  ingress_rules = [
    {
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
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
              echo "<h1>Hello from Module!</h1>" > /var/www/html/index.html
              EOF

  tags = local.common_tags
}

locals {
  common_tags = {
    Project     = "handson"
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}

output "web_url" {
  value = "http://${module.web.public_ip}"
}
```

## 6.7 count と for_each

### count を使った複数作成

```hcl
module "web" {
  source = "./modules/ec2"
  count  = 3

  name          = "web-${count.index + 1}"
  instance_type = "t2.micro"
  subnet_id     = module.vpc.public_subnet_ids[count.index % length(module.vpc.public_subnet_ids)]
  vpc_id        = module.vpc.vpc_id

  # ...
}

# 参照: module.web[0].public_ip
```

### for_each を使った複数作成

```hcl
variable "servers" {
  default = {
    web = {
      instance_type = "t2.micro"
      ingress_ports = [80, 443]
    }
    api = {
      instance_type = "t2.small"
      ingress_ports = [8080]
    }
  }
}

module "servers" {
  source   = "./modules/ec2"
  for_each = var.servers

  name          = each.key
  instance_type = each.value.instance_type
  # ...
}

# 参照: module.servers["web"].public_ip
```

### count vs for_each

| 項目 | count | for_each |
|------|-------|----------|
| キー | インデックス（0, 1, 2...） | 明示的なキー |
| 削除時の挙動 | インデックスがずれる | 対象のみ削除 |
| 推奨 | 同一リソースの複製 | 異なる設定を持つリソース |

## 6.8 外部モジュールの使用

### Terraform Registry

公開モジュールを使用できます:

```hcl
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "5.0.0"

  name = "my-vpc"
  cidr = "10.0.0.0/16"

  azs             = ["ap-northeast-1a", "ap-northeast-1c"]
  private_subnets = ["10.0.1.0/24", "10.0.2.0/24"]
  public_subnets  = ["10.0.101.0/24", "10.0.102.0/24"]

  enable_nat_gateway = true
  enable_vpn_gateway = false

  tags = {
    Environment = "dev"
  }
}
```

### Git リポジトリ

```hcl
module "vpc" {
  source = "git::https://github.com/example/terraform-modules.git//vpc?ref=v1.0.0"
}
```

### S3

```hcl
module "vpc" {
  source = "s3::https://s3-ap-northeast-1.amazonaws.com/my-bucket/vpc.zip"
}
```

## 6.9 モジュールのベストプラクティス

1. **単一責任の原則**
   - 1 つのモジュールは 1 つの目的
   - VPC モジュール、EC2 モジュールなど分離

2. **適切な抽象化レベル**
   - 細かすぎず、大きすぎず
   - 「VPC + サブネット + IGW」は適切
   - 「VPC だけ」は細かすぎ

3. **バージョニング**
   - 外部モジュールには version を指定
   - 自作モジュールも Git タグで管理

4. **ドキュメント**
   - README.md に使い方を記載
   - 変数には description を必ず書く

5. **出力は必要十分に**
   - よく参照される属性は output に
   - 不要な出力は避ける

## チェックリスト

- [ ] モジュールの構造（variables.tf, main.tf, outputs.tf）を理解した
- [ ] モジュールの呼び出し方と出力の参照方法を理解した
- [ ] count と for_each の違いを理解した
- [ ] 外部モジュールの使い方を理解した
- [ ] モジュール化のベストプラクティスを理解した

---

次のチャプター: [実務Tips](07-best-practices.md)
