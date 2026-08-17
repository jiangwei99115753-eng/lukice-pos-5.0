#!/usr/bin/env bash
# 远程在 P9 打测试小票（装过含 ACTION_PRINT_TEST 调参的 App 后，无需重装即可改字号/Logo 等）。
# 用法见下方 --help / INSTALL.md「远程调试打印」。
set -euo pipefail

DEV="${P9_ADB:-192.168.1.8:5555}"
FONT=3
LINE_SPACE=""
GRAY=7
WALK=8
ENLARGE_W=1
ENLARGE_H=1
EM_W=1
EM_H=1
LOGO=1
LOGO_W=150
COLS=20
RECEIPT_FILE=""
RECEIPT_TEXT=""

usage() {
  cat <<'EOF'
用法: ./tool/p9_print_test.sh [选项]

选项:
  --device HOST:PORT   默认 192.168.1.8:5555（或环境变量 P9_ADB）
  --font N            setFontSize，默认 2（1 偏小，3 更大）
  --line-space N      setLineSpace；省略=不设置（用固件默认）
  --gray N            灰度 1~15，默认 7
  --walk N            打完走纸，默认 24
  --enlarge WxH       正文放大倍数，默认 1x1（例: --enlarge 2x1）
  --em WxH            商户/电话放大，默认 1x2
  --logo / --no-logo  是否打 brand logo（默认打）
  --logo-w N          logo 最大宽度像素，默认 200
  --cols N            样例票列宽，默认 24
  --file PATH         推送本地小票文本并打印（UTF-8）
  --text '...'        直接传短文本（长文案请用 --file）
  -h, --help

例:
  ./tool/p9_print_test.sh --font 2 --logo
  ./tool/p9_print_test.sh --font 1 --no-logo
  ./tool/p9_print_test.sh --font 2 --enlarge 1x1 --em 1x2 --logo-w 160
  ./tool/p9_print_test.sh --file /tmp/receipt.txt
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --device) DEV="$2"; shift 2 ;;
    --font) FONT="$2"; shift 2 ;;
    --line-space) LINE_SPACE="$2"; shift 2 ;;
    --gray) GRAY="$2"; shift 2 ;;
    --walk) WALK="$2"; shift 2 ;;
    --enlarge)
      ENLARGE_W="${2%%x*}"; ENLARGE_H="${2##*x}"; shift 2 ;;
    --em)
      EM_W="${2%%x*}"; EM_H="${2##*x}"; shift 2 ;;
    --logo) LOGO=1; shift ;;
    --no-logo) LOGO=0; shift ;;
    --logo-w) LOGO_W="$2"; shift 2 ;;
    --cols) COLS="$2"; shift 2 ;;
    --file) RECEIPT_FILE="$2"; shift 2 ;;
    --text) RECEIPT_TEXT="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "未知参数: $1"; usage; exit 1 ;;
  esac
done

adb connect "$DEV" >/dev/null || true
adb -s "$DEV" shell am force-stop com.lukice.pos >/dev/null || true

ARGS=(
  -s "$DEV" shell am start
  -n com.lukice.pos/.MainActivity
  -a com.lukice.pos.ACTION_PRINT_TEST
  --ei font_size "$FONT"
  --ei gray "$GRAY"
  --ei walk "$WALK"
  --ei enlarge_w "$ENLARGE_W"
  --ei enlarge_h "$ENLARGE_H"
  --ei em_w "$EM_W"
  --ei em_h "$EM_H"
  --ei logo_w "$LOGO_W"
  --ei cols "$COLS"
)

if [[ -n "$LINE_SPACE" ]]; then
  ARGS+=(--ei line_space "$LINE_SPACE")
fi

if [[ "$LOGO" = 1 ]]; then
  ARGS+=(--ez logo true)
else
  ARGS+=(--ez logo false)
fi

if [[ -n "$RECEIPT_FILE" ]]; then
  adb -s "$DEV" push "$RECEIPT_FILE" /data/local/tmp/lukice_receipt.txt >/dev/null
  ARGS+=(--es receipt_file /data/local/tmp/lukice_receipt.txt)
elif [[ -n "$RECEIPT_TEXT" ]]; then
  ARGS+=(--es receipt "$RECEIPT_TEXT")
fi

echo "P9 print → $DEV  font=$FONT logo=$LOGO enlarge=${ENLARGE_W}x${ENLARGE_H} em=${EM_W}x${EM_H}"
adb "${ARGS[@]}"
echo "看日志: adb -s $DEV logcat -s BuiltInPrinter:I"
