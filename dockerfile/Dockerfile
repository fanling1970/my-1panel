# =========================================
# 1Panel Dockerfile (multi-stage)
# 鐢ㄦ硶: docker build -f dockerfile/Dockerfile -t 1panel:local .
# =========================================

# ---------- Stage 1: Build Frontend ----------
FROM node:22-alpine AS frontend-builder
WORKDIR /src/frontend
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci --ignore-scripts
COPY frontend/ ./
RUN npm run build:pro
# 浜х墿杈撳嚭鍒?/src/core/cmd/server/web/锛坴ite outDir = ../core/cmd/server/web锛?
# ---------- Stage 2: Build Core (Go) ----------
FROM golang:1.27-alpine AS core-builder
ENV GOTOOLCHAIN=local
ENV GOPROXY=https://goproxy.cn,direct
WORKDIR /src/core
# 鍏堟妸鍓嶇鏋勫缓浜х墿鏀惧埌 core/cmd/server/web/锛坵eb.go embed 闇€瑕佽繖浜涙枃浠讹級
COPY --from=frontend-builder /src/core/cmd/server/web/ ./cmd/server/web/
# Go 妯″潡渚濊禆锛坓o.mod / go.sum 鍦?core/ 瀛愮洰褰曚笅锛?COPY core/go.mod core/go.sum ./
RUN go mod download
# Go 婧愮爜
COPY core/ ./
RUN CGO_ENABLED=0 GOOS=linux GOARCH=${TARGETARCH:-amd64} \
    go build -trimpath -ldflags "-s -w" -o /bin/1panel-core ./cmd/server/main.go

# ---------- Stage 3: Build Agent (Go) ----------
FROM golang:1.27-alpine AS agent-builder
ENV GOTOOLCHAIN=local
ENV GOPROXY=https://goproxy.cn,direct
WORKDIR /src/agent
COPY agent/go.mod agent/go.sum ./
RUN go mod download
COPY agent/ ./
RUN CGO_ENABLED=0 GOOS=linux GOARCH=${TARGETARCH:-amd64} \
    go build -trimpath -ldflags "-s -w" -o /bin/1panel-agent ./cmd/server/main.go

# ---------- Stage 4: Final Image ----------
FROM alpine:3.22
LABEL maintainer="1Panel"

RUN apk add --no-cache tzdata curl ca-certificates \
    && cp /usr/share/zoneinfo/Asia/Shanghai /etc/localtime \
    && echo "Asia/Shanghai" > /etc/timezone

# 澶嶅埗浜岃繘鍒?COPY --from=core-builder  /bin/1panel-core  /usr/local/bin/
COPY --from=agent-builder /bin/1panel-agent /usr/local/bin/

# 榛樿閰嶇疆鐩綍
ENV INSTALL_DIR=/opt
ENV BASE_DIR=${INSTALL_DIR}
WORKDIR ${INSTALL_DIR}

EXPOSE 9999 8080 443

# 鍚姩 core锛堥粯璁わ級
CMD ["1panel-core", "cmd"]
