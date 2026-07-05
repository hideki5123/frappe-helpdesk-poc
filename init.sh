#!/bin/bash
# Adapted from the official frappe/helpdesk docker/init.sh (AGPL-3.0):
#   - site name and passwords come from the environment
#   - "bench already exists" is decided first, so a persisted bench volume
#     boots straight into `bench start` instead of rebuilding
#   - developer_mode / server_script_enabled are not set (not needed for
#     an evaluation instance)
set -e

SITE_NAME="${SITE_NAME:-helpdesk.localhost}"

if [ -d "/home/frappe/frappe-bench/apps/frappe" ]; then
    echo "Bench already exists, starting"
    cd /home/frappe/frappe-bench
    exec bench start
fi

echo "Creating new bench (first boot — this takes a while)…"
cd /home/frappe
bench init --skip-redis-config-generation frappe-bench --version version-15
cd frappe-bench

# Point the bench at the sibling containers
bench set-mariadb-host mariadb
bench set-redis-cache-host redis://redis:6379
bench set-redis-queue-host redis://redis:6379
bench set-redis-socketio-host redis://redis:6379

# redis runs in its own container and the file watcher is not needed
sed -i '/redis/d' ./Procfile
sed -i '/watch/d' ./Procfile

bench get-app telephony
bench get-app helpdesk --branch main

bench new-site "$SITE_NAME" \
    --force \
    --mariadb-root-password "$MARIADB_ROOT_PASSWORD" \
    --admin-password "$ADMIN_PASSWORD" \
    --no-mariadb-socket

bench --site "$SITE_NAME" install-app telephony
bench --site "$SITE_NAME" install-app helpdesk
bench --site "$SITE_NAME" set-config mute_emails 1
bench --site "$SITE_NAME" clear-cache
# Writes default_site + serve_default_site into common_site_config.json,
# so the site is served regardless of the Host header the browser sends.
bench use "$SITE_NAME"

exec bench start
