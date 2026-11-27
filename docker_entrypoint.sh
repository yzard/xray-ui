#!/bin/sh

BACKUP_DIR="/root/backup_binary"
BINARY_DIR="${XUI_BIN_FOLDER:-/root/bin}"

set -o errexit
set -o nounset

# Create initial caddy configuration
mkdir -p /etc/caddy "${BINARY_DIR}" "${XUI_DB_FOLDER:-/etc/x-ui}"

if [ ! -f /etc/caddy/Caddyfile ]; then
    cp -r /root/caddy/* /etc/caddy/
fi

# Seed xray core / geo data into the (volume-backed) bin folder without
# overwriting files that were updated from the panel.
for file in $(ls "${BACKUP_DIR}"); do
    if [ ! -f "${BINARY_DIR}/${file}" ]; then
        cp "${BACKUP_DIR}/${file}" "${BINARY_DIR}/${file}"
    fi
done

# Execute passed command
exec "$@"
