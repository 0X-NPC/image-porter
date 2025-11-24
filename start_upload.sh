#!/bin/bash
set -e

# --- 默认配置 ---
DEFAULT_DIR="image_caches"
# 默认Nexus地址 (宿主机IP)
DEFAULT_NEXUS="127.0.0.1:8083"
DEFAULT_USER=""
DEFAULT_PASS=""

ARG_DIR="$DEFAULT_DIR"
ARG_NEXUS="$DEFAULT_NEXUS"
ARG_USER="$DEFAULT_USER"
ARG_PASS="$DEFAULT_PASS"

# --- 参数解析 ---
while [ $# -gt 0 ]; do
  case "$1" in
    --dir*|--input*)
      if [[ "$1" == *=* ]]; then ARG_DIR="${1#*=}"; else ARG_DIR="$2"; shift; fi
      ;;
    --nexus*|--target*)
      if [[ "$1" == *=* ]]; then ARG_NEXUS="${1#*=}"; else ARG_NEXUS="$2"; shift; fi
      ;;
    --user*)
      if [[ "$1" == *=* ]]; then ARG_USER="${1#*=}"; else ARG_USER="$2"; shift; fi
      ;;
    --pass*)
      if [[ "$1" == *=* ]]; then ARG_PASS="${1#*=}"; else ARG_PASS="$2"; shift; fi
      ;;
    --help)
      echo "用法: $0 [选项]"
      echo "  --dir     本地镜像目录 (默认: $DEFAULT_DIR)"
      echo "  --nexus   目标Nexus地址 (默认: $DEFAULT_NEXUS)"
      echo "  --user    Nexus用户名"
      echo "  --pass    Nexus密码"
      exit 0
      ;;
    *)
      echo "⚠️  未知参数: $1"
      exit 1
      ;;
  esac
  shift
done

echo "=========================================="
echo " 🚀 启动 Skopeo 上传容器"
echo "------------------------------------------"
echo " 📂 目录 : $ARG_DIR"
echo " 🎯 目标 : $ARG_NEXUS"
echo " 👤 用户 : $ARG_USER"
echo "=========================================="

if [ ! -d "$ARG_DIR" ]; then
    echo "❌ 错误: 找不到目录 $ARG_DIR"
    exit 1
fi

# 运行容器
docker run --rm \
  --network host \
  -v "$(pwd):/workspace" \
  -w /workspace \
  --entrypoint /bin/sh \
  rancher/mirrored-skopeo-skopeo:v1.13.2 \
  ./scripts/push.sh \
  --dir "$ARG_DIR" \
  --nexus "$ARG_NEXUS" \
  --user "$ARG_USER" \
  --pass "$ARG_PASS"

echo "✅ 脚本运行结束。"