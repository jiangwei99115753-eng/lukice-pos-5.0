#!/usr/bin/env bash
# Ubuntu 本机一键：删 U 盘旧 5.0 linux zip → 编译 → 安装 lukice_pos_5 → 拷 zip 到 Ventoy/APK
#
#   cd ~/lukice_pos_5 && bash p9/ubuntu_finish_linux.sh
#   BUILD_NAME=5.0.260817 BUILD_NUMBER=51013033 bash p9/ubuntu_finish_linux.sh
#
# 须已 source ~/lukice_env.sh（Flutter/cmake）；工程树 = merchant rsync 到 ~/lukice_pos_5。
set -euo pipefail

ROOT="${LUKICE5_ROOT:-$HOME/lukice_pos_5}"
USB_APK="${USB_APK:-/media/sucre/Ventoy/APK}"
cd "$ROOT"

if [[ ! -f "$HOME/lukice_env.sh" ]]; then
  echo "ERROR: missing ~/lukice_env.sh" >&2
  exit 1
fi
# shellcheck disable=SC1090
source "$HOME/lukice_env.sh"

if [[ -z "${BUILD_NAME:-}" || -z "${BUILD_NUMBER:-}" ]]; then
  PUBSPEC="$ROOT/pubspec.yaml"
  if [[ ! -f "$PUBSPEC" ]]; then
    echo "ERROR: missing pubspec.yaml under $ROOT" >&2
    exit 1
  fi
  VERSION_LINE="$(grep -E '^version:' "$PUBSPEC" | head -1 | sed 's/^version:[[:space:]]*//')"
  BUILD_NAME="${VERSION_LINE%%+*}"
  BUILD_NUMBER="${VERSION_LINE##*+}"
fi
export BUILD_NAME BUILD_NUMBER
echo "=== Lukice POS 5.0 linux finish ${BUILD_NAME}+${BUILD_NUMBER} ==="

python3 - <<PY
from pathlib import Path
import re
p = Path("pubspec.yaml")
t = p.read_text()
t2, n = re.subn(
    r"^version:\s*.+$",
    f"version: ${BUILD_NAME}+${BUILD_NUMBER}",
    t,
    count=1,
    flags=re.M,
)
if n != 1:
    raise SystemExit("pubspec version update failed")
p.write_text(t2)
print("pubspec ->", f"${BUILD_NAME}+${BUILD_NUMBER}")
PY

mount_ventoy() {
  if mountpoint -q "$(dirname "$USB_APK")" 2>/dev/null; then
    return 0
  fi
  local part
  part="$(lsblk -pn -o NAME,LABEL 2>/dev/null | awk '$2=="Ventoy"{print $1; exit}')"
  if [[ -n "$part" ]]; then
    udisksctl mount -b "$part" 2>/dev/null || true
  fi
}
mount_ventoy

if [[ -d "$USB_APK" ]]; then
  echo "=== remove old 5.0 linux zips on USB ==="
  rm -fv "$USB_APK"/lukice_pos-linux-5.0-*.zip 2>/dev/null || true
fi

echo "=== build linux zip (5.0) ==="
bash tool/build_linux_release.sh

echo "=== install + restart lukice_pos_5 ==="
bash p9/rebuild_lukice_5.sh

VERSION_NAME_SAFE="${BUILD_NAME//+/_}"
ZIP="$ROOT/build/linux/x64/release/lukice_pos-linux-5.0-${BUILD_NAME}_${BUILD_NUMBER}.zip"
[[ -f "$ZIP" ]] || ZIP="$ROOT/build/linux/x64/release/lukice_pos-linux-5.0-${VERSION_NAME_SAFE}_${BUILD_NUMBER}.zip"
[[ -f "$ZIP" ]] || ZIP="$ROOT/build/linux/x64/release/lukice_pos-linux-5.0-${BUILD_NUMBER}.zip"
if [[ ! -f "$ZIP" ]]; then
  echo "ERROR: linux zip not found under build/linux/x64/release/" >&2
  exit 1
fi

if [[ -d "$USB_APK" ]]; then
  echo "=== copy zip to USB ==="
  cp -fv "$ZIP" "$USB_APK/"
  sync
fi

echo "=== verify branding ==="
strings "$ROOT/build/linux/x64/release/bundle/lib/libapp.so" | grep -E '^Lukice POS 5\.0|AKfycbz9ci8' | head -3
echo "DONE ${BUILD_NAME}+${BUILD_NUMBER}"
echo "  zip: $ZIP"
