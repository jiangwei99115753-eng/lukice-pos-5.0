#!/usr/bin/env bash
# Lukice POS → P9 一键无线安装（分片 + 重试 + 启动）
#
# 用法（在 lukice_pos_p9 任意位置，推荐在项目根或本目录打开终端）：
#   ./p9/install.sh 192.168.1.8
#   ./p9/install.sh 192.168.1.8 --build
#   ./p9/install.sh 192.168.1.10:5555
#
# 特性：
# - 项目可整体移动；路径相对本脚本自动解析
# - 自动准备 adb（系统已有则用；否则下载到 p9/.cache/platform-tools）
# - 仅无线 ADB；APK 分片推送 + 校验大小 + 失败重试
# - 安装后自动启动 App
# - 默认安装 release APK（与 Drive 在线更新同一签名/产物）
set -euo pipefail

P9_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${P9_DIR}/.." && pwd)"
chmod +x "${P9_DIR}/install.sh" "${P9_DIR}/ensure_adb.sh" 2>/dev/null || true
# shellcheck source=ensure_adb.sh
source "${P9_DIR}/ensure_adb.sh"

PACKAGE="com.lukice.pos.v4"
ACTIVITY="com.lukice.pos.v4/.MainActivity"
APK_REL="build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk"
CHUNK_DIR_REL="build/app/outputs/flutter-apk/chunks"
CHUNK_BYTES="${P9_CHUNK_BYTES:-2m}"
PUSH_RETRIES="${P9_PUSH_RETRIES:-8}"
ADB_PORT_DEFAULT="5555"
APPS_SCRIPT_URL="${APPS_SCRIPT_URL:-https://script.google.com/macros/s/AKfycbw5h55UMep7iccOVU3171uAnvG4sLsZsVV6m4v81X4JwCmljFAYGOJSuQP5aNRB0UJCYA/exec}"

FORCE_BUILD=0
TARGET_RAW=""

usage() {
  cat <<EOF
用法:
  $(basename "$0") <设备IP>[:端口] [--build]

示例:
  $(basename "$0") 192.168.1.8
  $(basename "$0") 192.168.1.10:5555 --build

环境变量（可选）:
  APPS_SCRIPT_URL   Apps Script Web App URL（打包时用）
  P9_CHUNK_BYTES    分片大小，默认 5m
  P9_PUSH_RETRIES   每片最大重试次数，默认 8
  JAVA_HOME         若本机无 Java，可指向项目 .jdk17
EOF
}

for arg in "$@"; do
  case "$arg" in
    -h|--help)
      usage
      exit 0
      ;;
    --build)
      FORCE_BUILD=1
      ;;
    *)
      if [[ -z "$TARGET_RAW" ]]; then
        TARGET_RAW="$arg"
      else
        echo "✗ 未知参数: $arg" >&2
        usage
        exit 1
      fi
      ;;
  esac
done

if [[ -z "$TARGET_RAW" ]]; then
  echo "✗ 请提供 P9 的 IP，例如: ./p9/install.sh 192.168.1.8" >&2
  usage
  exit 1
fi

# Normalize host:port
if [[ "$TARGET_RAW" == *:* ]]; then
  DEV="$TARGET_RAW"
else
  DEV="${TARGET_RAW}:${ADB_PORT_DEFAULT}"
fi

HOST="${DEV%%:*}"
PORT="${DEV##*:}"

echo "══════════════════════════════════════"
echo " Lukice POS 4.0 → P9 无线安装"
echo " 项目: $ROOT"
echo " 设备: $DEV"
echo "══════════════════════════════════════"

cd "$ROOT"
ensure_adb

# Optional JDK for build on macOS project layout
if [[ -z "${JAVA_HOME:-}" ]]; then
  for candidate in \
    "$ROOT/.jdk17/jdk-17.0.20+8/Contents/Home" \
    "$(cd "$ROOT/.." && pwd)/lukice_pos/.jdk17/jdk-17.0.20+8/Contents/Home"
  do
    if [[ -d "$candidate" ]]; then
      export JAVA_HOME="$candidate"
      export PATH="$JAVA_HOME/bin:$PATH"
      break
    fi
  done
fi

APK="$ROOT/$APK_REL"
CHUNK_DIR="$ROOT/$CHUNK_DIR_REL"

need_build=0
if [[ "$FORCE_BUILD" -eq 1 ]]; then
  need_build=1
elif [[ ! -f "$APK" ]]; then
  echo "→ 未找到 APK，将自动打包…"
  need_build=1
fi

if [[ "$need_build" -eq 1 ]]; then
  if ! command -v flutter >/dev/null 2>&1; then
    echo "✗ 需要 flutter 才能打包。请先安装 Flutter，或在已有 APK 时省略 --build。" >&2
    exit 1
  fi
  if [[ -x "$ROOT/tool/build_p9.sh" ]]; then
    APPS_SCRIPT_URL="$APPS_SCRIPT_URL" "$ROOT/tool/build_p9.sh"
  else
    flutter build apk --release --split-per-abi --target-platform android-arm \
      --dart-define=APPS_SCRIPT_URL="$APPS_SCRIPT_URL"
  fi
fi

if [[ ! -f "$APK" ]]; then
  # 兼容旧路径：若只有 debug 包则提示，避免静默装错签名策略
  local_debug="$ROOT/build/app/outputs/flutter-apk/app-armeabi-v7a-debug.apk"
  if [[ -f "$local_debug" ]]; then
    echo "✗ 找到旧的 debug APK，但本脚本已改为安装 release：" >&2
    echo "  $APK" >&2
    echo "  请执行: ./p9/install.sh $TARGET_RAW --build" >&2
    echo "  或删除旧 debug 包后重试。Drive 更新也必须上传 release 包。" >&2
    exit 1
  fi
  echo "✗ APK 不存在: $APK" >&2
  exit 1
fi

echo "→ APK: $APK ($(du -h "$APK" | awk '{print $1}'))"

echo "→ 连接 $DEV …"
"$ADB" disconnect "$DEV" >/dev/null 2>&1 || true
if ! "$ADB" connect "$DEV" >/dev/null; then
  echo "✗ adb connect 失败。请确认 P9 已开无线调试，且与本机同一局域网。" >&2
  exit 1
fi

# Wait until device ready
ready=0
for _ in $(seq 1 15); do
  state="$("$ADB" -s "$DEV" get-state 2>/dev/null || true)"
  if [[ "$state" == "device" ]]; then
    ready=1
    break
  fi
  sleep 1
  "$ADB" connect "$DEV" >/dev/null 2>&1 || true
done

if [[ "$ready" -ne 1 ]]; then
  echo "✗ 设备未就绪。当前 adb devices:" >&2
  "$ADB" devices -l >&2
  exit 1
fi
echo "→ 已连接: $DEV"

echo "→ 分片 ${CHUNK_BYTES} …"
rm -rf "$CHUNK_DIR"
mkdir -p "$CHUNK_DIR"
# macOS/BSD split uses -b 5m; GNU split same
split -b "$CHUNK_BYTES" -a 3 "$APK" "$CHUNK_DIR/part_"
PARTS=()
while IFS= read -r line; do
  [[ -n "$line" ]] && PARTS+=("$line")
done <<EOF
$(ls -1 "$CHUNK_DIR"/part_* | sort)
EOF
PART_COUNT="${#PARTS[@]}"
echo "→ 共 ${PART_COUNT} 片"

"$ADB" -s "$DEV" shell "rm -f /data/local/tmp/part_* /data/local/tmp/lukice.apk" >/dev/null

local_size() {
  local f="$1"
  if stat -f%z "$f" >/dev/null 2>&1; then
    stat -f%z "$f"
  else
    stat -c%s "$f"
  fi
}

remote_size() {
  local remote="$1"
  "$ADB" -s "$DEV" shell "wc -c < '$remote' 2>/dev/null" | tr -d ' \r'
}

push_one() {
  local local_file="$1"
  local base remote expected got attempt
  base="$(basename "$local_file")"
  remote="/data/local/tmp/${base}"
  expected="$(local_size "$local_file")"

  for attempt in $(seq 1 "$PUSH_RETRIES"); do
    got="$(remote_size "$remote" || echo 0)"
    if [[ "$got" == "$expected" ]]; then
      echo "  ✓ $base (已存在，跳过)"
      return 0
    fi
    echo "  → 推送 $base  (尝试 ${attempt}/${PUSH_RETRIES})"
    if "$ADB" -s "$DEV" push "$local_file" "$remote" >/dev/null; then
      got="$(remote_size "$remote" || echo 0)"
      if [[ "$got" == "$expected" ]]; then
        echo "  ✓ $base"
        return 0
      fi
      echo "  ! 大小不符 local=${expected} remote=${got}，重试…"
    else
      echo "  ! push 失败，重试…"
    fi
    "$ADB" -s "$DEV" shell "rm -f '$remote'" >/dev/null 2>&1 || true
    sleep 1
  done
  echo "✗ 推送失败: $base" >&2
  return 1
}

echo "→ 逐片推送（失败自动重试）…"
i=0
for part in "${PARTS[@]}"; do
  i=$((i + 1))
  echo "  [${i}/${PART_COUNT}] $(basename "$part")"
  push_one "$part"
done

echo "→ 设备上合并并安装…"
"$ADB" -s "$DEV" shell "cat /data/local/tmp/part_* > /data/local/tmp/lukice.apk"
"$ADB" -s "$DEV" shell "pm install -r /data/local/tmp/lukice.apk"

echo "→ 清理临时分片…"
"$ADB" -s "$DEV" shell "rm -f /data/local/tmp/part_* /data/local/tmp/lukice.apk" >/dev/null 2>&1 || true

echo "→ 启动 ${ACTIVITY} …"
"$ADB" -s "$DEV" shell am start -n "$ACTIVITY" >/dev/null

echo "══════════════════════════════════════"
echo " ✓ 完成：已安装并启动 Lukice POS 4.0"
echo "   设备 $DEV"
echo "══════════════════════════════════════"
