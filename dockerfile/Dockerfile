# =========================================
# 1Panel Dockerfile (multi-stage)
# 用法: docker build -f dockerfile/Dockerfile -t 1panel:local .
# =========================================

# ---------- Stage 1: Build Frontend ----------
FROM node:22-alpine AS frontend-builder
WORKDIR /src/frontend
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci --ignore-scripts
COPY frontend/ ./
RUN npm run build:pro
# 产物输出到 /src/core/cmd/server/web/（vite outDir = ../core/cmd/server/web）

# ---------- Stage 2: Build Core (Go) ----------
FROM golang:1.24-alpine AS core-builder
ENV GOTOOLCHAIN=auto
ENV GOPROXY=https://goproxy.cn,direct
WORKDIR /src/core
# 先把前端构建产物放到 core/cmd/server/web/（web.go embed 需要这些文件）
COPY --from=frontend-builder /src/core/cmd/server/web/ ./cmd/server/web/
# Go 模块依赖（go.mod / go.sum 在 core/ 子目录下）
COPY core/go.mod core/go.sum ./
RUN go mod download
# Go 源码
COPY core/ ./
RUN CGO_ENABLED=0 GOOS=linux GOARCH=${TARGETARCH:-amd64} \
    go build -trimpath -ldflags "-s -w" -o /bin/1panel-core ./cmd/server/main.go

# ---------- Stage 3: Build Agent (Go) ----------
FROM golang:1.24-alpine AS agent-builder
ENV GOTOOLCHAIN=auto
ENV GOPROXY=https://goproxy.cn,direct
WORKDIR /src/agent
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