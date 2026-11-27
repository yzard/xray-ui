# syntax=docker/dockerfile:1
# Caddy (with brotli) + 3x-ui panel, supervised by forego.
ARG XUI_VERSION="v3.11.0"
ARG XRAY_VERSION="v26.11.9"
ARG FOREGO_VERSION="v0.18.9"
ARG GO_VERSION="1.27.4"
ARG CADDY_VERSION="2.11.9"
ARG NODE_VERSION="26"
ARG ALPINE_VERSION="3.24"

# ---------- fetch 3x-ui source at a pinned release ----------
FROM --platform=$BUILDPLATFORM alpine:${ALPINE_VERSION} AS xui-src
ARG XUI_VERSION
RUN apk add --no-cache git \
 && git clone --depth 1 --branch ${XUI_VERSION} https://github.com/MHSanaei/3x-ui.git /src

# ---------- build 3x-ui frontend (arch independent) ----------
FROM --platform=$BUILDPLATFORM node:${NODE_VERSION}-alpine AS xui-frontend
COPY --from=xui-src /src /src
WORKDIR /src/frontend
RUN npm ci && npm run build

# ---------- build 3x-ui backend (CGO / sqlite) + fetch xray & geo data ----------
FROM golang:${GO_VERSION}-alpine${ALPINE_VERSION} AS xui
ARG TARGETARCH
ARG TARGETVARIANT
ARG XRAY_VERSION
RUN apk add --no-cache build-base curl unzip
WORKDIR /app
COPY --from=xui-src /src ./
COPY --from=xui-frontend /src/internal/web/dist ./internal/web/dist
ENV CGO_ENABLED=1 CGO_CFLAGS="-D_LARGEFILE64_SOURCE"
RUN go build -trimpath -ldflags "-w -s" -o build/x-ui main.go \
 && go clean -cache
# Reuse upstream's DockerInit.sh (xray core, mtg, geo files) but pin our Xray version.
RUN sed -i -E "s#releases/download/v[0-9.]+/Xray-#releases/download/${XRAY_VERSION}/Xray-#" DockerInit.sh \
 && grep -q "download/${XRAY_VERSION}/Xray-" DockerInit.sh \
 && sh ./DockerInit.sh "$TARGETARCH" "$TARGETVARIANT"

# ---------- build forego (pure Go, cross-compiled) ----------
FROM --platform=$BUILDPLATFORM golang:${GO_VERSION}-alpine${ALPINE_VERSION} AS forego
ARG FOREGO_VERSION
ARG TARGETOS
ARG TARGETARCH
RUN apk add --no-cache git \
 && git clone --depth 1 --branch ${FOREGO_VERSION} https://github.com/nginx-proxy/forego.git /src
WORKDIR /src
RUN CGO_ENABLED=0 GOOS=${TARGETOS} GOARCH=${TARGETARCH} go build -trimpath -ldflags "-w -s" -o /out/forego .

# ---------- build caddy with brotli (pure Go, cross-compiled) ----------
FROM --platform=$BUILDPLATFORM caddy:${CADDY_VERSION}-builder-alpine AS caddy
ARG CADDY_VERSION
ARG TARGETOS
ARG TARGETARCH
RUN GOOS=${TARGETOS} GOARCH=${TARGETARCH} xcaddy build "v${CADDY_VERSION#v}" \
      --with github.com/ueffel/caddy-brotli \
      --output /out/caddy

# ---------- final image ----------
FROM alpine:${ALPINE_VERSION} AS main
RUN apk add --no-cache bash ca-certificates tzdata curl openssl

COPY --from=caddy  /out/caddy        /usr/bin/caddy
COPY --from=forego /out/forego       /usr/local/bin/forego
COPY --from=xui    /app/build/x-ui   /usr/local/bin/x-ui
COPY --from=xui    /app/build/bin/   /root/backup_binary/

# Everything persistent lives under ONE volume: /data/xray
#   bin/          xray core + geo data   (XUI_BIN_FOLDER)
#   x-ui/         3x-ui database         (XUI_DB_FOLDER)
#   caddy/        Caddyfile              (caddy --config)
#   caddy-state/  caddy certs/state      (via $XDG_DATA_HOME/caddy symlink)
#   cert/         user certificates      (/root/cert symlink)
ENV DATA_DIR="/data/xray" \
    XDG_DATA_HOME="/var/lib/xray-ui" \
    XUI_IN_DOCKER="true" \
    XUI_BIN_FOLDER="/data/xray/bin" \
    XUI_DB_FOLDER="/data/xray/x-ui" \
    XUI_PORT="54321" \
    XUI_ENABLE_FAIL2BAN="false"

# Fixed legacy paths point into the volume.
RUN mkdir -p /var/lib/xray-ui \
 && ln -s /data/xray/caddy-state /var/lib/xray-ui/caddy \
 && ln -s /data/xray/caddy /etc/caddy \
 && ln -s /data/xray/x-ui /etc/x-ui \
 && ln -s /data/xray/cert /root/cert

COPY ./caddy/ /root/caddy/
COPY ./Procfile ./docker_entrypoint.sh /root/
WORKDIR /root

EXPOSE 80 443 2015 54321
VOLUME [ "/data/xray" ]

ENTRYPOINT ["sh", "/root/docker_entrypoint.sh"]
CMD ["/usr/local/bin/forego", "start", "-f", "Procfile", "-r"]
