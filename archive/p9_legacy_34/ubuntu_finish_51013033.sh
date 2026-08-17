#!/usr/bin/env bash
# Ubuntu 本机一键：删 U 盘旧 linux zip → 打 51013033 → 安装 → 拷 zip 到 Ventoy/APK
#   cd ~/lukice_pos_5 && bash p9/ubuntu_finish_51013033.sh
set -euo pipefail
cd "$HOME/lukice_pos_5"
export BUILD_NAME=5.0.260817 BUILD_NUMBER=51013033
export USB_APK=/media/sucre/Ventoy/APK
bash tool/build_linux_release.sh 2>/dev/null || true
# inline if server script not present
source "$HOME/lukice_env.sh"
python3 - <<'PY'
from pathlib import Path
import re
p = Path("pubspec.yaml")
t = p.read_text()
t2, n = re.subn(r'^version:\s*.+$', 'version: 5.0.260817+51013033', t, count=1, flags=re.M)
p.write_text(t2)
PY
PART=$(lsblk -pn -o NAME,LABEL | awk '$2=="Ventoy"{print $1; exit}')
[[ -n "$PART" ]] && udisksctl mount -b "$PART" 2>/dev/null || true
rm -fv "$USB_APK"/lukice_pos-linux-5.0-*.zip 2>/dev/null || true
bash tool/build_linux_release.sh
bash p9/rebuild_lukice_5.sh
ZIP="build/linux/x64/release/lukice_pos-linux-5.0-5.0.260817_51013033.zip"
[[ -f "$ZIP" ]] || ZIP="build/linux/x64/release/lukice_pos-linux-5.0-51013033.zip"
cp -fv "$ZIP" "$USB_APK/" 2>/dev/null || true
sync
strings build/linux/x64/release/bundle/lib/libapp.so | grep -E '^Lukice POS|AKfycbz9ci8' | head -3
echo DONE
