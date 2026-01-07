# Terraform AWS ハンズオン

Terraform を使って AWS リソースを構築するための実践的なハンズオン資料です。
基礎から実務レベルまでステップバイステップで学べます。

## 対象者

- Terraform を初めて使う方
- Infrastructure as Code (IaC) の基礎を学びたい方
- AWS リソースをコードで管理したい方

## 前提条件

- 基本的なコマンドライン操作ができること
- AWS の基本概念（EC2, VPC など）を理解していること

## カリキュラム

| Chapter | タイトル | 内容 |
|---------|---------|------|
| 1 | [環境構築](docs/01-setup.md) | AWS CLI, Terraform のインストールと設定 |
| 2 | [Terraform基礎](docs/02-basics.md) | HCL構文、基本コマンド、ワークフロー |
| 3 | [リソース作成](docs/03-first-resource.md) | VPC + EC2 のミニマム構成を作成 |
| 4 | [変数と出力](docs/04-variables.md) | variables, locals, outputs の使い方 |
| 5 | [State管理](docs/05-state.md) | tfstate の仕組みとリモートバックエンド |
| 6 | [モジュール化](docs/06-modules.md) | 再利用可能なモジュールの作成 |
| 7 | [実務Tips](docs/07-best-practices.md) | 命名規則、ディレクトリ構成、CI/CD |

## ディレクトリ構成

```
terraform/
├── README.md           # このファイル
├── docs/               # ハンズオン資料
│   ├── 01-setup.md
│   ├── 02-basics.md
│   ├── 03-first-resource.md
│   ├── 04-variables.md
│   ├── 05-state.md
│   ├── 06-modules.md
│   └── 07-best-practices.md
└── examples/           # サンプルコード
    ├── 01-basic/       # 基本的な構文サンプル
    ├── 02-vpc-ec2/     # VPC + EC2 構成
    └── 03-modules/     # モジュール化サンプル
```

## 学習の進め方

1. Chapter 1 から順番に進めてください
2. 各 Chapter のサンプルコードは `examples/` フォルダにあります
3. 実際に手を動かしながら進めることをお勧めします

## 注意事項

- ハンズオンで作成した AWS リソースは**課金対象**になる場合があります
- 学習後は必ず `terraform destroy` でリソースを削除してください
- 無料枠の範囲内で収まる構成にしていますが、利用状況により課金される可能性があります

## 所要時間目安

全 Chapter を通して学習する場合、数時間程度を見込んでください。

---

では、[Chapter 1: 環境構築](docs/01-setup.md) から始めましょう！
