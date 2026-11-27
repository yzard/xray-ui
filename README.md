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

```sh
docker run -d --name xray-ui --restart unless-stopped --network host \
  -v xui-bin:/root/bin -v xui-db:/etc/x-ui \
  -v caddy-conf:/etc/caddy -v caddy-data:/data/caddy \
  ghcr.io/yzard/xray-ui:latest
```

Panel listens on `54321` (`XUI_PORT`), DB in `/etc/x-ui`, Xray binaries/geo files in `/root/bin`.
Default login is `admin` / `admin` – change it immediately.

> Migrating from the old x-ui image: the old DB lived in `/etc/xray-ui` and is **not** compatible with 3x-ui; inbounds must be re-created (or migrated manually).
