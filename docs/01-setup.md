# Chapter 1: 環境構築

このチャプターでは、Terraform を使用するための環境を構築します。

## 1.1 AWS アカウントの作成

### アカウント作成手順

1. [AWS公式サイト](https://aws.amazon.com/jp/) にアクセス
2. 「無料アカウントを作成」をクリック
3. 以下の情報を入力:
   - メールアドレス
   - パスワード
   - AWSアカウント名
4. 連絡先情報を入力
5. 支払い情報（クレジットカード）を登録
6. 電話番号認証を完了
7. サポートプランは「ベーシック（無料）」を選択

### IAM ユーザーの作成（重要）

ルートアカウントは日常的に使用せず、IAM ユーザーを作成して使用します。

1. AWS マネジメントコンソールにログイン
2. 「IAM」サービスを検索して開く
3. 左メニューから「ユーザー」→「ユーザーを作成」
4. ユーザー名を入力（例: `terraform-user`）
5. 「AWS マネジメントコンソールへのユーザーアクセスを提供する」にチェック
6. 「次へ」をクリック
7. 「ポリシーを直接アタッチする」を選択
8. 「AdministratorAccess」にチェック（学習用。本番環境では最小権限を推奨）
9. ユーザーを作成

### アクセスキーの発行

1. 作成したユーザーをクリック
2. 「セキュリティ認証情報」タブを開く
3. 「アクセスキーを作成」をクリック
4. 「コマンドラインインターフェイス (CLI)」を選択
5. アクセスキーIDとシークレットアクセスキーをメモ（**一度しか表示されません**）

## 1.2 AWS CLI のインストール

### Windows

```powershell
# MSI インストーラーをダウンロードして実行
# https://awscli.amazonaws.com/AWSCLIV2.msi

# または winget を使用
winget install Amazon.AWSCLI
```

### macOS

```bash
# Homebrew を使用
brew install awscli

# または公式インストーラー
curl "https://awscli.amazonaws.com/AWSCLIV2.pkg" -o "AWSCLIV2.pkg"
sudo installer -pkg AWSCLIV2.pkg -target /
```

### Linux

```bash
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install
```

### インストール確認

```bash
aws --version
# aws-cli/2.x.x Python/3.x.x ...
```

## 1.3 AWS CLI の設定

### 認証情報の設定

```bash
aws configure
```

以下の情報を入力:

```
AWS Access Key ID [None]: <発行したアクセスキーID>
AWS Secret Access Key [None]: <発行したシークレットアクセスキー>
Default region name [None]: ap-northeast-1
Default output format [None]: json
```

### 設定確認

```bash
# 認証が正しく設定されているか確認
aws sts get-caller-identity
```

成功すると以下のような出力が表示されます:

```json
{
    "UserId": "AIDAXXXXXXXXXXXXXXXXX",
    "Account": "123456789012",
    "Arn": "arn:aws:iam::123456789012:user/terraform-user"
}
```

## 1.4 Terraform のインストール

### Windows

```powershell
# Chocolatey を使用
choco install terraform

# または winget を使用
winget install Hashicorp.Terraform

# または手動インストール
# https://developer.hashicorp.com/terraform/downloads から ZIP をダウンロード
# 解凍して terraform.exe を PATH の通ったディレクトリに配置
```

### macOS

```bash
# Homebrew を使用（推奨）
brew tap hashicorp/tap
brew install hashicorp/tap/terraform
```

### Linux

```bash
# Ubuntu/Debian
wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install terraform
```

### インストール確認

```bash
terraform version
# Terraform v1.x.x
```

## 1.5 エディタの準備

VSCode に Terraform 拡張機能をインストールすることを推奨します。

1. VSCode を開く
2. 拡張機能（Ctrl+Shift+X）を開く
3. 「HashiCorp Terraform」を検索してインストール

この拡張機能により以下の機能が使えます:
- シンタックスハイライト
- 自動補完
- フォーマット
- 定義へのジャンプ

## 1.6 動作確認

作業ディレクトリを作成して、簡単なテストを行います。

```bash
# 作業ディレクトリの作成
mkdir terraform-test
cd terraform-test
```

`main.tf` ファイルを作成:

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
}

# AWS アカウント情報を取得するデータソース
data "aws_caller_identity" "current" {}

# 取得した情報を出力
output "account_id" {
  value = data.aws_caller_identity.current.account_id
}
```

初期化と実行:

```bash
# 初期化（プロバイダーのダウンロード）
terraform init

# 実行計画の確認
terraform plan

# 適用（この例ではリソースは作成されません）
terraform apply
```

`apply` を実行すると、AWS アカウント ID が表示されれば成功です。

## チェックリスト

- [ ] AWS アカウントを作成した
- [ ] IAM ユーザーを作成し、アクセスキーを発行した
- [ ] AWS CLI をインストールし、`aws configure` で設定した
- [ ] `aws sts get-caller-identity` が成功した
- [ ] Terraform をインストールした
- [ ] `terraform version` でバージョンが表示された
- [ ] 動作確認でアカウント ID が表示された

---

次のチャプター: [Terraform基礎](02-basics.md)
