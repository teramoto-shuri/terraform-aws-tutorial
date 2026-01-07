# Chapter 5: State 管理

このチャプターでは、Terraform の重要な概念である State（状態）ファイルの仕組みとリモートバックエンドについて学びます。

## 5.1 State とは

### State ファイルの役割

Terraform は `terraform.tfstate` ファイルで、管理しているインフラの現在の状態を追跡します。

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   .tf ファイル   │    │   State ファイル  │    │  実際のインフラ   │
│   (あるべき姿)   │    │  (記録された状態) │    │  (AWS上の状態)   │
└────────┬────────┘    └────────┬────────┘    └────────┬────────┘
         │                      │                      │
         │    terraform plan    │                      │
         │ ─────────────────────┼──────────────────────┤
         │                      │                      │
         │    比較して差分を検出  │                      │
         │ ←───────────────────→│                      │
         │                      │                      │
         │   terraform apply    │                      │
         │ ───────────────────────────────────────────→│
         │                      │                      │
         │                      │    State を更新       │
         │                      │ ←────────────────────┤
         │                      │                      │
└─────────────────────────────────────────────────────────────┘
```

### State ファイルの内容

`terraform.tfstate` は JSON 形式です:

```json
{
  "version": 4,
  "terraform_version": "1.6.0",
  "resources": [
    {
      "mode": "managed",
      "type": "aws_vpc",
      "name": "main",
      "provider": "provider[\"registry.terraform.io/hashicorp/aws\"]",
      "instances": [
        {
          "attributes": {
            "id": "vpc-0123456789abcdef",
            "cidr_block": "10.0.0.0/16",
            "tags": {
              "Name": "handson-vpc"
            }
            // ... その他の属性
          }
        }
      ]
    }
  ]
}
```

### State が重要な理由

1. **差分検出**: あるべき姿と現在の状態を比較
2. **リソース追跡**: どのリソースを Terraform が管理しているか
3. **依存関係**: リソース間の関係を記録
4. **メタデータ**: プロバイダー情報など

## 5.2 State の操作コマンド

### terraform state list

管理しているリソースの一覧を表示:

```bash
terraform state list
```

出力例:
```
aws_instance.web
aws_internet_gateway.main
aws_route_table.public
aws_route_table_association.public
aws_security_group.web
aws_subnet.public
aws_vpc.main
```

### terraform state show

特定のリソースの詳細を表示:

```bash
terraform state show aws_vpc.main
```

出力例:
```
# aws_vpc.main:
resource "aws_vpc" "main" {
    arn                              = "arn:aws:ec2:ap-northeast-1:123456789012:vpc/vpc-xxx"
    cidr_block                       = "10.0.0.0/16"
    enable_dns_hostnames             = true
    enable_dns_support               = true
    id                               = "vpc-0123456789abcdef"
    ...
}
```

### terraform state mv

リソースの名前を変更（State 内で移動）:

```bash
# リソース名を変更
terraform state mv aws_instance.web aws_instance.web_server
```

これにより、コード側で名前を変更しても `destroy` + `create` されずに済みます。

### terraform state rm

State からリソースを削除（実際のリソースは削除しない）:

```bash
terraform state rm aws_instance.web
```

**注意**: State から削除すると、Terraform はそのリソースを管理しなくなります。

### terraform import

既存のリソースを State に取り込む:

```bash
# 書式: terraform import <リソースアドレス> <リソースID>
terraform import aws_vpc.main vpc-0123456789abcdef
```

**ユースケース**:
- 手動で作成したリソースを Terraform 管理下に置く
- 他のツールで作成したリソースを取り込む

## 5.3 ローカル State の問題点

デフォルトでは State はローカルに保存されますが、以下の問題があります:

| 問題 | 説明 |
|------|------|
| 共有できない | チームメンバーと State を共有しづらい |
| 排他制御がない | 同時に apply すると競合が発生 |
| 紛失リスク | ローカルファイルは紛失しやすい |
| 機密情報 | State には機密情報が含まれる場合がある |

## 5.4 リモートバックエンド

### S3 + DynamoDB バックエンド

最も一般的な構成です。

```hcl
terraform {
  backend "s3" {
    bucket         = "my-terraform-state-bucket"
    key            = "project/terraform.tfstate"
    region         = "ap-northeast-1"
    encrypt        = true
    dynamodb_table = "terraform-state-lock"
  }
}
```

### バックエンドの設定手順

#### 1. S3 バケットの作成

まず、State を保存する S3 バケットを作成します（手動または別の Terraform で）:

```hcl
# bootstrap/main.tf（State 管理用）

resource "aws_s3_bucket" "terraform_state" {
  bucket = "my-terraform-state-${data.aws_caller_identity.current.account_id}"

  lifecycle {
    prevent_destroy = true  # 誤削除防止
  }
}

resource "aws_s3_bucket_versioning" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id
  versioning_configuration {
    status = "Enabled"  # バージョニング有効化
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

data "aws_caller_identity" "current" {}
```

#### 2. DynamoDB テーブルの作成（ロック用）

```hcl
resource "aws_dynamodb_table" "terraform_lock" {
  name         = "terraform-state-lock"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "LockID"

  attribute {
    name = "LockID"
    type = "S"
  }

  tags = {
    Name = "Terraform State Lock Table"
  }
}
```

#### 3. バックエンドの設定

```hcl
# versions.tf

terraform {
  required_version = ">= 1.0.0"

  backend "s3" {
    bucket         = "my-terraform-state-123456789012"
    key            = "handson/terraform.tfstate"
    region         = "ap-northeast-1"
    encrypt        = true
    dynamodb_table = "terraform-state-lock"
  }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}
```

#### 4. バックエンドの初期化

```bash
# 既存のローカル State をリモートに移行
terraform init -migrate-state
```

### State ロックの仕組み

```
ユーザー A が apply 開始
        │
        ▼
┌─────────────────────┐
│ DynamoDB にロック取得 │
└─────────────────────┘
        │
        ▼                    ユーザー B が apply しようとする
┌─────────────────────┐              │
│  apply 実行中...     │              ▼
│                     │      ┌─────────────────────┐
│                     │      │ ロック取得失敗       │
│                     │      │ → エラーで待機       │
└─────────────────────┘      └─────────────────────┘
        │
        ▼
┌─────────────────────┐
│ State 更新           │
│ ロック解放           │
└─────────────────────┘
        │
        ▼                    ユーザー B
┌─────────────────────┐      │
│ 完了                 │      ▼
│                     │      ロック取得成功 → apply 実行
└─────────────────────┘
```

## 5.5 Workspace

同じコードで複数の環境（dev/stg/prod）を管理できます。

### Workspace の操作

```bash
# Workspace 一覧
terraform workspace list

# 新規作成
terraform workspace new dev
terraform workspace new prod

# 切り替え
terraform workspace select dev

# 現在の Workspace
terraform workspace show
```

### Workspace を使ったコード

```hcl
locals {
  environment = terraform.workspace

  instance_type = {
    dev  = "t2.micro"
    stg  = "t2.small"
    prod = "t3.medium"
  }
}

resource "aws_instance" "web" {
  instance_type = local.instance_type[local.environment]

  tags = {
    Environment = local.environment
  }
}
```

### Workspace の State 保存先

S3 バックエンドでは、Workspace ごとに異なるパスに保存されます:

```
s3://my-bucket/
  └── env:/
      ├── dev/
      │   └── terraform.tfstate
      ├── stg/
      │   └── terraform.tfstate
      └── prod/
          └── terraform.tfstate
```

### Workspace vs ディレクトリ分離

| 方式 | メリット | デメリット |
|------|----------|------------|
| Workspace | コードが一つで済む | 環境間の差異が表現しづらい |
| ディレクトリ分離 | 環境ごとに独立 | コードの重複が発生 |

小規模なら Workspace、大規模なら ディレクトリ分離が一般的です。

## 5.6 State の注意点

### 1. State ファイルは Git にコミットしない

```gitignore
# .gitignore
*.tfstate
*.tfstate.*
.terraform/
```

### 2. State には機密情報が含まれる

- データベースのパスワード
- API キー
- など

S3 バックエンドでは暗号化を有効にしましょう。

### 3. State を直接編集しない

手動で JSON を編集するのは避け、`terraform state` コマンドを使用してください。

### 4. terraform refresh に注意

```bash
terraform refresh  # State を実際のインフラと同期
```

現在は `terraform apply -refresh-only` が推奨されています。

## 5.7 State のトラブルシューティング

### State がロックされたまま

```bash
# 強制的にロック解除（注意して使用）
terraform force-unlock <LOCK_ID>
```

### State と実際のリソースがずれた

```bash
# State を実際の状態に更新（変更は適用しない）
terraform apply -refresh-only
```

### リソースを作り直したい

```bash
# taint: 次回 apply 時に強制的に再作成
terraform taint aws_instance.web

# untaint: taint を解除
terraform untaint aws_instance.web
```

現在は `terraform apply -replace` が推奨:

```bash
terraform apply -replace="aws_instance.web"
```

## チェックリスト

- [ ] State ファイルの役割を理解した
- [ ] `terraform state` コマンドの使い方を理解した
- [ ] ローカル State の問題点を理解した
- [ ] S3 + DynamoDB バックエンドの設定方法を理解した
- [ ] State ロックの仕組みを理解した
- [ ] Workspace の基本的な使い方を理解した

---

次のチャプター: [モジュール化](06-modules.md)
