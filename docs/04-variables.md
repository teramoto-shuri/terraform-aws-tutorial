# Chapter 4: 変数と出力

このチャプターでは、Terraform の変数システムを学びます。

## 4.1 なぜ変数を使うのか

### 変数なしの場合（ハードコード）

```hcl
resource "aws_vpc" "main" {
  cidr_block = "10.0.0.0/16"  # 直接書いてる

  tags = {
    Name        = "myapp-dev-vpc"      # 直接書いてる
    Environment = "dev"                 # 直接書いてる
    Project     = "myapp"               # 直接書いてる
  }
}

resource "aws_subnet" "public" {
  tags = {
    Name        = "myapp-dev-subnet"   # また同じこと書いてる...
    Environment = "dev"                 # また同じ...
    Project     = "myapp"               # また同じ...
  }
}
```

**問題点:**
- 同じ値を何度も書いている
- 環境を変えたい時、全部書き換える必要がある
- 書き間違いが起きやすい

### 変数ありの場合

```hcl
# 変数で定義
variable "environment" {
  default = "dev"
}

locals {
  name_prefix = "myapp-${var.environment}"
  common_tags = {
    Environment = var.environment
    Project     = "myapp"
  }
}

# 使う側はスッキリ
resource "aws_vpc" "main" {
  cidr_block = var.vpc_cidr

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-vpc"
  })
}
```

**メリット:**
- 1箇所変えれば全部変わる
- 環境ごとに値を切り替えやすい
- コードがスッキリする

## 4.2 ファイル分割の仕組み

### 重要: Terraform は同じフォルダの .tf を全部読む

```
project/
├── main.tf        ──┐
├── variables.tf   ──┼── 全部まとめて1つとして読み込まれる
├── locals.tf      ──┤
└── outputs.tf     ──┘
```

つまり：
- `variables.tf` に書いた変数は `main.tf` で使える
- `locals.tf` に書いた値も `main.tf` で使える
- **ファイルを分けるのは人間が見やすくするため**

```
┌─────────────────────────────────────────────────────┐
│ Terraform から見ると...                              │
│                                                     │
│   main.tf + variables.tf + locals.tf + outputs.tf   │
│   ↓                                                 │
│   1つの大きなファイルと同じ扱い                       │
└─────────────────────────────────────────────────────┘
```

### ファイル分割の例

```
project/
├── main.tf          # リソース定義（EC2, VPC など）
├── variables.tf     # variable ブロックをまとめる
├── locals.tf        # locals ブロックをまとめる
├── outputs.tf       # output ブロックをまとめる
└── terraform.tfvars # 変数の「値」を書く
```

小規模なら全部 `main.tf` に書いても OK です。

## 4.3 3種類の変数

Terraform には 3 種類の変数があります。

```
┌─────────────────────────────────────────────────────────────┐
│                                                             │
│   外部から入力 ──→ variable ──→ コード内で使う              │
│                      │                                      │
│                      ↓                                      │
│                   locals ──→ 計算・加工して使う             │
│                      │                                      │
│                      ↓                                      │
│                   output ──→ 外部に出力                     │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

| 種類 | 書き方 | 参照方法 | 用途 |
|------|--------|----------|------|
| variable | `variable "xxx" {}` | `var.xxx` | 外からもらう値 |
| local | `locals { xxx = ... }` | `local.xxx` | 内部で計算する値 |
| output | `output "xxx" {}` | - | 外に見せる値 |

## 4.4 variable（入力変数）

外部から値を受け取るための変数です。

### 基本の書き方

```hcl
variable "変数名" {
  description = "説明文"
  type        = 型
  default     = デフォルト値
}
```

### 具体例

```hcl
# variables.tf

# 文字列の変数
variable "project_name" {
  description = "プロジェクト名"
  type        = string
  default     = "myapp"
}

# 数値の変数
variable "instance_count" {
  description = "作成するインスタンス数"
  type        = number
  default     = 1
}

# 真偽値の変数
variable "enable_monitoring" {
  description = "モニタリングを有効にするか"
  type        = bool
  default     = false
}

# 必須の変数（default がない）
variable "environment" {
  description = "環境名 (dev/stg/prod)"
  type        = string
  # default なし = 必ず値を渡す必要がある
}
```

### 使い方

```hcl
# main.tf

resource "aws_instance" "web" {
  instance_type = "t2.micro"          # ← 直接書く場合

  tags = {
    Name = var.project_name           # ← var.変数名 で参照
  }
}
```

変数を定義すれば、その変数を使えます：

```hcl
# variables.tf で定義
variable "instance_type" {
  default = "t2.micro"
}

# main.tf で使用
resource "aws_instance" "web" {
  instance_type = var.instance_type   # ← 定義した変数を参照
}
```

**注意:** `var.xxx` で参照できるのは、自分で `variable` ブロックを書いて定義したものだけです。

### 型の種類

```hcl
# 基本型
type = string    # 文字列  "hello"
type = number    # 数値    123, 3.14
type = bool      # 真偽値  true, false

# リスト（配列）
type = list(string)
# 例: ["ap-northeast-1a", "ap-northeast-1c"]

# マップ（連想配列）
type = map(string)
# 例: { Name = "web", Env = "dev" }
```

### 変数の値を渡す方法

#### 方法1: default を書く

```hcl
variable "region" {
  default = "ap-northeast-1"  # これが使われる
}
```

#### 方法2: terraform.tfvars ファイル

```hcl
# terraform.tfvars（自動で読み込まれる）
project_name = "myapp"
environment  = "dev"
instance_count = 2
```

#### 方法3: コマンドラインで渡す

```bash
terraform apply -var="environment=prod"
```

#### 方法4: 環境変数

```bash
export TF_VAR_environment="dev"
terraform apply
```

## 4.5 local（ローカル変数）

コード内で計算・加工した値を使い回すための変数です。

### なぜ local を使うのか

```hcl
# local を使わない場合（同じことを何度も書く）
resource "aws_vpc" "main" {
  tags = {
    Name        = "myapp-dev-vpc"
    Environment = "dev"
    Project     = "myapp"
  }
}

resource "aws_subnet" "public" {
  tags = {
    Name        = "myapp-dev-subnet"
    Environment = "dev"       # ← また同じ
    Project     = "myapp"     # ← また同じ
  }
}
```

```hcl
# local を使う場合（まとめて定義）
locals {
  common_tags = {
    Environment = "dev"
    Project     = "myapp"
  }
}

resource "aws_vpc" "main" {
  tags = merge(local.common_tags, {
    Name = "myapp-dev-vpc"
  })
}

resource "aws_subnet" "public" {
  tags = merge(local.common_tags, {
    Name = "myapp-dev-subnet"
  })
}
```

### 基本の書き方

```hcl
# locals.tf

locals {
  # 単純な値
  environment = "dev"

  # 計算・結合
  name_prefix = "myapp-${local.environment}"

  # 共通タグ（これが超便利）
  common_tags = {
    Project     = "myapp"
    Environment = local.environment
    ManagedBy   = "Terraform"
  }
}
```

### variable と local を組み合わせる

```hcl
# variables.tf
variable "project_name" {
  default = "myapp"
}

variable "environment" {
  default = "dev"
}

# locals.tf
locals {
  # variable を使って計算
  name_prefix = "${var.project_name}-${var.environment}"

  common_tags = {
    Project     = var.project_name
    Environment = var.environment
  }
}

# main.tf
resource "aws_vpc" "main" {
  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-vpc"   # "myapp-dev-vpc"
  })
}
```

### variable と local の違い

```
┌─────────────────────────────────────────────────────────┐
│                                                         │
│   variable                    local                     │
│   ─────────                   ─────                     │
│   外から値をもらう             中で計算する               │
│                                                         │
│   例:                         例:                       │
│   - 環境名 (dev/prod)         - 名前の組み立て           │
│   - インスタンス数             - 共通タグ                 │
│   - CIDR ブロック              - 条件分岐の結果           │
│                                                         │
└─────────────────────────────────────────────────────────┘
```

## 4.6 output（出力変数）

作成したリソースの情報を外部に見せるための変数です。

### なぜ output を使うのか

```bash
# apply 後にこういう情報が欲しい
$ terraform apply
...
Outputs:

instance_public_ip = "54.178.xxx.xxx"
web_url = "http://54.178.xxx.xxx"
```

### 基本の書き方

```hcl
# outputs.tf

output "vpc_id" {
  description = "作成した VPC の ID"
  value       = aws_vpc.main.id
}

output "instance_public_ip" {
  description = "EC2 のパブリック IP"
  value       = aws_instance.web.public_ip
}

output "web_url" {
  description = "Web サーバーの URL"
  value       = "http://${aws_instance.web.public_ip}"
}
```

### 出力値の確認

```bash
# すべての出力を表示
terraform output

# 特定の出力のみ
terraform output web_url
```

## 4.7 実践: 変数でコードを整理する

### ファイル構成

```
examples/02-vpc-ec2/
├── main.tf           # リソース定義
├── variables.tf      # 変数定義
├── locals.tf         # ローカル変数
├── outputs.tf        # 出力定義
└── terraform.tfvars  # 変数の値
```

### variables.tf

```hcl
variable "project_name" {
  description = "プロジェクト名"
  type        = string
  default     = "handson"
}

variable "environment" {
  description = "環境名"
  type        = string
  default     = "dev"
}

variable "vpc_cidr" {
  description = "VPC の CIDR"
  type        = string
  default     = "10.0.0.0/16"
}
```

### locals.tf

```hcl
locals {
  name_prefix = "${var.project_name}-${var.environment}"

  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}
```

### main.tf

```hcl
resource "aws_vpc" "main" {
  cidr_block = var.vpc_cidr

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-vpc"
  })
}
```

### outputs.tf

```hcl
output "vpc_id" {
  value = aws_vpc.main.id
}
```

### terraform.tfvars

```hcl
project_name = "myapp"
environment  = "dev"
```

## 4.8 まとめ

```
┌──────────────────────────────────────────────────────────┐
│                     変数の流れ                            │
│                                                          │
│   terraform.tfvars ─┐                                    │
│   コマンドライン ────┼──→ variable ──→ locals ──→ output  │
│   環境変数 ─────────┘      ↓            ↓                │
│                          main.tf で使う                   │
│                                                          │
└──────────────────────────────────────────────────────────┘

variable: 外から値をもらう
local:    中で計算・まとめる
output:   外に結果を見せる
```

## チェックリスト

- [ ] ファイル分割しても同じフォルダなら参照できることを理解した
- [ ] variable は外からもらう値だと理解した
- [ ] local は中で計算・まとめる値だと理解した
- [ ] output は外に見せる値だと理解した
- [ ] terraform.tfvars で変数の値を渡せることを理解した
- [ ] `var.xxx`、`local.xxx` の書き方を理解した

---

次のチャプター: [State管理](05-state.md)
