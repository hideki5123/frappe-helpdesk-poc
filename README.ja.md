# frappe-helpdesk-poc

[Frappe Helpdesk](https://github.com/frappe/helpdesk) を Docker Compose で
ローカルに立ち上げ、**任意の単一ネットワークインターフェース**(VPN の IP・
LAN の IP・localhost)にだけ公開する評価用構成です。`0.0.0.0` には公開しません。
チケット・SLA・ナレッジベース(Tiptap ベースのエディタ)を本番導入前に試す用途を
想定しています。

English version: [README.md](README.md)

## 仕組み

`docker-compose.yml` と `init.sh` は公式
[`frappe/helpdesk` の docker セットアップ](https://github.com/frappe/helpdesk/tree/main/docker)
(開発ベンチ方式: `frappe/bench` コンテナ内でベンチをビルドして起動)をベースに、
評価用に4点を直したものです:

- **単一インターフェース公開** — UI(`:8000`)と socketio(`:9000`)を
  `${BIND_IP}` のみにバインド。その IP に到達できる相手(VPN ピア、LAN 内ホスト、
  `127.0.0.1` なら自分だけ)しか届きません
- **ベンチの永続化** — upstream の compose はコンテナ再作成のたびにソースから
  全ビルドやり直し+サイト再作成(DB 上書き)になりますが、この構成では named
  volume に永続化され、再起動は数秒で済みます
- **シークレットのハードコード排除** — DB root と管理者のパスワードは
  `setup.sh` がランダム生成して `.env` に書きます
- **動く MariaDB ヘルスチェック** — `mariadb:10.8` には `healthcheck.sh` が
  入っていますが必要な healthcheck ユーザーがいないため、`mariadb-admin ping`
  方式に変更しています

さらに `bench use` が `serve_default_site` を設定するため、バインド先 IP に
向けたどんなホスト名でもサイトが応答します。

## 必要なもの

- Docker + Compose v2
- バインド先の IP アドレス: VPN インターフェース(WireGuard、Tailscale など)、
  LAN の IP、または `127.0.0.1`
- 空きメモリ 4GB 程度。初回起動はソースからのビルドになります
  (速いマシンで数分、非力なマシンで最大 40 分程度)

## クイックスタート

```bash
git clone https://github.com/hideki5123/frappe-helpdesk-poc.git
cd frappe-helpdesk-poc
BIND_IP=192.168.1.20 HD_HOST=192.168.1.20 ./setup.sh   # 公開したいIPとブラウザで使うホスト名
docker compose up -d
docker compose logs -f frappe    # 初回ビルドの完了を待つ
```

`http://<HD_HOST>:8082/helpdesk` を開き、`Administrator` と `.env` の
`ADMIN_PASSWORD` でログインします。Frappe デスク(管理バックエンド)は `/app`。

補足: [Tailscale](https://tailscale.com/) が稼働している環境で変数を省略すると、
`setup.sh` が `BIND_IP` に Tailscale の IPv4、`HD_HOST` に MagicDNS 名を
自動設定します。単なる自動検出で、スタック自体は Tailscale に依存しません。

## 設定

`setup.sh` が `.env` を生成します(コミットされません)。

| 変数 | 既定値 | 用途 |
|---|---|---|
| `BIND_IP` | Tailscale があればその IPv4、なければ入力 | UI を公開する**唯一の**インターフェース |
| `HD_PORT` | `8082` | Web UI のホスト側ポート |
| `SITE_NAME` | `HD_HOST` | Frappe のサイト名。**初回起動時のみ**使用 |
| `MARIADB_ROOT_PASSWORD` | ランダム | 初回起動時のみ有効(DB volume に保持される) |
| `ADMIN_PASSWORD` | ランダム | `Administrator` アカウントのパスワード |

## 運用コマンド

```bash
docker compose logs -f frappe    # bench start のログ
docker compose down              # 停止(ベンチ・DB は volume に残る)
docker compose down -v           # 完全リセット — 次回起動は再ビルドになる
```

## 注意・制限

- これは upstream 自身の docker/ クイックスタートと同じ**開発ベンチ方式**
  (`bench start` の werkzeug 開発サーバー)です。1 人での評価には十分ですが
  本番デプロイではありません。本番は
  [`frappe_docker`](https://github.com/frappe/frappe_docker) を使ってください
- リアルタイム更新(socketio)はブラウザが直接 `:9000` に接続します。UI は
  出るのに画面が自動更新されない場合は、デバイスから `:9000` に到達できるか
  確認してください
- メール送信は無効化してあります(`mute_emails 1`)

## ライセンス

[AGPL-3.0](LICENSE) — `docker-compose.yml` と `init.sh` は AGPL-3.0 の
[frappe/helpdesk](https://github.com/frappe/helpdesk) docker セットアップの
派生物です。
