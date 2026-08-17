#!/usr/bin/env bash
# U 盘 Ventoy/APK：删错误 linux zip、核对 5.0 包、拷新包。
#   bash apps_script_5.0/pack_upload/usb_merchant_50.sh audit
#   bash apps_script_5.0/pack_upload/usb_merchant_50.sh delete-bad-linux
#   bash apps_script_5.0/pack_upload/usb_merchant_50.sh copy-all
#   bash apps_script_5.0/pack_upload/usb_merchant_50.sh copy-linux /path/to.zip
set -euo pipefail

# shellcheck source=constants.sh
source "$(cd "$(dirname "$0")" && pwd)/constants.sh"
UBUNTU_HOST="${UBUNTU_HOST:-sucre@192.168.1.13}"
USB_APK="${USB_APK:-/media/sucre/Ventoy/APK}"

run_remote() {
  ssh -o ConnectTimeout=20 "$UBUNTU_HOST" "bash -s" <<REMOTE
set -euo pipefail
# Mount Ventoy (sdb1 or by label)
if ! mountpoint -q /media/sucre/Ventoy 2>/dev/null; then
  PART=\$(lsblk -pn -o NAME,LABEL | awk '\$2=="Ventoy"{print \$1; exit}')
  if [[ -n "\$PART" ]]; then
    udisksctl mount -b "\$PART" 2>/dev/null || sudo mount -t exfat "\$PART" /media/sucre/Ventoy 2>/dev/null || true
  else
    udisksctl mount -b /dev/sdb1 2>/dev/null || true
  fi
fi
mkdir -p "$USB_APK"
$1
REMOTE
}

delete_bad_linux() {
  run_remote "
echo '=== delete linux zips ==='
rm -rfv $USB_APK/lukice_pos-linux-5.0-*.zip $USB_APK/lukice_pos-linux-5.0-* 2>/dev/null || true
ls -lah $USB_APK/*linux* 2>/dev/null || echo 'no linux zips left'
sync
"
}

audit_packages() {
  run_remote "
echo '=== Ventoy/APK listing ==='
ls -lah $USB_APK/ 2>/dev/null || { echo 'USB not mounted'; exit 2; }
echo
echo '=== expected 5.0 merchant on stick (keep 2.0/4.0 if present) ==='
for pat in 'lukice_pos-p9-5.0-*.apk' 'lukice_pos-android-5.0-*.apk' 'lukice_pos-api22-5.0-*.apk' 'lukice_pos-linux-5.0-*.zip'; do
  echo \"-- \$pat --\"
  ls -1 $USB_APK/\$pat 2>/dev/null | sort -V | tail -3 || echo '(none)'
done
"
}

copy_file() {
  local src="$1"
  local base
  base="$(basename "$src")"
  test -f "$src"
  scp -o ConnectTimeout=60 "$src" "$UBUNTU_HOST:$USB_APK/"
  run_remote "ls -lh $USB_APK/$base; sync"
}

copy_all() {
  local apk_dir="$MERCHANT/build/app/outputs/flutter-apk"
  copy_file "$(ls -t "$apk_dir"/lukice_pos-p9-5.0-*_*.apk 2>/dev/null | head -1)"
  copy_file "$(ls -t "$apk_dir"/lukice_pos-android-5.0-*_*.apk 2>/dev/null | head -1)"
  copy_file "$(ls -t "$WS/releases/api22"/lukice_pos-api22-5.0-*.apk 2>/dev/null | sort -V | tail -1)"
  copy_file "$(ls -t "$WS/releases/linux"/lukice_pos-linux-5.0-*_*.zip 2>/dev/null | head -1)"
  copy_file "$MERCHANT/p9/install_ubuntu_pos_5.sh"
  run_remote "chmod +x $USB_APK/install_ubuntu_pos_5.sh"
}

cmd="${1:-audit}"
case "$cmd" in
  delete-bad-linux) delete_bad_linux ;;
  audit) audit_packages ;;
  copy-all) copy_all ;;
  copy-linux) copy_file "${2:?zip path}" ;;
  copy-file) copy_file "${2:?file path}" ;;
  *) echo "usage: $0 {audit|delete-bad-linux|copy-all|copy-linux|copy-file <path>}" >&2; exit 1 ;;
esac
