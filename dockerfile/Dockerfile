# =========================================
# 1Panel Dockerfile (multi-stage)
# 用法: docker build -f dockerfile/Dockerfile -t 1panel:local .
# =========================================

# ---------- Stage 1: Build Frontend ----------
FROM node:22-alpine AS frontend-builder
WORKDIR /src/frontend
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci --ignore-scripts --registry=https://registry.npmmirror.com
COPY frontend/ ./
RUN npm run build:pro

# ---------- Stage 2: Build Core (Go) ----------
FROM golang:1.24-alpine AS core-builder
ENV GOTOOLCHAIN=local
ENV GOPROXY=https://goproxy.cn,direct
WORKDIR /src/core
# Go 模块依赖
COPY core/go.mod core/go.sum ./
RUN go mod download
# Go 源码
COPY core/ ./
# 前端构建产物放到 cmd/server/web/（web.go embed 需要）
COPY --from=frontend-builder /src/core/cmd/server/web/ ./cmd/server/web/
RUN CGO_ENABLED=0 GOOS=linux GOARCH=${TARGETARCH:-amd64} \
    go build -trimpath -ldflags "-s -w" -o /bin/1panel-core ./cmd/server/main.go

# ---------- Stage 3: Build Agent (Go) ----------
FROM golang:1.24-alpine AS agent-builder
RUN apk add --no-cache curl
ENV GOTOOLCHAIN=local
ENV GOPROXY=https://goproxy.cn,direct
WORKDIR /src/agent
COPY agent/go.mod agent/go.sum ./
RUN go mod download
COPY agent/ ./
# KVM helper binaries are gitignored; download them before build, then compile
RUN mkdir -p utils/vm/helper/bin && \
    { curl -fsSL --retry 3 --retry-delay 5 --connect-timeout 10 --max-time 120 \
        "https://resource.fit2cloud.com/1panel/resource/kvm/1panel-kvm-amd64" \
        -o utils/vm/helper/bin/1panel-kvm-amd64 && echo "downloaded from fit2cloud" || \
      curl -fsSL --retry 3 --retry-delay 5 --connect-timeout 10 --max-time 120 \
        "https://github.com/fanling1970/my-1dpanel/releases/download/latest/1panel-kvm-amd64" \
        -o utils/vm/helper/bin/1panel-kvm-amd64; } && \
    { curl -fsSL --retry 3 --retry-delay 5 --connect-timeout 10 --max-time 120 \
        "https://resource.fit2cloud.com/1panel/resource/kvm/1panel-kvm-arm64" \
        -o utils/vm/helper/bin/1panel-kvm-arm64 && echo "downloaded from fit2cloud" || \
      curl -fsSL --retry 3 --retry-delay 5 --connect-timeout 10 --max-time 120 \
        "https://github.com/fanling1970/my-1dpanel/releases/download/latest/1panel-kvm-arm64" \
        -o utils/vm/helper/bin/1panel-kvm-arm64; } && \
    chmod +x utils/vm/helper/bin/* && \
    echo "=== KVM helpers downloaded ===" && \
    ls -la utils/vm/helper/bin/ && \
    CGO_ENABLED=0 GOOS=linux GOARCH=${TARGETARCH:-amd64} \
    go build -trimpath -ldflags "-s -w" -o /bin/1panel-agent ./cmd/server/main.go

# ---------- Stage 4: Final Image ----------
FROM alpine:3.22
LABEL maintainer="1Panel"

RUN apk add --no-cache tzdata curl ca-certificates \
    && cp /usr/share/zoneinfo/Asia/Shanghai /etc/localtime \
    && echo "Asia/Shanghai" > /etc/timezone

# 复制二进制
COPY --from=core-builder  /bin/1panel-core  /usr/local/bin/
COPY --from=agent-builder /bin/1panel-agent /usr/local/bin/

# 默认配置目录
ENV INSTALL_DIR=/opt
ENV BASE_DIR=${INSTALL_DIR}
WORKDIR ${INSTALL_DIR}

EXPOSE 9999 8080 443

# 启动 core（默认）
CMD ["1panel-core", "cmd"]