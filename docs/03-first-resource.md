# Chapter 3: 最初のリソース作成

このチャプターでは、実際に AWS リソースを作成します。VPC と EC2 のミニマム構成を構築しましょう。

## 3.1 作成する構成

```
┌─────────────────────────────────────────────────────────────┐
│ VPC (10.0.0.0/16)                                          │
│                                                             │
│   ┌─────────────────────────────────────┐                  │
│   │ Public Subnet (10.0.1.0/24)         │                  │
│   │                                      │                  │
│   │   ┌──────────────┐                  │                  │
│   │   │   EC2        │                  │                  │
│   │   │  (t2.micro)  │                  │                  │
│   │   └──────────────┘                  │                  │
│   │                                      │                  │
│   └─────────────────────────────────────┘                  │
│                     │                                       │
│              Internet Gateway                               │
│                     │                                       │
└─────────────────────┼───────────────────────────────────────┘
                      │
                  Internet
```

**作成するリソース:**
- VPC
- パブリックサブネット
- インターネットゲートウェイ
- ルートテーブル
- セキュリティグループ
- EC2 インスタンス

### 各リソースの説明

#### VPC（Virtual Private Cloud）

AWS 上に作る「自分専用のネットワーク空間」です。

```
┌─────────────────────────────────────────┐
│            AWS クラウド                  │
│                                         │
│   ┌─────────────────────────────────┐   │
│   │  VPC（あなた専用のネットワーク）    │   │
│   │                                 │   │
│   │  ・外部から隔離されている         │   │
│   │  ・IPアドレス範囲を自分で決める   │   │
│   │  ・この中にEC2などを配置する      │   │
│   │                                 │   │
│   └─────────────────────────────────┘   │
│                                         │
└─────────────────────────────────────────┘
```

- 例: `10.0.0.0/16` → 10.0.0.0 〜 10.0.255.255 の範囲（約65,000個のIP）

#### サブネット

VPC の中をさらに小さく区切ったネットワークです。

```
┌─────────────────────────────────────────────────────┐
│  VPC (10.0.0.0/16)                                  │
│                                                     │
│   ┌─────────────────┐   ┌─────────────────┐        │
│   │ パブリック        │   │ プライベート     │        │
│   │ サブネット        │   │ サブネット       │        │
│   │ (10.0.1.0/24)   │   │ (10.0.2.0/24)   │        │
│   │                 │   │                 │        │
│   │ インターネットと  │   │ インターネットと  │        │
│   │ 通信できる       │   │ 直接通信できない  │        │
│   └─────────────────┘   └─────────────────┘        │
│                                                     │
└─────────────────────────────────────────────────────┘
```

| 種類 | 用途 | 例 |
|------|------|-----|
| パブリックサブネット | インターネットと通信する | Webサーバー |
| プライベートサブネット | 内部通信のみ | データベース |

#### インターネットゲートウェイ（IGW）

VPC とインターネットをつなぐ「出入口」です。

```
      インターネット
           │
           ▼
  ┌─────────────────┐
  │ Internet Gateway │  ← これがないと外と通信できない
  └─────────────────┘
           │
           ▼
  ┌─────────────────┐
  │      VPC        │
  └─────────────────┘
```

#### ルートテーブル

「どこ宛の通信をどこに送るか」を決める設定表です。

```
┌────────────────────────────────────────────┐
│ ルートテーブル                               │
├──────────────────┬─────────────────────────┤
│ 宛先              │ 送り先                   │
├──────────────────┼─────────────────────────┤
│ 10.0.0.0/16      │ local（VPC内）           │
│ 0.0.0.0/0        │ Internet Gateway        │
│ （それ以外全部）   │ （インターネットへ）      │
└──────────────────┴─────────────────────────┘
```

#### セキュリティグループ

EC2 などにつける「ファイアウォール」です。

```
┌──────────────────────────────────────────────┐
│ セキュリティグループ                           │
├──────────────────────────────────────────────┤
│ インバウンド（外→中）                          │
│  ・SSH (22番ポート) を許可                    │
│  ・HTTP (80番ポート) を許可                   │
├──────────────────────────────────────────────┤
│ アウトバウンド（中→外）                        │
│  ・すべて許可                                 │
└──────────────────────────────────────────────┘
```

#### EC2（Elastic Compute Cloud）

AWS 上の「仮想サーバー」です。

```
┌─────────────────────────────────────┐
│ EC2 インスタンス                     │
├─────────────────────────────────────┤
│ ・仮想的なコンピュータ               │
│ ・Linux や Windows が動く           │
│ ・スペック（CPU/メモリ）を選べる      │
│ ・t2.micro は無料枠で使える          │
└─────────────────────────────────────┘
```

| 用語 | 意味 |
|------|------|
| AMI | OSのテンプレート（Amazon Linux, Ubuntu など） |
| インスタンスタイプ | スペック（t2.micro, t3.large など） |
| user_data | 起動時に実行するスクリプト |

## 3.2 ステップ 1: プロバイダー設定

`examples/02-vpc-ec2/` ディレクトリで作業します。

```bash
cd examples/02-vpc-ec2
```

まず `main.tf` を作成します:

```hcl
# main.tf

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
  region = "ap-northeast-1"

  default_tags {
    tags = {
      Project   = "terraform-handson"
      ManagedBy = "Terraform"
    }
  }
}
```

## 3.3 ステップ 2: VPC の作成

```hcl
# VPC
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "handson-vpc"
  }
}
```

### コードの解説

```hcl
resource "aws_vpc" "main" {
#        ─────────  ──────
#        リソースタイプ  名前（自分で決める）
```

#### CIDR とは

IPアドレスの範囲を表す書き方です。

```
10.0.0.0/16 の意味
├── 10.0 の部分は固定
├── 残りの 0.0 〜 255.255 が使える
└── 合計 約65,000個 の IP アドレス

/の後の数字
├── 小さい（/16）→ 範囲が広い
└── 大きい（/24）→ 範囲が狭い
```

| CIDR | 使えるIP数 | 用途 |
|------|-----------|------|
| /16 | 約65,000個 | VPC 全体 |
| /24 | 256個 | サブネット |

#### 各引数の意味

```hcl
cidr_block = "10.0.0.0/16"
```
→ この VPC で使う IP アドレスの範囲。`10.0.0.0` 〜 `10.0.255.255` が使える。

```hcl
enable_dns_hostnames = true
```
→ EC2 に自動で DNS 名（`ec2-xx-xx-xx-xx.ap-northeast-1.compute.amazonaws.com`）を付ける。

```hcl
enable_dns_support = true
```
→ VPC 内で DNS による名前解決を有効にする。

```hcl
tags = {
  Name = "handson-vpc"
}
```
→ AWS コンソールで見たときに表示される名前。付けないと識別しづらい。

## 3.4 ステップ 3: サブネットとインターネットゲートウェイ

```hcl
# パブリックサブネット
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "ap-northeast-1a"
  map_public_ip_on_launch = true

  tags = {
    Name = "handson-public-subnet"
  }
}

# インターネットゲートウェイ
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "handson-igw"
  }
}
```

**ポイント:**
- `aws_vpc.main.id` で VPC の ID を参照しています
- Terraform は依存関係を自動的に解決し、VPC → サブネットの順で作成します

## 3.5 ステップ 4: ルートテーブル

```hcl
# ルートテーブル
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "handson-public-rt"
  }
}

# サブネットとルートテーブルの関連付け
resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}
```

**ポイント:**
- `0.0.0.0/0` はすべての宛先を意味します
- インターネット向けのトラフィックを IGW に向けています

## 3.6 ステップ 5: セキュリティグループ

```hcl
# セキュリティグループ
resource "aws_security_group" "web" {
  name        = "handson-web-sg"
  description = "Security group for web server"
  vpc_id      = aws_vpc.main.id

  # SSH アクセス
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]  # 本番環境では IP を制限すること
    description = "SSH"
  }

  # HTTP アクセス
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "HTTP"
  }

  # アウトバウンド（すべて許可）
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "handson-web-sg"
  }
}
```

## 3.7 ステップ 6: EC2 インスタンス

```hcl
# 最新の Amazon Linux 2023 AMI を取得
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

# EC2 インスタンス
resource "aws_instance" "web" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = "t2.micro"
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.web.id]

  user_data = <<-EOF
              #!/bin/bash
              yum update -y
              yum install -y httpd
              systemctl start httpd
              systemctl enable httpd
              echo "<h1>Hello from Terraform!</h1>" > /var/www/html/index.html
              EOF

  tags = {
    Name = "handson-web-server"
  }
}
```

**ポイント:**
- `data "aws_ami"` で最新の AMI ID を動的に取得
- `user_data` で初回起動時のスクリプトを指定
- `<<-EOF ... EOF` はヒアドキュメント（複数行文字列）

## 3.8 ステップ 7: 出力の定義

```hcl
# outputs.tf（または main.tf の末尾に追加）

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "public_subnet_id" {
  description = "Public Subnet ID"
  value       = aws_subnet.public.id
}

output "instance_id" {
  description = "EC2 Instance ID"
  value       = aws_instance.web.id
}

output "instance_public_ip" {
  description = "EC2 Public IP"
  value       = aws_instance.web.public_ip
}

output "web_url" {
  description = "Web Server URL"
  value       = "http://${aws_instance.web.public_ip}"
}
```

## 3.9 デプロイの実行

### 初期化

```bash
terraform init
```

出力例:
```
Initializing the backend...
Initializing provider plugins...
- Finding hashicorp/aws versions matching "~> 5.0"...
- Installing hashicorp/aws v5.x.x...

Terraform has been successfully initialized!
```

### 実行計画の確認

```bash
terraform plan
```

出力例（抜粋）:
```
Terraform will perform the following actions:

  # aws_instance.web will be created
  + resource "aws_instance" "web" {
      + ami                          = "ami-xxxxxxxxx"
      + instance_type                = "t2.micro"
      ...
    }

  # aws_internet_gateway.main will be created
  # aws_route_table.public will be created
  # aws_route_table_association.public will be created
  # aws_security_group.web will be created
  # aws_subnet.public will be created
  # aws_vpc.main will be created

Plan: 7 to add, 0 to change, 0 to destroy.
```

### 適用

```bash
terraform apply
```

`yes` を入力して適用します。

```
Do you want to perform these actions?
  Terraform will perform the actions described above.
  Only 'yes' will be accepted to approve.

  Enter a value: yes

aws_vpc.main: Creating...
aws_vpc.main: Creation complete after 2s [id=vpc-xxxxxxxxx]
...

Apply complete! Resources: 7 added, 0 changed, 0 destroyed.

Outputs:

instance_public_ip = "xx.xx.xx.xx"
web_url = "http://xx.xx.xx.xx"
```

### 動作確認

ブラウザで `web_url` に表示された URL にアクセスすると、「Hello from Terraform!」が表示されます。

## 3.10 リソースの削除

**重要**: 課金を避けるため、学習後は必ず削除してください。

```bash
terraform destroy
```

`yes` を入力して削除します。

```
Plan: 0 to add, 0 to change, 7 to destroy.

Do you really want to destroy all resources?
  ...

  Enter a value: yes

aws_route_table_association.public: Destroying...
...
aws_vpc.main: Destruction complete after 1s

Destroy complete! Resources: 7 destroyed.
```

## 3.11 よくあるエラーと対処法

### Error: no matching AMI found

AMI が見つからない場合は、フィルタ条件を確認してください。リージョンによって AMI ID が異なります。

### Error: InvalidVpcID.NotFound

VPC がまだ作成されていない状態でサブネットを作成しようとした場合に発生します。通常は Terraform が依存関係を解決しますが、手動で `depends_on` を追加することもできます。

### Error: UnauthorizedOperation

IAM ユーザーに必要な権限がありません。`AdministratorAccess` ポリシーがアタッチされているか確認してください。

## チェックリスト

- [ ] VPC、サブネット、IGW の役割を理解した
- [ ] `terraform plan` で変更内容を確認することの重要性を理解した
- [ ] リソース間の参照方法（`aws_vpc.main.id` など）を理解した
- [ ] `data` ブロックで既存リソースを参照できることを理解した
- [ ] `terraform destroy` でリソースを削除した

---

次のチャプター: [変数と出力](04-variables.md)
