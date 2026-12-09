# infra: AWS (ECS Fargate + RDS) の Terraform

夕焼けマルシェを AWS で動かすための Terraform です。

```
Route 53 → ALB(HTTPS) → Fargate(8080: Thruster → Puma) → RDS PostgreSQL
```

## 作るもの

| ステージ | リソース |
|---|---|
| 1 (`enable_app = false`) | VPC、サブネット、セキュリティグループ、RDS、ECR、Secrets Manager(箱だけ)、IAMロール、ECSクラスター、ログ、SNS、RDSのアラーム |
| 2 (`enable_app = true`) | ACM証明書、ALB、ECSタスク定義とサービス、Route 53のレコード、ALBのアラーム |

ステージ2は、`root_domain` のホストゾーンがインターネットから引ける状態(会社のドメインから委任済み)で、ECRにイメージがpushされていることが前提です。

## ドメインの考え方

- サービス全体で**共通のホスト名を1つ**使います(例: `<サービス名>.<会社ドメイン>`)。LINEのチャネル(ミニアプリ)も**1つ**で、エンドポイントURLもこのホスト名です。
- 展開先(イベント)の区別は、ホスト名ではなく**アプリ側のパス**で行う方針です。夕焼けマルシェは、最初の展開先として、今のパス(`/liff/...`)のまま動きます。展開先の追加には、アプリのマルチテナント化(別途の開発)が必要です。
- `root_domain` がこのホスト名になります(`app_subdomain` は空のまま)。サブドメインを付けたいときだけ、`app_subdomain` を設定します。
- 会社のDNSがRoute 53以外にある場合は、`create_hosted_zone = true` にして、このアカウントでホストゾーンを作り、会社のDNS管理者に**NSレコードの追加(委任)**を依頼します。

## 前提

- Terraform は `.tool-versions` のバージョン(asdf)。
- **接続先のAWSアカウントを間違えないこと。** `terraform.tfvars` の `aws_account_id` 以外のアカウントには、`plan` / `apply` が通りません。
- 実行前に、必ず接続先を確認する: `aws sts get-caller-identity`
- 認証は `export AWS_PROFILE=<profile>` か、`aws_profile` 変数で指定する。

## 初回セットアップ

### 1. stateの保存先(S3バケット)を作る(手動、1回だけ)

```bash
BUCKET=<your-terraform-state-bucket>   # 全世界で一意の名前
aws s3api create-bucket --bucket "$BUCKET" --region ap-northeast-1 \
  --create-bucket-configuration LocationConstraint=ap-northeast-1
aws s3api put-bucket-versioning --bucket "$BUCKET" \
  --versioning-configuration Status=Enabled
aws s3api put-public-access-block --bucket "$BUCKET" \
  --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
```

### 2. 設定ファイルを用意する

```bash
cd infra
cp backend.hcl.example backend.hcl            # bucket 名を入れる
cp terraform.tfvars.example terraform.tfvars  # aws_account_id などを入れる
terraform init -backend-config=backend.hcl
```

`backend.hcl` と `terraform.tfvars` は Git に入りません。

### 3. ステージ1を作る

```bash
terraform plan
terraform apply
```

`create_hosted_zone = true` の場合は、ここで作られたホストゾーンのネームサーバーを控え、会社のDNS管理者に**NSレコードの追加(委任)**を依頼します。

```bash
terraform output name_servers
```

委任が反映されたか(例: `dig NS <root_domain>` の結果が、上のネームサーバーになっているか)を確認してから、ステージ2に進んでください。反映前にステージ2を実行すると、証明書の検証が終わりません。

### 4. 秘密の値とイメージを用意する

```bash
# RAILS_MASTER_KEY(production.key の中身)。stateに残さないため、手で入れる
aws secretsmanager put-secret-value \
  --secret-id yuyake-app/rails-master-key \
  --secret-string "$(cat ../config/credentials/production.key)"

# arm64 のイメージを、一意のタグ(例: git SHA)で ECR に push する
ECR=$(terraform output -raw ecr_repository_url)
TAG=$(git rev-parse --short HEAD)
aws ecr get-login-password --region ap-northeast-1 \
  | docker login --username AWS --password-stdin "${ECR%%/*}"
docker build --platform linux/arm64 -t "$ECR:$TAG" ..
docker push "$ECR:$TAG"
```

### 5. ステージ2を作る

ホストゾーンの委任が済んだら、`terraform.tfvars` を変更します。

```hcl
enable_app = true
image_tag  = "<push したタグ>"
```

```bash
terraform plan
terraform apply
```

最後に、LINE Developers の本番用エンドポイントURLに `https://<app_host>` を設定します(`terraform output app_host`)。

## 更新(デプロイ)

新しいイメージを同じ手順でpushし、`image_tag` を変えて `terraform apply` します。ECRのタグは上書きできません(IMMUTABLE)。ロールバックは、前の `image_tag` に戻して `apply` します。

## 初回の管理者ユーザーの作成など(ECS Exec)

```bash
aws ecs execute-command --cluster yuyake-app --task <task-id> \
  --container app --interactive --command "bin/rails console"
```

`<task-id>` は `aws ecs list-tasks --cluster yuyake-app` で調べます。

## 設計メモ

- **NAT Gatewayなし。** タスクはパブリックサブネットに置き、パブリックIPを付けます。入口はALBのセキュリティグループからの8080番だけです。RDSはプライベートサブネットで、タスクからの5432番だけを許可します。
- **DBパスワードはコードにもstateにも出ません。** RDSが Secrets Manager で管理します(`manage_master_user_password`)。
- **冗長化なし。** タスク1つ、RDSはSingle-AZ(コスト優先)。変更するときは、`desired_count` と、`rds.tf` の `multi_az` を変更します。金曜だけタスクを増やす設定は、まだ入れていません。
- **削除保護。** RDSとALBは `deletion_protection = true` です。`terraform destroy` の前に `false` にして `apply` します。RDSは、削除時に最終スナップショットを取ります。
- **VPC。** 専用のVPCを作ります。会社のネットワークとの接続(ピアリングなど)が必要になる場合は、`vpc_cidr` が重ならないよう調整するか、`network.tf` を既存のVPCを参照する形に置き換えます(他のファイルは、`locals.tf` の `vpc_id` などだけを参照しています)。
- **リージョン。** ALBのACM証明書は、ALBと同じ東京リージョンです。
- **HSTS。** アプリは `force_ssl` でHSTSを返します(サブドメインを含む)。`root_domain` の配下のホスト名には、HTTPSでないサイトを置かないでください。会社のドメインそのものには、影響しません。
