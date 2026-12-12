# =========================================
# 1Panel Dockerfile (multi-stage, optimized)
# Optimized for: fast build (~10min), cross-platform ARM64
# Based on: my-1dpanel optimizations (single build stage, bookworm base, default GOPROXY)
# Architecture: dual containers (core + agent), CMD-based startup
# Usage: docker build -f dockerfile/Dockerfile -t 1panel:local .
# =========================================

# ---------- Stage 1: Build Frontend ----------
FROM node:22-bookworm-slim AS web

WORKDIR /src
COPY frontend/package.json frontend/package-lock.json ./frontend/
RUN cd frontend && npm ci --ignore-scripts --no-audit --no-fund
COPY frontend/ ./frontend/
# vite outDir is ../core/cmd/server/web (relative to /src/frontend)
RUN cd frontend && npm run build:pro

# ---------- Stage 2: Build Core & Agent (combined) ----------
FROM golang:1.27.3-bookworm AS build

ARG TARGETOS
ARG TARGETARCH
# Default GOPROXY (proxy.golang.org) - fast on overseas GitHub Actions runners
# Override locally: --build-arg GOPROXY=https://mirrors.aliyun.com/goproxy/,direct
ARG GOPROXY
ENV GOPROXY=${GOPROXY}
ENV GOTOOLCHAIN=local

WORKDIR /src

# Download go modules for both core and agent
COPY core/go.mod core/go.sum ./core/
COPY agent/go.mod agent/go.sum ./agent/
RUN cd core && go mod download && cd ../agent && go mod download

# Copy source code
COPY core ./core
COPY agent ./agent
# Frontend assets from web stage
COPY --from=web /src/core/cmd/server/web/assets ./core/cmd/server/web/assets
COPY --from=web /src/core/cmd/server/web/index.html ./core/cmd/server/web/index.html

# Download KVM helper binaries
# Normalize CRLF so prepare.sh works on Windows checkouts
RUN sed -i 's/\r$//' agent/utils/vm/helper/prepare.sh \
    && bash agent/utils/vm/helper/prepare.sh

# Build core and agent (combined build stage = better cache reuse)
RUN cd core && CGO_ENABLED=0 GOOS=${TARGETOS} GOARCH=${TARGETARCH} \
    go build -trimpath -ldflags '-s -w' -o /out/1panel-core ./cmd/server
RUN cd agent && CGO_ENABLED=0 GOOS=${TARGETOS} GOARCH=${TARGETARCH} \
    go build -trimpath -ldflags '-s -w' -o /out/1panel-agent ./cmd/server

# ---------- Stage 3: Final Image ----------
FROM golang:1.27.3-bookworm AS final

# Install Docker CLI + Compose plugin (required by agent)
ARG TARGETARCH
ARG DOCKER_CLI_VERSION=27.5.1
ARG DOCKER_COMPOSE_VERSION=v2.36.1

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl util-linux \
    && rm -rf /var/lib/apt/lists/*

RUN set -eux; \
    case "${TARGETARCH}" in \
        amd64) cli_arch=x86_64 ;; \
        arm64) cli_arch=aarch64 ;; \
        *) echo "unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    curl -fsSL -o /tmp/docker.tgz \
        "https://download.docker.com/linux/static/stable/${cli_arch}/docker-${DOCKER_CLI_VERSION}.tgz"; \
    tar -xzf /tmp/docker.tgz -C /tmp; \
    install -m 0755 /tmp/docker/docker /usr/local/bin/docker; \
    rm -rf /tmp/docker /tmp/docker.tgz; \
    mkdir -p /usr/local/lib/docker/cli-plugins; \
    curl -fsSL -o /usr/local/lib/docker/cli-plugins/docker-compose \
        "https://github.com/docker/compose/releases/download/${DOCKER_COMPOSE_VERSION}/docker-compose-linux-${cli_arch}"; \
    chmod 0755 /usr/local/lib/docker/cli-plugins/docker-compose; \
    docker --version; \
    docker compose version

# Copy binaries
COPY --from=build /out/1panel-core /usr/local/bin/
COPY --from=build /out/1panel-agent /usr/local/bin/

# Set up directories
WORKDIR /opt
RUN mkdir -p /opt/1panel/conf /opt/1panel/db /opt/1panel/log /opt/1panel/tmp \
    /opt/1panel/apps /opt/1panel/resource /opt/1panel/runtime \
    /opt/1panel/firewall /opt/1panel/docker/compose /opt/1panel/mcp \
    /etc/1panel /hostfs /usr/local/share/1panel

# Config template for dev mode
COPY --from=build /src/core/cmd/server/conf/app.yaml /usr/local/share/1panel/app.yaml
RUN cp /usr/local/share/1panel/app.yaml /opt/1panel/conf/app.yaml

EXPOSE 9999 8080 443

# Dual-container architecture: core and agent run as separate containers
# CMD is overridden in docker-compose.yml for each service
CMD ["1panel-core", "cmd"]
