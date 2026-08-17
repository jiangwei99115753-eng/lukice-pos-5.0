#!/usr/bin/env bash
# 5.0 商户全渠道发版：P9 + 手机 + api22 + Linux + U 盘（不含管理端）。
#
#   bash apps_script_5.0/server/scripts/release_merchant_50_all.sh
#   SKIP_LINUX=1 bash ...   # Ubuntu SSH 不可用时只打安卓+api22
set -euo pipefail

WS="$(cd "$(dirname "$0")/../.." && pwd)"
export APPS_SCRIPT_URL="${APPS_SCRIPT_URL:-https://script.google.com/macros/s/AKfycbz9ci8uxhIqsiHGTw4wUPlwhOANDeQufcVn-owieUBYCE-7LQuLRNQIbh1jq6HIRkwtuA/exec}"
export USB_COPY="${USB_COPY:-1}"
SKIP_LINUX="${SKIP_LINUX:-0}"

echo "=== Step 0: USB cleanup + audit (needs Ubuntu + U 盘) ==="
if bash "$WS/server/scripts/usb_merchant_50.sh" delete-bad-linux 2>/dev/null; then
  bash "$WS/server/scripts/usb_merchant_50.sh" audit || true
else
  echo "WARN: USB/Ubuntu unreachable — skip delete/audit for now"
fi

echo "=== Step 1: merchant version (51 track) ==="
read -r BUILD_NAME BUILD_NUMBER < <(python3 "$WS/server/scripts/next_version_50.py" "$WS/releases/merchant.version" --write)
export BUILD_NAME BUILD_NUMBER
echo "merchant ${BUILD_NAME}+${BUILD_NUMBER}"

echo "=== Step 2: Android P9 ==="
TARGET=p9 BUILD_NAME="$BUILD_NAME" BUILD_NUMBER="$BUILD_NUMBER" bash "$WS/server/scripts/release_android_50.sh"

echo "=== Step 3: Android phone ==="
TARGET=phone BUILD_NAME="$BUILD_NAME" BUILD_NUMBER="$BUILD_NUMBER" bash "$WS/server/scripts/release_android_50.sh"

echo "=== Step 4: api22 (61 track) ==="
read -r API22_NAME API22_NUMBER < <(python3 "$WS/server/scripts/next_version_50.py" "$WS/releases/api22.version" --write)
BUILD_NAME="$API22_NAME" BUILD_NUMBER="$API22_NUMBER" bash "$WS/server/scripts/release_api22_50.sh"

if [[ "$SKIP_LINUX" == "1" ]]; then
  echo "SKIP_LINUX=1 — run later: BUILD_NAME=$BUILD_NAME BUILD_NUMBER=$BUILD_NUMBER bash $WS/server/scripts/release_linux_50.sh"
else
  echo "=== Step 5: Linux (Ubuntu) ==="
  BUILD_NAME="$BUILD_NAME" BUILD_NUMBER="$BUILD_NUMBER" bash "$WS/server/scripts/release_linux_50.sh"
fi

echo "=== Step 6: copy all 5.0 to USB ==="
bash "$WS/server/scripts/usb_merchant_50.sh" copy-all || echo "WARN: USB copy failed — retry when Ubuntu+U盘在线"

echo "ALL DONE merchant51=${BUILD_NAME}+${BUILD_NUMBER} api22=${API22_NAME}+${API22_NUMBER}"
