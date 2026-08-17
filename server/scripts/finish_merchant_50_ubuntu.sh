#!/usr/bin/env bash
# 等待 Ubuntu SSH 可用后：删 U 盘错误 zip → Linux（app_60）→ Drive → U 盘全套 5.0。
#
#   bash apps_script_5.0/server/scripts/finish_merchant_50_ubuntu.sh
#   BUILD_NAME=5.0.260817 BUILD_NUMBER=51013033 bash …   # 指定版本（不 bump tracker）
#   BUMP_VERSION=1 bash …                                 # 先 bump merchant.version 再打
#
# 日志：/tmp/finish_merchant_50_ubuntu.log
set -euo pipefail

WS="$(cd "$(dirname "$0")/../.." && pwd)"
TRACKER="$WS/releases/merchant.version"
UBUNTU_HOST="${UBUNTU_HOST:-sucre@192.168.1.13}"
LOG="/tmp/finish_merchant_50_ubuntu.log"
MAX_TRIES="${MAX_TRIES:-360}"   # 360×30s ≈ 3h
SLEEP_SEC="${SLEEP_SEC:-30}"

echo "=== $(date) finish_merchant_50_ubuntu start ==="
echo "WS=$WS host=$UBUNTU_HOST tries=$MAX_TRIES"

ssh_ok() {
  ssh -o ConnectTimeout=8 -o BatchMode=yes "$UBUNTU_HOST" 'echo SSH_OK' 2>/dev/null | grep -q SSH_OK && return 0
  return 1
}

try=0
until ssh_ok; do
  try=$((try + 1))
  if (( try > MAX_TRIES )); then
    echo "ERROR: SSH still down after $try attempts"
    exit 1
  fi
  echo "$(date) waiting SSH ($try/$MAX_TRIES)..."
  sleep "$SLEEP_SEC"
done

echo "=== $(date) SSH up — run pipeline ==="

cd "$WS"

if [[ "${BUMP_VERSION:-0}" == "1" ]]; then
  read -r BUILD_NAME BUILD_NUMBER < <(python3 "$WS/server/scripts/next_version_50.py" "$TRACKER" --write)
elif [[ -z "${BUILD_NAME:-}" || -z "${BUILD_NUMBER:-}" ]]; then
  read -r BUILD_NAME BUILD_NUMBER < <(python3 "$WS/server/scripts/next_version_50.py" "$TRACKER" --read)
fi
export BUILD_NAME BUILD_NUMBER
echo "merchant ${BUILD_NAME}+${BUILD_NUMBER}"

echo "--- step 1: delete bad linux zips on USB ---"
bash server/scripts/usb_merchant_50.sh delete-bad-linux

echo "--- step 2: audit USB before ---"
bash server/scripts/usb_merchant_50.sh audit || true

echo "--- step 3: Linux build + Drive (app_60) ---"
USB_COPY=0 bash server/scripts/release_linux_50.sh

LINUX_ZIP="$WS/releases/linux/lukice_pos-linux-5.0-${BUILD_NAME}_${BUILD_NUMBER}.zip"
if [[ ! -f "$LINUX_ZIP" ]]; then
  LINUX_ZIP="$(ls -t "$WS/releases/linux"/lukice_pos-linux-5.0-*_"${BUILD_NUMBER}".zip 2>/dev/null | head -1)"
fi
test -f "$LINUX_ZIP"
for _try in 1 2 3; do
  [[ -s "$LINUX_ZIP" ]] && break
  sleep 2
done

echo "--- step 4: verify Linux zip branding ---"
verify_linux_branding() {
  local zip="$1"
  local tmp
  tmp=$(mktemp -d)
  unzip -q "$zip" "bundle/lib/libapp.so" -d "$tmp"
  strings "$tmp/bundle/lib/libapp.so" | grep -q 'Lukice POS 5.0' \
    && strings "$tmp/bundle/lib/libapp.so" | grep -q 'AKfycbz9ci8' \
    && unzip -l "$zip" | grep -qE 'bundle/lukice_pos_5$'
  local ok=$?
  rm -rf "$tmp"
  return $ok
}
if ! verify_linux_branding "$LINUX_ZIP"; then
  sleep 3
  if ! verify_linux_branding "$LINUX_ZIP"; then
    echo "ERROR: Linux zip missing Lukice POS 5.0 branding" >&2
    exit 2
  fi
fi
echo "Linux zip OK: $LINUX_ZIP"

echo "--- step 5: copy all 5.0 to USB ---"
bash server/scripts/usb_merchant_50.sh copy-all

echo "--- step 6: audit USB after ---"
bash server/scripts/usb_merchant_50.sh audit

echo "--- step 7: Ubuntu app running? ---"
ssh -o ConnectTimeout=15 "$UBUNTU_HOST" 'pgrep -af lukice_pos_5 || true; tail -5 /tmp/lukice5.log 2>/dev/null || true'

echo "=== $(date) ALL DONE ==="
echo "merchant ${BUILD_NAME}+${BUILD_NUMBER} | linux zip: $LINUX_ZIP"
