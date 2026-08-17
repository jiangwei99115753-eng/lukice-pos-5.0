#!/usr/bin/env bash
# Upload api22 APK to GCS + import50 (5.0 Drive folder).
set -euo pipefail

WS="$(cd "$(dirname "$0")/../.." && pwd)"
APPS_SCRIPT_URL="${APPS_SCRIPT_URL:-https://script.google.com/macros/s/AKfycbz9ci8uxhIqsiHGTw4wUPlwhOANDeQufcVn-owieUBYCE-7LQuLRNQIbh1jq6HIRkwtuA/exec}"
GAS_SECRET="${GAS_SERVER_SHARED_SECRET:-a42b2cc5716be6ad4ae839d5988f6ee56c8d7a6d65b3ad6c}"
GCS_BUCKET="${GCS_BUCKET:-lukice-pos-releases-5-0}"
USB_COPY="${USB_COPY:-1}"

if [[ -z "${BUILD_NAME:-}" || -z "${BUILD_NUMBER:-}" ]]; then
  read -r BUILD_NAME BUILD_NUMBER < <(python3 "$WS/server/scripts/next_version_50.py" "$WS/releases/api22.version" --write)
fi
bash "$WS/app_60/tool/build_api22_apk.sh"

APK_DIR="$WS/releases/api22"
NAME="lukice_pos-api22-5.0-${BUILD_NAME}_${BUILD_NUMBER}.apk"
SRC="$APK_DIR/lukice_pos-api22-5.0-${BUILD_NUMBER}.apk"
test -f "$SRC"

echo "Upload GCS $NAME"
gcloud storage cp "$SRC" "gs://$GCS_BUCKET/$NAME"
GCS_URL="https://storage.googleapis.com/$GCS_BUCKET/$NAME"

echo "Import Drive (api22)"
RESULT="$(
  APPS_SCRIPT_URL="$APPS_SCRIPT_URL" GAS_SECRET="$GAS_SECRET" GCS_URL="$GCS_URL" NAME="$NAME" node <<'NODE'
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

if [[ "$USB_COPY" == "1" ]]; then
  bash "$WS/server/scripts/usb_merchant_50.sh" copy-file "$SRC" 2>/dev/null || \
    scp -o ConnectTimeout=30 "$SRC" "${UBUNTU_HOST:-sucre@192.168.1.13}:/media/sucre/Ventoy/APK/" || true
fi

echo "DONE api22 ${BUILD_NAME}+${BUILD_NUMBER}"
