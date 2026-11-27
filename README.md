# xray-ui

Docker image bundling **[3x-ui](https://github.com/MHSanaei/3x-ui)** (Xray panel) behind **Caddy** (built with the brotli encoder), supervised by **forego**.

Image: `ghcr.io/yzard/xray-ui` (built by GitHub Actions for `linux/amd64` and `linux/arm64`).

## Versions

All pinned as build args in `Dockerfile`:

| Component | Version |
|-----------|---------|
| 3x-ui     | v3.11.0 |
| Xray-core | v26.11.9 |
| Go        | 1.27.4 |
| Caddy     | 2.11.9 (+ `github.com/ueffel/caddy-brotli`) |
| forego    | v0.18.9 |
| Alpine    | 3.24 |

## Files

- `Dockerfile` – multi-stage build: clones 3x-ui at `XUI_VERSION`, builds frontend + backend, fetches Xray/geo data, builds forego & caddy.
- `Procfile` – processes started by forego (`caddy`, `x-ui`).
- `docker_entrypoint.sh` – seeds `/etc/caddy` and the xray bin folder on first start.
- `caddy/Caddyfile` – default Caddy config (reverse proxy `:80` -> panel on `54321`).
- `build.sh` – optional manual local build.

## Run

Only one volume is needed: everything persistent lives under `/data/xray`.

```sh
docker run -d --name xray-ui --restart unless-stopped \
  -v ./data/xray:/data/xray \
  ghcr.io/yzard/xray-ui:latest
```

| Path in `/data/xray` | Content | Wired via |
|---|---|---|
| `bin/` | xray core, geo files, generated `config.json` | `XUI_BIN_FOLDER` |
| `x-ui/` | 3x-ui database `x-ui.db` | `XUI_DB_FOLDER` (`/etc/x-ui` symlink) |
| `caddy/` | `Caddyfile` | `caddy run --config` (`/etc/caddy` symlink) |
| `caddy-state/` | Caddy certificates / state | `$XDG_DATA_HOME/caddy` symlink |
| `cert/` | your own certificates | `/root/cert` symlink |

Missing sub-directories, the default Caddyfile and the xray/geo files are seeded on first start (existing files are never overwritten).
Panel listens on `54321` (`XUI_PORT`). On a fresh database 3x-ui creates random login credentials and prints them in the container log.

> Migrating from the old x-ui image: the old DB lived in `/etc/xray-ui/xray-ui.db`; copy it to `x-ui/x-ui.db` and 3x-ui migrates it on first start. Clients without an `email` are dropped by 3x-ui's migration, so give every client an email first, e.g. `update inbounds set settings=json_set(settings,'$.clients[0].email',remark);`.
