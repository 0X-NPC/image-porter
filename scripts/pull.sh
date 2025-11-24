#!/bin/sh

# --- 默认配置 ---
LIST_FILE="image-list.txt"
OUTPUT_DIR="image_caches"
ARCH="amd64"
NEXUS_MIRROR=""
REPO_USER=""
REPO_PASS=""

# --- 参数解析 (兼容 sh) ---
while [ $# -gt 0 ]; do
  key="$1"
  case $key in
    --list|--file)
      LIST_FILE="$2"
      shift; shift
      ;;
    --list=*|--file=*)
      LIST_FILE="${1#*=}"
      shift
      ;;
    --dir|--output)
      OUTPUT_DIR="$2"
      shift; shift
      ;;
    --dir=*|--output=*)
      OUTPUT_DIR="${1#*=}"
      shift
      ;;
    --arch)
      ARCH="$2"
      shift; shift
      ;;
    --arch=*)
      ARCH="${1#*=}"
      shift
      ;;
    --mirror)
      NEXUS_MIRROR="$2"
      shift; shift
      ;;
    --mirror=*)
      NEXUS_MIRROR="${1#*=}"
      shift
      ;;
    --user)
      REPO_USER="$2"
      shift; shift
      ;;
    --user=*)
      REPO_USER="${1#*=}"
      shift
      ;;
    --pass)
      REPO_PASS="$2"
      shift; shift
      ;;
    --pass=*)
      REPO_PASS="${1#*=}"
      shift
      ;;
    *)
      # 容错处理：遇到空字符串参数跳过
      if [ -z "$1" ]; then shift; continue; fi
      echo "⚠️  内部脚本未知参数: $1"
      shift
      ;;
  esac
done

# --- 业务逻辑 ---
SUCCESS_COUNT=0
FAIL_COUNT=0
FAILED_FILE="failed-images.txt"
: > "$FAILED_FILE"

echo ">>> [Config] 列表: $LIST_FILE | 目录: $OUTPUT_DIR | 架构: $ARCH"

if [ ! -f "$LIST_FILE" ]; then
    echo "✘ [错误] 找不到文件: $LIST_FILE"
    exit 1
fi

mkdir -p "$OUTPUT_DIR"

while IFS= read -r image || [ -n "$image" ]; do
    case "$image" in ""|\#*) continue ;; esac

    SAFE_NAME=$(echo "$image" | sed 's|/|__|g' | sed 's|:|__|g')
    TARGET_PATH="$OUTPUT_DIR/$SAFE_NAME"

    if [ -n "$NEXUS_MIRROR" ]; then
        IMAGE_PATH=$(echo "$image" | sed -E 's|^[^/]+\.[^/]+/||')
        SOURCE_IMAGE="docker://$NEXUS_MIRROR/$IMAGE_PATH"
    else
        SOURCE_IMAGE="docker://$image"
    fi

    echo "------------------------------------------------"
    echo "Processing: $image"

    # 执行下载 (根据是否有密码动态调整命令)
    OUTPUT=$(
        if [ -n "$REPO_USER" ]; then
             skopeo copy --override-arch "$ARCH" --src-tls-verify=false --dest-compress=false \
                --src-creds "$REPO_USER:$REPO_PASS" \
                "$SOURCE_IMAGE" "dir:$TARGET_PATH" 2>&1
        else
             skopeo copy --override-arch "$ARCH" --src-tls-verify=false --dest-compress=false \
                "$SOURCE_IMAGE" "dir:$TARGET_PATH" 2>&1
        fi
    )
    
    if [ $? -eq 0 ]; then
        echo "✔ [OK]"
        SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
    else
        echo "✘ [FAIL]"
        echo "   Log: $OUTPUT"
        FAIL_COUNT=$((FAIL_COUNT + 1))
        echo "$image" >> "$FAILED_FILE"
    fi

done < "$LIST_FILE"

chmod -R 777 "$OUTPUT_DIR"

echo ""
echo "=== Summary ==="
echo " 🟢 Success : $SUCCESS_COUNT"
echo " 🔴 Failed  : $FAIL_COUNT"
if [ $FAIL_COUNT -gt 0 ]; then
    echo "⚠️  Failures saved to: $FAILED_FILE"
    exit 1
fi
exit 0