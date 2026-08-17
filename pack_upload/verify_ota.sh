#!/usr/bin/env bash
# 验 5.0 OTA。curl 必须 follow redirect。
#   bash verify_ota.sh android 51013033
#   bash verify_ota.sh p9 51013033
#   bash verify_ota.sh api22 61000001
#   bash verify_ota.sh linux 51013033
set -euo pipefail
# shellcheck source=constants.sh
source "$(cd "$(dirname "$0")" && pwd)/constants.sh"

PLATFORM="${1:-}"
CURRENT="${2:-0}"
if [[ -z "$PLATFORM" ]]; then
  echo "usage: $0 android|p9|api22|linux [currentVersionCode]" >&2
  exit 1
fi

curl -sS -L -X POST "$APPS_SCRIPT_URL" \
  -H 'Content-Type: application/json' \
  -d "{\"action\":\"getAppUpdate\",\"platform\":\"${PLATFORM}\",\"currentVersionCode\":${CURRENT}}"
echo
