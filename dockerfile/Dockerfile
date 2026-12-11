# =========================================
# 1Panel Dockerfile (multi-stage)
# 用法: docker build -f dockerfile/Dockerfile -t 1panel:local .
# =========================================

# ---------- Stage 1: Build Frontend ----------
FROM node:22-alpine AS frontend-builder
WORKDIR /app
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci --ignore-scripts
COPY frontend/ ./
RUN npm run build:pro

# ---------- Stage 2: Build Core (Go) ----------
FROM golang:1.24-alpine AS core-builder
WORKDIR /app
# 拷贝前端构建产物到 core 嵌入目录（前端 outDir = ../core/cmd/server/web）
COPY --from=frontend-builder /app/../core/cmd/server/web/ ./web/
COPY core/go.mod core/go.sum ./
RUN go mod download
COPY core/ ./
RUN CGO_ENABLED=0 GOOS=linux GOARCH=${TARGETARCH:-amd64} \
    go build -trimpath -ldflags "-s -w" -o /bin/1panel-core ./cmd/server/main.go

# ---------- Stage 3: Build Agent (Go) ----------
FROM golang:1.24-alpine AS agent-builder
WORKDIR /app
COPY agent/go.mod agent/go.sum ./
RUN go mod download
COPY agent/ ./
RUN CGO_ENABLED=0 GOOS=linux GOARCH=${TARGETARCH:-amd64} \
    go build -trimpath -ldflags "-s -w" -o /bin/1panel-agent ./cmd/server/main.go

# ---------- Stage 4: Final Image ----------
FROM alpine:3.21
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