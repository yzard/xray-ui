#!/bin/sh
# Local manual build (CI does this automatically, see .github/workflows/docker.yml).
set -eux

IMAGE="${IMAGE:-ghcr.io/yzard/xray-ui}"
version=$(date +%Y%m%d)

docker buildx build \
    --platform "${PLATFORMS:-linux/amd64,linux/arm64}" \
    -f Dockerfile \
    -t "${IMAGE}:${version}" \
    -t "${IMAGE}:latest" \
    ${PUSH:+--push} \
    .
