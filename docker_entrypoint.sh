#!/bin/sh
# Seeds the single data volume (/data/xray) on first run, then execs the CMD.

set -o errexit
set -o nounset

DATA_DIR="${DATA_DIR:-/data/xray}"
BACKUP_DIR="/root/backup_binary"
BINARY_DIR="${XUI_BIN_FOLDER:-${DATA_DIR}/bin}"

mkdir -p "${DATA_DIR}/caddy" "${DATA_DIR}/caddy-state" "${DATA_DIR}/cert" \
         "${DATA_DIR}/x-ui" "${BINARY_DIR}"

# Default Caddyfile
if [ ! -f "${DATA_DIR}/caddy/Caddyfile" ]; then
    cp -r /root/caddy/* "${DATA_DIR}/caddy/"
fi

# Seed xray core / geo data without overwriting files updated from the panel.
for file in $(ls "${BACKUP_DIR}"); do
    if [ ! -f "${BINARY_DIR}/${file}" ]; then
        cp "${BACKUP_DIR}/${file}" "${BINARY_DIR}/${file}"
    fi
done

exec "$@"
