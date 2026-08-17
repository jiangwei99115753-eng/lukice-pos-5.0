#!/bin/bash
# V1-B18 一键：安装最新 api22 APK + 按清理清单卸载闲置应用
#
# 用法（Ubuntu，设备已 adb 连接）：
#   bash pack_upload/setup_v1_device.sh
#   bash pack_upload/setup_v1_device.sh --apk /path/to.apk
#   bash pack_upload/setup_v1_device.sh --clean-only
#   bash pack_upload/setup_v1_device.sh --install-only
#   bash pack_upload/setup_v1_device.sh --no-launch
#
# 清单真源：docs/V1_APP_CLEANUP.md

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export PATH="${HOME}/.android-sdk/platform-tools:${PATH:-}"

DO_INSTALL=1
DO_CLEAN=1
DO_LAUNCH=1
APK_OVERRIDE=""

usage() {
  sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'
  exit "${1:-0}"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --apk) APK_OVERRIDE="${2:?}"; shift 2 ;;
    --clean-only) DO_INSTALL=0; shift ;;
    --install-only) DO_CLEAN=0; shift ;;
    --no-launch) DO_LAUNCH=0; shift ;;
    -h|--help) usage 0 ;;
    *) echo "Unknown arg: $1"; usage 1 ;;
  esac
done

adb_bin() {
  if command -v adb >/dev/null 2>&1; then
    command -v adb
  elif [[ -x "${HOME}/.android-sdk/platform-tools/adb" ]]; then
    echo "${HOME}/.android-sdk/platform-tools/adb"
  else
    echo "adb not found" >&2
    exit 1
  fi
}

ADB="$(adb_bin)"

wait_device() {
  echo "==> waiting for adb device..."
  "$ADB" start-server >/dev/null
  "$ADB" wait-for-device
  local n
  n="$("$ADB" devices | awk '/\tdevice$/{c++} END{print c+0}')"
  if [[ "$n" -ne 1 ]]; then
    echo "ERROR: need exactly 1 device in 'device' state, found $n:" >&2
    "$ADB" devices -l >&2
    exit 1
  fi
  local model sdk
  model="$("$ADB" shell getprop ro.product.model 2>/dev/null | tr -d '\r')"
  sdk="$("$ADB" shell getprop ro.build.version.sdk 2>/dev/null | tr -d '\r')"
  echo "    model=$model sdk=$sdk"
  if [[ "$model" != *V1* && "$model" != *v1* ]]; then
    echo "WARN: model does not look like V1 ($model). Continue in 5s (Ctrl-C to abort)..."
    sleep 5
  fi
}

pick_apk() {
  if [[ -n "$APK_OVERRIDE" ]]; then
    [[ -f "$APK_OVERRIDE" ]] || { echo "APK not found: $APK_OVERRIDE" >&2; exit 1; }
    echo "$APK_OVERRIDE"
    return
  fi
  local dir="$ROOT/releases/api22"
  [[ -d "$dir" ]] || { echo "No releases/api22 under $ROOT" >&2; exit 1; }
  # Prefer highest versionCode in filename lukice_pos-api22-5.0-<code>.apk
  local best=""
  local best_code=0
  local f base code
  shopt -s nullglob
  for f in "$dir"/lukice_pos-api22-5.0-*.apk; do
    base="$(basename "$f")"
    # skip long name with versionName in middle if also have short code-only copy
    if [[ "$base" =~ ^lukice_pos-api22-5\.0-([0-9]+)\.apk$ ]]; then
      code="${BASH_REMATCH[1]}"
      if (( code > best_code )); then
        best_code=$code
        best="$f"
      fi
    fi
  done
  shopt -u nullglob
  if [[ -z "$best" ]]; then
    best="$(ls -t "$dir"/lukice_pos-api22-5.0-*.apk 2>/dev/null | head -1 || true)"
  fi
  [[ -n "$best" && -f "$best" ]] || { echo "No api22 APK in $dir" >&2; exit 1; }
  echo "$best"
}

# 第三方：完整卸载
THIRD_PARTY=(
  com.example.postouch_android
  com.example.perfect_android
  com.lukice.sunmiprobe
)

# 系统：当前用户卸载（保留系统分区，可恢复）
USER0_REMOVE=(
  com.android.gallery3d
  com.android.soundrecorder
  com.android.vending
  com.google.android.gm
  com.google.android.apps.maps
  com.estrongs.android.pop
  com.woyou.instructions_v5
  com.longcheertel.midtest
  com.android.galaxy4
  com.android.dreams.basic
  com.android.dreams.phototable
  com.android.musicvis
  com.android.noisefield
  com.android.phasebeam
  com.android.wallpaper.holospiral
  com.android.wallpaper.livepicker
  com.sunmi.userfeedback
  woyou.market
  com.woyou.hardwarekeeper
  com.android.providers.downloads.ui
  com.sunmi.ota
  sunmi.otarecovery
)

PKG_POS="com.lukice.pos.v4.api22"

install_apk() {
  local apk
  apk="$(pick_apk)"
  echo "==> install $apk"
  "$ADB" install -r -d "$apk"
}

clean_apps() {
  local p ok
  echo "==> uninstall third-party junk"
  for p in "${THIRD_PARTY[@]}"; do
    if "$ADB" uninstall "$p" >/tmp/v1_setup_uninst.txt 2>&1; then
      echo "  OK uninstall $p"
    else
      echo "  skip $p ($(tr -d '\r' </tmp/v1_setup_uninst.txt | tail -1))"
    fi
  done
  echo "==> uninstall --user 0 (system bloat)"
  for p in "${USER0_REMOVE[@]}"; do
    ok="$("$ADB" shell pm uninstall -k --user 0 "$p" 2>&1 | tr -d '\r')"
    if echo "$ok" | grep -qi success; then
      echo "  OK user0 $p"
    else
      echo "  skip $p ($ok)"
    fi
  done
}

launch_pos() {
  echo "==> launch $PKG_POS"
  "$ADB" shell am force-stop "$PKG_POS" 2>/dev/null || true
  "$ADB" shell monkey -p "$PKG_POS" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1 || \
    "$ADB" shell am start -n "${PKG_POS}/com.lukice.pos.v4.MainActivity" 2>/dev/null || true
}

main() {
  wait_device
  if [[ "$DO_INSTALL" -eq 1 ]]; then
    install_apk
  fi
  if [[ "$DO_CLEAN" -eq 1 ]]; then
    clean_apps
  fi
  if [[ "$DO_LAUNCH" -eq 1 && "$DO_INSTALL" -eq 1 ]]; then
    launch_pos
  fi
  echo "==> remaining third-party packages:"
  "$ADB" shell pm list packages -3 | tr -d '\r'
  echo "DONE. See docs/V1_APP_CLEANUP.md"
}

main
