#!/usr/bin/env bash
# 5.0 商户安卓：P9 与手机分开打，各约 20MB，两个 Drive 文件。
#   TARGET=p9     → v7a   lukice_pos-p9-5.0-*      → UPDATE_DRIVE_P9_FILE_ID
#   TARGET=phone  → arm64 lukice_pos-android-5.0-* → UPDATE_DRIVE_ANDROID_FILE_ID
#   TARGET=both   → 同一 versionCode 连打两份（不要并行）
#
#   TARGET=p9 bash LukicePOS/05_merchant_5.0/pack_upload/release_android_50.sh
#   TARGET=phone bash LukicePOS/05_merchant_5.0/pack_upload/release_android_50.sh
set -euo pipefail

SCRIPT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/release_android_50.sh"

# shellcheck source=constants.sh
source "$(cd "$(dirname "$0")" && pwd)/constants.sh"
GAS_SECRET="${GAS_SERVER_SHARED_SECRET:-a42b2cc5716be6ad4ae839d5988f6ee56c8d7a6d65b3ad6c}"
TRACKER="$TRACKER_MERCHANT"

TARGET="${TARGET:-}"
if [[ "$TARGET" == "both" ]]; then
  read -r BUILD_NAME BUILD_NUMBER < <(python3 "$PACK/next_version_50.py" "$TRACKER" --write)
  TARGET=p9 BUILD_NAME="$BUILD_NAME" BUILD_NUMBER="$BUILD_NUMBER" bash "$SCRIPT"
  TARGET=phone BUILD_NAME="$BUILD_NAME" BUILD_NUMBER="$BUILD_NUMBER" bash "$SCRIPT"
  exit 0
fi

if [[ -z "${BUILD_NAME:-}" || -z "${BUILD_NUMBER:-}" ]]; then
  read -r BUILD_NAME BUILD_NUMBER < <(python3 "$PACK/next_version_50.py" "$TRACKER" --write)
fi

case "$TARGET" in
  p9|arm|v7a)
    CHANNEL=p9
    ABI_PLATFORM=android-arm
    PREFIX=lukice_pos-p9-5.0
    ENV_KEY=UPDATE_DRIVE_P9_FILE_ID
    ;;
  phone|android|arm64|v8a)
    CHANNEL=android
    ABI_PLATFORM=android-arm64
    PREFIX=lukice_pos-android-5.0
    ENV_KEY=UPDATE_DRIVE_ANDROID_FILE_ID
    ;;
  *)
    echo "TARGET must be p9, phone, or both. Example: TARGET=p9 $0" >&2
    exit 1
    ;;
esac

if [[ -z "${JAVA_HOME:-}" ]]; then
  JDK_ROOT="$(cd "$WS/.." && pwd)"
  for cand in \
    "$JDK_ROOT/.jdk17/jdk-17.0.20+8/Contents/Home" \
    "$JDK_ROOT/.jdk17"/jdk-17*/Contents/Home \
    "$HOME/Downloads/lukice_pos/.jdk17/jdk-17.0.20+8/Contents/Home" \
    "$HOME/Downloads/lukice_pos/.jdk17"/jdk-17*/Contents/Home; do
    if [[ -x "${cand}/bin/java" ]]; then
      export JAVA_HOME="$cand"
      break
    fi
  done
fi
[[ -n "${JAVA_HOME:-}" ]] && export PATH="$JAVA_HOME/bin:$PATH"

cd "$MERCHANT"
if [[ ! -f .flutter-plugins-dependencies ]]; then
  flutter pub get
fi
python3 "$PACK/pin_kotlin_22.py"
if [[ "$APPS_SCRIPT_URL" == *AKfycbw5h55* || "$APPS_SCRIPT_URL" == *AKfycbxgrs97* ]]; then
  echo "APPS_SCRIPT_URL points at 2.0/4.0 Web App. Use 5.0 AKfycbz9ci8…" >&2
  exit 1
fi

echo "Building merchant ${CHANNEL} ${ABI_PLATFORM} ${BUILD_NAME}+${BUILD_NUMBER}"
# 禁止 --split-per-abi：Flutter 对 armeabi-v7a 做 versionCodeOverride=1000+BUILD_NUMBER，
# 包内/manifest 与文件名差 1000，会污染 next_version_50 扫描（2026-11-16：512611150→512612150）。
flutter build apk --release --target-platform "$ABI_PLATFORM" \
  --build-name="$BUILD_NAME" \
  --build-number="$BUILD_NUMBER" \
  --dart-define=APPS_SCRIPT_URL="$APPS_SCRIPT_URL" \
  --dart-define=RELEASE_LINE=5.0

APK_DIR="$MERCHANT/build/app/outputs/flutter-apk"
SRC=""
for cand in \
  "$APK_DIR/app-release.apk" \
  "$APK_DIR/app-armeabi-v7a-release.apk" \
  "$APK_DIR/app-arm64-v8a-release.apk"; do
  if [[ -f "$cand" ]]; then
    SRC="$cand"
    break
  fi
done
if [[ -z "$SRC" ]]; then
  echo "refuse: no release apk under $APK_DIR (expected app-release.apk)" >&2
  exit 1
fi

AAPT=""
for cand in \
  ${ANDROID_HOME:+"$ANDROID_HOME"/build-tools/*/aapt} \
  /usr/local/share/android-commandlinetools/build-tools/*/aapt \
  "$HOME/Library/Android/sdk/build-tools"/*/aapt \
  "$HOME/Downloads/lukice_pos/.android-sdk/build-tools"/*/aapt; do
  if [[ -x "$cand" ]]; then
    AAPT="$cand"
    break
  fi
done
if [[ -z "$AAPT" ]]; then
  echo "refuse: aapt not found; cannot verify versionCode == BUILD_NUMBER" >&2
  exit 1
fi
AAPT_CODE="$("$AAPT" dump badging "$SRC" | sed -n "s/.*versionCode='\([0-9]*\)'.*/\1/p" | head -1)"
AAPT_NAME="$("$AAPT" dump badging "$SRC" | sed -n "s/.*versionName='\([^']*\)'.*/\1/p" | head -1)"
if [[ "$AAPT_CODE" != "$BUILD_NUMBER" ]]; then
  echo "refuse: aapt versionCode=$AAPT_CODE != BUILD_NUMBER=$BUILD_NUMBER (split-abi drift?)" >&2
  exit 1
fi
if [[ "$AAPT_NAME" != "$BUILD_NAME" ]]; then
  echo "refuse: aapt versionName=$AAPT_NAME != BUILD_NAME=$BUILD_NAME" >&2
  exit 1
fi

NAME="${PREFIX}-${BUILD_NAME}_${BUILD_NUMBER}.apk"
cp -f "$SRC" "$APK_DIR/$NAME"
cp -f "$SRC" "$APK_DIR/${PREFIX}-${BUILD_NUMBER}.apk"
# 成品只放 pack_upload/apk/，不要拷桌面。
mkdir -p "$APK_OUT"
cp -f "$SRC" "$APK_OUT/$NAME"
cp -f "$SRC" "$APK_OUT/${PREFIX}-${BUILD_NUMBER}.apk"

echo "Upload GCS $NAME"
gcloud storage cp "$SRC" "gs://$GCS_BUCKET/$NAME"
GCS_URL="https://storage.googleapis.com/$GCS_BUCKET/$NAME"

echo "Import Drive ($CHANNEL)"
RESULT="$(
  APPS_SCRIPT_URL="$APPS_SCRIPT_URL" GAS_SECRET="$GAS_SECRET" GCS_URL="$GCS_URL" NAME="$NAME" ENV_KEY="$ENV_KEY" node <<'NODE'
const u = process.env.APPS_SCRIPT_URL;
const r = await fetch(u, {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  redirect: 'follow',
  body: JSON.stringify({
    action: 'import50Releases',
    serverSecret: process.env.GAS_SECRET,
    files: [{ url: process.env.GCS_URL, name: process.env.NAME }],
  }),
});
const t = await r.text();
console.log(t);
const j = JSON.parse(t);
if (!j.ok) process.exit(1);
const id = j.data?.saved?.[0]?.fileId || j.data?.release?.driveFileId || '';
if (!id) process.exit(2);
process.stdout.write('\nDRIVE_FILE_ID=' + id + '\n');
NODE
)"
echo "$RESULT"
FILE_ID="$(printf '%s\n' "$RESULT" | sed -n 's/^DRIVE_FILE_ID=//p' | tail -1)"
test -n "$FILE_ID"

ENV_FILE="$WS/server/.env"
if [[ -f "$ENV_FILE" ]]; then
  python3 - <<PY
from pathlib import Path
p = Path("$ENV_FILE")
text = p.read_text()
kv = {"$ENV_KEY": "$FILE_ID"}
lines, seen = [], set()
for line in text.splitlines():
    if "=" in line and not line.strip().startswith("#"):
        k = line.split("=", 1)[0].strip()
        if k in kv:
            lines.append(f"{k}={kv[k]}")
            seen.add(k)
            continue
    lines.append(line)
for k, v in kv.items():
    if k not in seen:
        lines.append(f"{k}={v}")
p.write_text("\\n".join(lines) + "\\n")
print("updated", p, "$ENV_KEY")
PY
fi

mkdir -p "$WS/releases"
echo "DONE"
echo "  apk: $APK_DIR/$NAME"
echo "  keep: $APK_OUT/$NAME"
echo "  drive: https://drive.google.com/file/d/${FILE_ID}/view"
echo "  channel: $CHANNEL  getAppUpdate platform=$CHANNEL"
