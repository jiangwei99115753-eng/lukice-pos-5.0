#!/usr/bin/env bash
# 在 Ubuntu 测试机 **本机终端** 运行（无需 Mac SSH）。
# 前置：~/lukice_pos_5 已是 app_60 同步树（Mac rsync 或 U 盘解压 lukice_pos_5_app60.tgz）。
#
#   bash ~/lukice_pos_5/server/scripts/run_on_ubuntu_local.sh
# 或从 Mac 拷过去：
#   bash /path/to/apps_script_5.0/server/scripts/run_on_ubuntu_local.sh
set -euo pipefail

ROOT="${LUKICE5_ROOT:-$HOME/lukice_pos_5}"
USB_APK="${USB_APK:-/media/sucre/Ventoy/APK}"
SCRIPT_WS="$(cd "$(dirname "$0")/../.." && pwd)"
TRACKER="$SCRIPT_WS/releases/merchant.version"

if [[ -z "${BUILD_NAME:-}" || -z "${BUILD_NUMBER:-}" ]]; then
  if [[ ! -f "$TRACKER" ]]; then
    echo "Set BUILD_NAME/BUILD_NUMBER or create $TRACKER" >&2
    exit 1
  fi
  read -r BUILD_NAME BUILD_NUMBER < <(python3 "$SCRIPT_WS/server/scripts/next_version_50.py" "$TRACKER" --read)
fi

WS="$SCRIPT_WS"
if [[ -f "$ROOT/pubspec.yaml" ]]; then
  WS="$ROOT"
fi

source "$HOME/lukice_env.sh"
cd "$WS"

echo "=== version ${BUILD_NAME}+${BUILD_NUMBER} ==="
python3 - <<PY
from pathlib import Path
import re
p = Path("pubspec.yaml")
t = p.read_text()
t2, n = re.subn(r'^version:\\s*.+\$', 'version: ${BUILD_NAME}+${BUILD_NUMBER}', t, count=1, flags=re.M)
if n != 1:
    raise SystemExit('pubspec update failed')
p.write_text(t2)
print([l for l in t2.splitlines() if l.startswith('version:')][0])
PY

if mountpoint -q /media/sucre/Ventoy 2>/dev/null || true; then
  PART=$(lsblk -pn -o NAME,LABEL | awk '$2=="Ventoy"{print $1; exit}')
  [[ -n "$PART" ]] && udisksctl mount -b "$PART" 2>/dev/null || true
fi
if [[ -d "$USB_APK" ]]; then
  echo "=== delete old linux zips on USB ==="
  rm -fv "$USB_APK"/lukice_pos-linux-5.0-*.zip 2>/dev/null || true
fi

echo "=== build linux zip ==="
bash tool/build_linux_release.sh

echo "=== install + restart lukice_pos_5 ==="
bash p9/rebuild_lukice_5.sh

if [[ -d "$USB_APK" ]]; then
  echo "=== copy linux zip to USB ==="
  ZIP="$WS/build/linux/x64/release/lukice_pos-linux-5.0-${BUILD_NAME}_${BUILD_NUMBER}.zip"
  [[ -f "$ZIP" ]] || ZIP="$WS/build/linux/x64/release/lukice_pos-linux-5.0-${BUILD_NUMBER}.zip"
  cp -fv "$ZIP" "$USB_APK/"
  sync
  ls -lh "$USB_APK"/lukice_pos-linux-5.0-* "$USB_APK"/lukice_pos-*-5.0-* 2>/dev/null | tail -10
fi

echo "=== verify branding ==="
strings "$WS/build/linux/x64/release/bundle/lib/libapp.so" | grep -E '^Lukice POS|AKfycbz9ci8' | head -3
echo "DONE local ubuntu ${BUILD_NAME}+${BUILD_NUMBER}"
