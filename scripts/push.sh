#!/bin/sh

# --- 默认配置 ---
INPUT_DIR="image_caches"
NEXUS_HOST=""
NEXUS_USER=""
NEXUS_PASS=""

# --- 参数解析 (兼容 sh) ---
while [ $# -gt 0 ]; do
  key="$1"
  case $key in
    --dir|--input)
      INPUT_DIR="$2"; shift; shift ;;
    --dir=*|--input=*)
      INPUT_DIR="${1#*=}"; shift ;;
    --nexus|--target)
      NEXUS_HOST="$2"; shift; shift ;;
    --nexus=*|--target=*)
      NEXUS_HOST="${1#*=}"; shift ;;
    --user)
      NEXUS_USER="$2"; shift; shift ;;
    --user=*)
      NEXUS_USER="${1#*=}"; shift ;;
    --pass)
      NEXUS_PASS="$2"; shift; shift ;;
    --pass=*)
      NEXUS_PASS="${1#*=}"; shift ;;
    *)
      if [ -z "$1" ]; then shift; continue; fi
      echo "⚠️  未知参数: $1"; shift ;;
  esac
done

if [ -z "$NEXUS_HOST" ]; then
    echo "✘ 错误: 必须提供 Nexus 地址 (--nexus)"
    exit 1
fi

echo ">>> [Config] 目录: $INPUT_DIR -> Nexus: $NEXUS_HOST"

for dir in "$INPUT_DIR"/*; do
    [ -d "$dir" ] || continue
    dirname=$(basename "$dir")

    echo "------------------------------------------------"
    echo "Processing: $dirname"

    # 还原逻辑
    temp_name=$(echo "$dirname" | sed 's|__|/|g')
    full_name=$(echo "$temp_name" | sed 's|\(.*\)/|\1:|')
    clean_name=$(echo "$full_name" | sed -E 's|^[^/]+\.[^/]+/||')
    
    target_image="$NEXUS_HOST/$clean_name"
    echo "    -> Target: $target_image"

    skopeo copy --all --dest-tls-verify=false \
        --dest-creds "$NEXUS_USER:$NEXUS_PASS" \
        "dir:$dir" "docker://$target_image"

    if [ $? -eq 0 ]; then echo "✔ [Pushed]"; else echo "✘ [Failed]"; fi
done

echo ">>> 全部上传完成。"