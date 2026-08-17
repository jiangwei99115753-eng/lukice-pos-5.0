#!/usr/bin/env bash
# 不安装 APK：编译极小 dex → adb push → app_process 调 P9 ThermalPrinter。
# 用法: ./tool/p9_remote_print.sh [--font 2] [--logo] [--file receipt.txt] ...
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEV="${P9_ADB:-192.168.1.8:5555}"
SRC="$ROOT/tool/p9_remote_print/RemotePrint.java"
OUT="$ROOT/tool/p9_remote_print/out"
ANDROID_JAR="${ANDROID_JAR:-/usr/local/share/android-commandlinetools/platforms/android-34/android.jar}"
D8="${D8:-/usr/local/share/android-commandlinetools/build-tools/34.0.0/d8}"
JAVA_HOME="${JAVA_HOME:-$ROOT/.jdk17/jdk-17.0.20+8/Contents/Home}"
export JAVA_HOME
export PATH="$JAVA_HOME/bin:$PATH"

FONT=3
GRAY=7
WALK=8
LINE_SPACE=""
ENLARGE="1x1"
EM="1x1"
COLS=""
FILE=""
TEXT=""
LOGO=1
LOGO_W=150
LOGO_SRC="$ROOT/assets/brand/brand_mark.png"
REBUILD=0

usage() {
  cat <<'EOF'
用法: ./tool/p9_remote_print.sh [选项]

不 pm install，直接远程打印（约几秒推送 dex）。

  --device HOST:PORT
  --font N
  --line-space N
  --gray N
  --walk N
  --enlarge WxH
  --file PATH          本地小票文本
  --text '...'
  --logo               附带 brand_mark.png
  --logo-w N
  --rebuild            强制重新编译 dex
  -h, --help
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --device) DEV="$2"; shift 2 ;;
    --font) FONT="$2"; shift 2 ;;
    --line-space) LINE_SPACE="$2"; shift 2 ;;
    --gray) GRAY="$2"; shift 2 ;;
    --walk) WALK="$2"; shift 2 ;;
    --enlarge) ENLARGE="$2"; shift 2 ;;
    --em) EM="$2"; shift 2 ;;
    --cols) COLS="$2"; shift 2 ;;
    --file) FILE="$2"; shift 2 ;;
    --text) TEXT="$2"; shift 2 ;;
    --logo) LOGO=1; shift ;;
    --logo-w) LOGO_W="$2"; shift 2 ;;
    --rebuild) REBUILD=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "未知参数: $1"; usage; exit 1 ;;
  esac
done

if [[ ! -f "$ANDROID_JAR" ]]; then
  echo "找不到 android.jar: $ANDROID_JAR" >&2
  exit 1
fi
if [[ ! -x "$D8" ]]; then
  echo "找不到 d8: $D8" >&2
  exit 1
fi

mkdir -p "$OUT/classes"
DEX="$OUT/RemotePrint.dex"
NEED_BUILD=0
if [[ "$REBUILD" = 1 || ! -f "$DEX" || "$SRC" -nt "$DEX" ]]; then
  NEED_BUILD=1
fi

if [[ "$NEED_BUILD" = 1 ]]; then
  echo "编译 RemotePrint.dex ..."
  rm -rf "$OUT/classes" && mkdir -p "$OUT/classes"
  javac --release 11 -cp "$ANDROID_JAR" -d "$OUT/classes" "$SRC"
  (cd "$OUT" && "$D8" --min-api 24 --output . classes/RemotePrint.class)
  # d8 may write classes.dex
  if [[ -f "$OUT/classes.dex" ]]; then
    mv -f "$OUT/classes.dex" "$DEX"
  fi
  ls -lh "$DEX"
fi

adb connect "$DEV" >/dev/null || true
adb -s "$DEV" push "$DEX" /data/local/tmp/RemotePrint.dex >/dev/null

REMOTE_ARGS=(--font "$FONT" --gray "$GRAY" --walk "$WALK" --enlarge "$ENLARGE" --em "$EM")
if [[ -n "$COLS" ]]; then
  REMOTE_ARGS+=(--cols "$COLS")
fi
if [[ -n "$LINE_SPACE" ]]; then
  REMOTE_ARGS+=(--line-space "$LINE_SPACE")
fi

if [[ -n "$FILE" ]]; then
  adb -s "$DEV" push "$FILE" /data/local/tmp/lukice_receipt.txt >/dev/null
  REMOTE_ARGS+=(--file /data/local/tmp/lukice_receipt.txt)
elif [[ -n "$TEXT" ]]; then
  REMOTE_ARGS+=(--text "$TEXT")
fi

if [[ "$LOGO" = 1 ]]; then
  adb -s "$DEV" push "$LOGO_SRC" /data/local/tmp/brand_mark.png >/dev/null
  REMOTE_ARGS+=(--logo /data/local/tmp/brand_mark.png --logo-w "$LOGO_W")
fi

echo "远程打印 → $DEV  font=$FONT logo=$LOGO enlarge=$ENLARGE"
# shellcheck disable=SC2086
adb -s "$DEV" shell \
  "CLASSPATH=/data/local/tmp/RemotePrint.dex app_process /system/bin RemotePrint ${REMOTE_ARGS[*]}"
