#!/bin/bash
set -e

# --- 默认配置 ---
DEFAULT_LIST="image-list.txt"
DEFAULT_DIR="image_caches"
DEFAULT_ARCH="amd64"
DEFAULT_MIRROR="registry-1.docker.io"

# 初始化变量
ARG_LIST="$DEFAULT_LIST"
ARG_DIR="$DEFAULT_DIR"
ARG_ARCH="$DEFAULT_ARCH"
ARG_MIRROR="$DEFAULT_MIRROR"
ARG_USER=""
ARG_PASS=""

# --- 参数解析函数 ---
while [ $# -gt 0 ]; do
  case "$1" in
    --list*|--file*)
      if [[ "$1" == *=* ]]; then ARG_LIST="${1#*=}"; else ARG_LIST="$2"; shift; fi
      ;;
    --dir*|--output*)
      if [[ "$1" == *=* ]]; then ARG_DIR="${1#*=}"; else ARG_DIR="$2"; shift; fi
      ;;
    --arch*)
      if [[ "$1" == *=* ]]; then ARG_ARCH="${1#*=}"; else ARG_ARCH="$2"; shift; fi
      ;;
    --mirror*)
      if [[ "$1" == *=* ]]; then ARG_MIRROR="${1#*=}"; else ARG_MIRROR="$2"; shift; fi
      ;;
    --user*|--username*)
      if [[ "$1" == *=* ]]; then ARG_USER="${1#*=}"; else ARG_USER="$2"; shift; fi
      ;;
    --pass*|--password*)
      if [[ "$1" == *=* ]]; then ARG_PASS="${1#*=}"; else ARG_PASS="$2"; shift; fi
      ;;
    --help)
      echo "用法: $0 [选项]"
      echo "  --list, --file    镜像列表文件 (默认: $DEFAULT_LIST)"
      echo "  --dir,  --output  保存目录 (默认: $DEFAULT_DIR)"
      echo "  --arch            架构 [amd64/arm64] (默认: $DEFAULT_ARCH)"
      echo "  --mirror          Nexus镜像地址 (默认: $DEFAULT_MIRROR)"
      echo "  --user            认证用户名"
      echo "  --pass            认证密码"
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
echo " 🚀 启动 Skopeo 下载容器"
echo "------------------------------------------"
echo " 📄 列表 : $ARG_LIST"
echo " 📂 目录 : $ARG_DIR"
echo " 🏗️  架构 : $ARG_ARCH"
echo " 🔗 代理 : ${ARG_MIRROR:-'(直连)'}"
if [ -n "$ARG_USER" ]; then
    echo " 🔐 认证 : $ARG_USER / ******"
else
    echo " 🔓 认证 : 匿名"
fi
echo "=========================================="

# 运行容器
# 注意：我们将参数以 --key value 的形式透传给内部脚本
docker run --rm \
  -v "$(pwd):/workspace" \
  -w /workspace \
  --entrypoint /bin/sh \
  rancher/mirrored-skopeo-skopeo:v1.13.2 \
  ./scripts/pull.sh \
  --list "$ARG_LIST" \
  --dir "$ARG_DIR" \
  --arch "$ARG_ARCH" \
  --mirror "$ARG_MIRROR" \
  --user "$ARG_USER" \
  --pass "$ARG_PASS"

if [ $? -eq 0 ]; then
    echo "✅ 任务完成。"
else
    echo "❌ 任务存在错误。"
fi