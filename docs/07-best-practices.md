# Chapter 7: 実務ベストプラクティス

このチャプターでは、実務で Terraform を使う際のベストプラクティスを学びます。

## 7.1 ディレクトリ構成

### 小規模プロジェクト

```
terraform/
├── main.tf
├── variables.tf
├── outputs.tf
├── versions.tf
├── terraform.tfvars
└── .gitignore
```

### 中規模プロジェクト（環境分離）

```
terraform/
├── environments/
│   ├── dev/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   ├── terraform.tfvars
│   │   └── backend.tf
│   ├── stg/
│   │   └── ...
│   └── prod/
│       └── ...
├── modules/
│   ├── vpc/
│   ├── ec2/
│   └── rds/
└── .gitignore
```

### 大規模プロジェクト（レイヤー分離）

```
terraform/
├── layers/
│   ├── 00-bootstrap/      # State バケット、IAM
│   ├── 10-network/        # VPC、サブネット
│   ├── 20-security/       # Security Groups、WAF
│   ├── 30-database/       # RDS、ElastiCache
│   └── 40-application/    # EC2、ECS、Lambda
├── modules/
│   └── ...
└── environments/
    ├── dev/
    ├── stg/
    └── prod/
```

## 7.2 命名規則

### リソース名

```hcl
# 書式: {project}-{environment}-{component}-{resource}
resource "aws_vpc" "main" {
  tags = {
    Name = "myapp-dev-network-vpc"
  }
}

resource "aws_subnet" "public" {
  tags = {
    Name = "myapp-dev-network-public-1a"
  }
}
```

### Terraform リソース名

```hcl
# 単一リソース: this または main
resource "aws_vpc" "this" { }      # モジュール内
resource "aws_vpc" "main" { }      # ルートモジュール

# 複数リソース: 役割を表す名前
resource "aws_subnet" "public" { }
resource "aws_subnet" "private" { }

# 複数インスタンス: count/for_each 使用時
resource "aws_subnet" "public" {
  count = 2
}
```

### 変数名

```hcl
# スネークケース
variable "instance_type" { }
variable "enable_monitoring" { }

# 接頭辞でグループ化
variable "vpc_cidr" { }
variable "vpc_enable_dns" { }

variable "ec2_instance_type" { }
variable "ec2_volume_size" { }
```

## 7.3 .gitignore

```gitignore
# Terraform
.terraform/
*.tfstate
*.tfstate.*
*.tfvars
!example.tfvars     # サンプルは残す
crash.log
crash.*.log
override.tf
override.tf.json
*_override.tf
*_override.tf.json
.terraformrc
terraform.rc
.terraform.lock.hcl # チームで固定する場合はコミット推奨

# IDE
.idea/
*.swp
*.swo
.vscode/

# OS
.DS_Store
Thumbs.db
```

## 7.4 セキュリティ

### 機密情報の管理

```hcl
# NG: ハードコード
resource "aws_db_instance" "main" {
  password = "mysecretpassword"  # 絶対ダメ！
}

# OK: 変数 + sensitive
variable "db_password" {
  type      = string
  sensitive = true
}

resource "aws_db_instance" "main" {
  password = var.db_password
}
```

### 機密情報の渡し方

```bash
# 環境変数
export TF_VAR_db_password="secretpassword"
terraform apply

# または AWS Secrets Manager から取得
data "aws_secretsmanager_secret_version" "db_password" {
  secret_id = "myapp/db/password"
}

resource "aws_db_instance" "main" {
  password = data.aws_secretsmanager_secret_version.db_password.secret_string
}
```

### IAM 最小権限の原則

```hcl
# NG: 広すぎる権限
resource "aws_iam_role_policy" "too_permissive" {
  policy = jsonencode({
    Statement = [{
      Effect   = "Allow"
      Action   = "*"
      Resource = "*"
    }]
  })
}

# OK: 必要最小限
resource "aws_iam_role_policy" "minimal" {
  policy = jsonencode({
    Statement = [{
      Effect = "Allow"
      Action = [
        "s3:GetObject",
        "s3:PutObject"
      ]
      Resource = "arn:aws:s3:::my-bucket/*"
    }]
  })
}
```

## 7.5 コードレビューとCI/CD

### GitHub Actions の例

```yaml
# .github/workflows/terraform.yml
name: Terraform

on:
  pull_request:
    paths:
      - 'terraform/**'
  push:
    branches:
      - main
    paths:
      - 'terraform/**'

jobs:
  terraform:
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: terraform

    steps:
      - uses: actions/checkout@v4

      - uses: hashicorp/setup-terraform@v3
        with:
          terraform_version: 1.6.0

      - name: Terraform Format
        run: terraform fmt -check -recursive

      - name: Terraform Init
        run: terraform init -backend=false

      - name: Terraform Validate
        run: terraform validate

      # PR 時のみ plan を実行
      - name: Terraform Plan
        if: github.event_name == 'pull_request'
        run: terraform plan -no-color
        env:
          AWS_ACCESS_KEY_ID: ${{ secrets.AWS_ACCESS_KEY_ID }}
          AWS_SECRET_ACCESS_KEY: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
```

### PR コメントに plan 結果を表示

```yaml
      - name: Terraform Plan
        id: plan
        if: github.event_name == 'pull_request'
        run: terraform plan -no-color
        continue-on-error: true

      - name: Comment PR
        if: github.event_name == 'pull_request'
        uses: actions/github-script@v7
        with:
          script: |
            const output = `#### Terraform Plan 📖
            \`\`\`
            ${{ steps.plan.outputs.stdout }}
            \`\`\`
            `;
            github.rest.issues.createComment({
              issue_number: context.issue.number,
              owner: context.repo.owner,
              repo: context.repo.repo,
              body: output
            })
```

## 7.6 コードの品質

### terraform fmt

コードを自動フォーマット:

```bash
# 確認のみ
terraform fmt -check -recursive

# 修正を適用
terraform fmt -recursive
```

### terraform validate

構文チェック:

```bash
terraform validate
```

### tflint

追加の静的解析:

```bash
# インストール
brew install tflint

# 実行
tflint
```

`.tflint.hcl` 設定例:

```hcl
plugin "aws" {
  enabled = true
  version = "0.27.0"
  source  = "github.com/terraform-linters/tflint-ruleset-aws"
}

rule "terraform_naming_convention" {
  enabled = true
}

rule "terraform_documented_variables" {
  enabled = true
}
```

### checkov

セキュリティスキャン:

```bash
# インストール
pip install checkov

# 実行
checkov -d .
```

## 7.7 State の分割

### なぜ分割するか

- blast radius（影響範囲）を小さくする
- 実行時間を短縮する
- チーム間の競合を減らす

### 分割の例

```
layers/
├── 10-network/          # State 1: VPC、サブネット
├── 20-database/         # State 2: RDS
└── 30-application/      # State 3: EC2、ECS
```

### State 間の参照

```hcl
# 30-application/main.tf

# network レイヤーの State を参照
data "terraform_remote_state" "network" {
  backend = "s3"
  config = {
    bucket = "my-terraform-state"
    key    = "network/terraform.tfstate"
    region = "ap-northeast-1"
  }
}

# 参照して使用
resource "aws_instance" "web" {
  subnet_id = data.terraform_remote_state.network.outputs.public_subnet_ids[0]
}
```

## 7.8 リソースのライフサイクル

### prevent_destroy

重要なリソースの誤削除を防止:

```hcl
resource "aws_db_instance" "main" {
  # ...

  lifecycle {
    prevent_destroy = true
  }
}
```

### ignore_changes

特定の属性の変更を無視:

```hcl
resource "aws_instance" "web" {
  # ...

  lifecycle {
    ignore_changes = [
      ami,        # AMI の変更を無視
      user_data,  # user_data の変更を無視
    ]
  }
}
```

### create_before_destroy

削除前に新しいリソースを作成:

```hcl
resource "aws_instance" "web" {
  # ...

  lifecycle {
    create_before_destroy = true
  }
}
```

## 7.9 移行戦略

### 既存リソースの取り込み

```bash
# 1. コードを書く
# 2. import する
terraform import aws_vpc.main vpc-0123456789abcdef

# 3. plan で差分を確認
terraform plan

# 4. 差分がなくなるまでコードを調整
```

### moved ブロック（リファクタリング）

```hcl
# リソース名を変更する場合
moved {
  from = aws_instance.web
  to   = aws_instance.web_server
}

# モジュールに移動する場合
moved {
  from = aws_vpc.main
  to   = module.vpc.aws_vpc.this
}
```

## 7.10 トラブルシューティング Tips

### デバッグログ

```bash
# 詳細ログを有効化
export TF_LOG=DEBUG
terraform plan

# ファイルに出力
export TF_LOG=DEBUG
export TF_LOG_PATH=./terraform.log
terraform plan
```

### plan の詳細表示

```bash
# 詳細な差分を表示
terraform plan -out=plan.out
terraform show -json plan.out | jq
```

### State の操作

```bash
# State の一覧
terraform state list

# 特定リソースの詳細
terraform state show aws_vpc.main

# リソースの削除（実際のリソースは削除しない）
terraform state rm aws_instance.temp

# リソースの移動
terraform state mv aws_instance.old aws_instance.new
```

## 7.11 チーム開発のルール例

### 運用ルール

1. **main ブランチへの直接 push 禁止**
2. **PR には最低 1 人のレビューが必要**
3. **plan 結果を PR にコメント**
4. **apply は main マージ後に自動実行**（または手動承認）

### コミットメッセージ

```
feat: Add RDS instance for application database
fix: Update security group to allow HTTPS
refactor: Move VPC resources to module
docs: Update README with new deployment steps
```

### PR テンプレート

```markdown
## 変更内容
<!-- 何を変更したか -->

## 理由
<!-- なぜ変更が必要か -->

## terraform plan 結果
<!-- plan の出力を貼り付け -->

## チェックリスト
- [ ] terraform fmt を実行した
- [ ] terraform validate が成功した
- [ ] 機密情報がコードに含まれていない
- [ ] 必要に応じてドキュメントを更新した
```

## チェックリスト

- [ ] プロジェクト規模に応じたディレクトリ構成を理解した
- [ ] 命名規則の重要性を理解した
- [ ] 機密情報の安全な管理方法を理解した
- [ ] CI/CD パイプラインの基本を理解した
- [ ] tflint, checkov などの静的解析ツールを知った
- [ ] State 分割の考え方を理解した
- [ ] lifecycle ブロックの使い方を理解した

---

これでハンズオンは完了です。お疲れ様でした！

[README に戻る](../README.md)
