# frappe-helpdesk-poc

[![validate](https://github.com/hideki5123/frappe-helpdesk-poc/actions/workflows/validate.yml/badge.svg)](https://github.com/hideki5123/frappe-helpdesk-poc/actions/workflows/validate.yml)
[![License: AGPL-3.0](https://img.shields.io/badge/License-AGPL--3.0-blue.svg)](LICENSE)

Spin up [Frappe Helpdesk](https://github.com/frappe/helpdesk) locally with
Docker Compose for evaluation, published on **a single network interface of
your choice** — a VPN address, a LAN address, or localhost — instead of
`0.0.0.0`. No public exposure, no TLS. Meant for trying Frappe Helpdesk
(tickets, SLA, knowledge base with a Tiptap-based editor) before committing
to a production rollout.

日本語版は [README.ja.md](README.ja.md) をどうぞ。

## How it works

`docker-compose.yml` and `init.sh` are adapted from the official
[`frappe/helpdesk` docker setup](https://github.com/frappe/helpdesk/tree/main/docker)
(the dev-bench approach: a `frappe/bench` container builds the bench and
serves it), hardened for evaluation use:

- **Single-interface publish** — the UI (`:8000`) and socketio (`:9000`) are
  bound to `${BIND_IP}` only. Whoever can route to that IP (VPN peers, LAN
  hosts, or only you for `127.0.0.1`) can reach it; nobody else can.
- **Persistent bench** — upstream's compose rebuilds the bench from source
  and re-creates the site (overwriting the DB) every time the container is
  recreated; here the bench lives in a named volume and reboots in seconds.
- **No hardcoded secrets** — DB root and admin passwords are generated into
  `.env` by `setup.sh`.
- **Working MariaDB healthcheck** — `mariadb:10.8` ships `healthcheck.sh`
  but not the passwordless healthcheck user it needs, so the stack gates on
  `mariadb-admin ping` instead.
- **Host-independent site resolution** — `bench use` sets
  `serve_default_site`, so the site answers under any hostname you point at
  the bind address.

## Requirements

- Docker with Compose v2
- An IP address to bind to: a VPN interface (WireGuard, Tailscale, …), a LAN
  address, or `127.0.0.1`
- ~4 GB free RAM; first boot builds the bench from source (a few minutes on
  fast hardware, up to ~40 min on small machines)

## Quick start

```bash
git clone https://github.com/hideki5123/frappe-helpdesk-poc.git
cd frappe-helpdesk-poc
BIND_IP=192.168.1.20 HD_HOST=192.168.1.20 ./setup.sh   # your interface IP + browser hostname
docker compose up -d
docker compose logs -f frappe    # wait for the first-boot build to finish
```

Then open `http://<HD_HOST>:8082/helpdesk` and log in as `Administrator`
with the `ADMIN_PASSWORD` from `.env`. The Frappe desk (admin backend) is at
`/app`.

Convenience: if [Tailscale](https://tailscale.com/) is running and you omit
the variables, `setup.sh` defaults `BIND_IP` to your Tailscale IPv4 and
`HD_HOST` to your MagicDNS name. That's just autodetection — nothing in the
stack depends on Tailscale.

## Configuration

`setup.sh` writes a `.env` (never committed).

| Variable | Default | Purpose |
|---|---|---|
| `BIND_IP` | Tailscale IPv4 if present, else prompted | The **only** interface the UI is published on |
| `HD_PORT` | `8082` | Host port for the web UI |
| `SITE_NAME` | `HD_HOST` | Frappe site name, created on **first boot only** |
| `MARIADB_ROOT_PASSWORD` | random | Effective on first boot only (stored in the DB volume) |
| `ADMIN_PASSWORD` | random | Password for the `Administrator` account |

## Day-2 operations

```bash
docker compose logs -f frappe    # bench start logs
docker compose down              # stop (bench + DB survive in named volumes)
docker compose down -v           # full reset — next boot rebuilds from source
```

## Notes and limitations

- This is the **dev-bench flavor** of Frappe (werkzeug dev server via
  `bench start`), matching upstream's own docker/ quickstart. It is fine for
  a single-user evaluation; it is not a production deployment. For
  production use [`frappe_docker`](https://github.com/frappe/frappe_docker).
- Realtime updates (socketio) connect to port `9000` directly in this
  setup — if the UI loads but nothing updates live, check that `:9000` is
  reachable from your device.
- Outgoing email is muted (`mute_emails 1`).

## License

[AGPL-3.0](LICENSE) — `docker-compose.yml` and `init.sh` are derived from
the [frappe/helpdesk](https://github.com/frappe/helpdesk) docker setup,
which is AGPL-3.0 licensed. Frappe, Frappe Helpdesk and their logos belong
to their respective owners.
