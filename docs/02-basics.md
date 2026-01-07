# Chapter 2: Terraform 基礎

このチャプターでは、Terraform の基本概念と HCL（HashiCorp Configuration Language）構文を学びます。

## 2.1 Terraform とは

### Infrastructure as Code (IaC)

Terraform は HashiCorp 社が開発した IaC ツールです。

**IaC のメリット:**
- インフラ構成をコードで管理できる
- バージョン管理（Git）で変更履歴を追跡できる
- 同じ環境を何度でも再現できる
- レビュープロセスを導入できる
- 手作業によるミスを減らせる

### Terraform の特徴

| 特徴 | 説明 |
|------|------|
| 宣言的 | 「どうなってほしいか」を記述する（手順ではない） |
| マルチクラウド | AWS, GCP, Azure など複数のプロバイダーに対応 |
| 状態管理 | 現在のインフラ状態を State ファイルで管理 |
| 依存関係解決 | リソース間の依存関係を自動で解決 |

## 2.2 Terraform のワークフロー

```
┌─────────────────────────────────────────────────────────────┐
│                                                             │
│   Write          Plan           Apply          Destroy      │
│   (コード作成)    (計画確認)      (適用)         (削除)       │
│                                                             │
│   .tf ファイル → terraform plan → terraform apply → 完了    │
│        ↑              │               │                     │
│        │              ↓               ↓                     │
│        │         差分を表示      リソース作成/更新            │
│        │                                                    │
│        └──────── 修正が必要なら戻る ─────────┘               │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

### 主要コマンド

| コマンド | 説明 |
|----------|------|
| `terraform init` | 初期化。プロバイダーのダウンロード |
| `terraform plan` | 実行計画の表示。実際には何も変更しない |
| `terraform apply` | リソースの作成/更新を適用 |
| `terraform destroy` | 管理しているリソースをすべて削除 |
| `terraform fmt` | コードのフォーマット |
| `terraform validate` | 構文チェック |
| `terraform show` | 現在の State を表示 |

### プロバイダーとは

Terraform 本体は「汎用エンジン」であり、AWS の操作方法は知りません。
AWS を操作するための「プラグイン」が **プロバイダー** です。

```
┌─────────────────────────────────────────────────────────────┐
│                    Terraform 本体                            │
│              （HCLを読んで実行する仕組み）                      │
└─────────────────────────────────────────────────────────────┘
                          │
                          │ 「AWSにVPC作って」と言われても
                          │ AWS の API は知らない...
                          ▼
┌─────────────────────────────────────────────────────────────┐
│                  AWS プロバイダー                             │
│         （AWS API を叩くためのプラグイン）                      │
│                                                             │
│  - aws_vpc の作り方を知っている                               │
│  - aws_instance の作り方を知っている                          │
│  - AWS の認証方法を知っている                                 │
└─────────────────────────────────────────────────────────────┘
```

例えるなら:

| 例え | Terraform本体 | プロバイダー |
|------|--------------|-------------|
| スマホ | 本体 | 各種アプリ |
| ブラウザ | Chrome本体 | 拡張機能 |
| ゲーム機 | 本体 | ゲームソフト |

### terraform init の詳細

`terraform init` を実行すると:

1. `.tf` ファイルを読む
2. 「あ、AWS プロバイダーが必要だな」と判断
3. インターネットからダウンロード
4. `.terraform/` フォルダに保存

```
プロジェクト/
├── main.tf
└── .terraform/              ← ここにダウンロードされる
    └── providers/
        └── hashicorp/
            └── aws/
```

### terraform init が必要なとき・不要なとき

```
terraform init が必要
├── 最初のセットアップ時
├── 新しいプロバイダーを追加したとき
├── プロバイダーのバージョンを変更したとき
├── 新しいモジュールを追加したとき
└── バックエンドの設定を変更したとき

terraform init が不要（plan/apply だけでOK）
├── リソースを追加・変更・削除したとき
├── 変数の値を変えたとき
└── 既存コードの修正
```

## 2.3 HCL 基本構文

### ブロック構造

HCL は「ブロック」の集まりで構成されます。

```hcl
ブロックタイプ "ラベル1" "ラベル2" {
  引数名 = 値

  ネストブロック {
    ...
  }
}
```

### 主要なブロックタイプ

#### terraform ブロック

Terraform 自体の設定を行います。

```hcl
terraform {
  # Terraform のバージョン制約
  required_version = ">= 1.0.0"

  # 使用するプロバイダーの定義
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # State の保存先（後の章で詳しく説明）
  # backend "s3" {
  #   bucket = "my-terraform-state"
  #   key    = "terraform.tfstate"
  #   region = "ap-northeast-1"
  # }
}
```

#### provider ブロック

クラウドプロバイダーの設定を行います。

```hcl
provider "aws" {
  region = "ap-northeast-1"

  # タグをすべてのリソースに自動付与
  default_tags {
    tags = {
      Environment = "dev"
      ManagedBy   = "Terraform"
    }
  }
}
```

#### resource ブロック

作成するリソースを定義します。

```hcl
resource "リソースタイプ" "リソース名" {
  # 引数
}

# 例: S3 バケット
resource "aws_s3_bucket" "example" {
  bucket = "my-unique-bucket-name-12345"
}

# 例: EC2 インスタンス
resource "aws_instance" "web" {
  ami           = "ami-0abcdef1234567890"
  instance_type = "t2.micro"

  tags = {
    Name = "HelloWorld"
  }
}
```

#### data ブロック

既存のリソースや外部情報を参照します。

```hcl
# 最新の Amazon Linux 2 AMI を取得
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }
}

# 参照方法: data.aws_ami.amazon_linux.id
```

#### variable ブロック

入力変数を定義します（Chapter 4 で詳しく説明）。

```hcl
variable "instance_type" {
  description = "EC2 インスタンスタイプ"
  type        = string
  default     = "t2.micro"
}

# 参照方法: var.instance_type
```

#### output ブロック

出力値を定義します。

```hcl
output "instance_public_ip" {
  description = "EC2 インスタンスのパブリック IP"
  value       = aws_instance.web.public_ip
}
```

#### locals ブロック

ローカル変数を定義します。

```hcl
locals {
  project_name = "my-project"
  environment  = "dev"
  common_tags = {
    Project     = local.project_name
    Environment = local.environment
  }
}

# 参照方法: local.project_name
```

## 2.4 データ型

### 基本型

```hcl
# 文字列
name = "hello"

# 数値
count = 3
price = 10.5

# 真偽値
enabled = true
```

### コレクション型

```hcl
# リスト（配列）
availability_zones = ["ap-northeast-1a", "ap-northeast-1c"]

# マップ（連想配列）
tags = {
  Name        = "web-server"
  Environment = "production"
}

# セット（重複なしリスト）
# 主に内部的に使用される
```

### 構造型

```hcl
# オブジェクト
variable "instance_config" {
  type = object({
    instance_type = string
    volume_size   = number
    public        = bool
  })
  default = {
    instance_type = "t2.micro"
    volume_size   = 20
    public        = true
  }
}
```

## 2.5 参照と式

### リソース属性の参照

```hcl
# 書式: リソースタイプ.リソース名.属性
resource "aws_vpc" "main" {
  cidr_block = "10.0.0.0/16"
}

resource "aws_subnet" "public" {
  vpc_id     = aws_vpc.main.id  # VPC の ID を参照
  cidr_block = "10.0.1.0/24"
}
```

### 文字列補間

```hcl
locals {
  environment = "dev"
  name_prefix = "myapp-${local.environment}"  # "myapp-dev"
}
```

### 条件式

```hcl
# 条件 ? 真の場合 : 偽の場合
instance_type = var.environment == "production" ? "t3.large" : "t2.micro"
```

### for 式

```hcl
# リストの変換
upper_names = [for name in var.names : upper(name)]

# マップの変換
name_map = { for name in var.names : name => upper(name) }
```

## 2.6 よく使う組み込み関数

| 関数 | 説明 | 例 |
|------|------|-----|
| `format` | 文字列フォーマット | `format("Hello, %s!", "World")` |
| `join` | リストを結合 | `join(", ", ["a", "b", "c"])` → `"a, b, c"` |
| `split` | 文字列を分割 | `split(",", "a,b,c")` → `["a", "b", "c"]` |
| `length` | 長さを取得 | `length(["a", "b"])` → `2` |
| `lookup` | マップから取得 | `lookup(map, key, default)` |
| `merge` | マップを結合 | `merge(map1, map2)` |
| `file` | ファイル読み込み | `file("script.sh")` |
| `templatefile` | テンプレート展開 | `templatefile("user_data.tpl", { name = "test" })` |
| `cidrsubnet` | CIDR 計算 | `cidrsubnet("10.0.0.0/16", 8, 1)` → `"10.0.1.0/24"` |

## 2.7 ファイル構成

Terraform は同一ディレクトリ内の `.tf` ファイルをすべて読み込みます。

### 推奨ファイル構成

```
project/
├── main.tf          # メインのリソース定義
├── variables.tf     # 変数定義
├── outputs.tf       # 出力定義
├── providers.tf     # プロバイダー設定
├── terraform.tfvars # 変数の値（Git にコミットしない場合も）
└── versions.tf      # バージョン制約（terraform ブロック）
```

小規模なプロジェクトでは、すべてを `main.tf` にまとめても問題ありません。

## 2.8 実践: 基本構文を試す

`examples/01-basic/` ディレクトリで実際に試してみましょう。

```bash
cd examples/01-basic
terraform init
terraform plan
terraform apply
```

## チェックリスト

- [ ] Terraform の宣言的アプローチを理解した
- [ ] `init`, `plan`, `apply`, `destroy` の役割を理解した
- [ ] ブロック構造（terraform, provider, resource, data）を理解した
- [ ] 変数の参照方法（`var.xxx`, `local.xxx`, `resource.name.attr`）を理解した
- [ ] 基本的なデータ型を理解した

---

次のチャプター: [リソース作成](03-first-resource.md)
