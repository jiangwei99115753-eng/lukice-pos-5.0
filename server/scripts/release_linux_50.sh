#!/usr/bin/env bash
# 5.0 商户 Linux：在 Ubuntu 上从 app_60 打 zip → GCS → import50 → 安装 + 可选 U 盘。
#
#   bash apps_script_5.0/server/scripts/release_linux_50.sh
#   UBUNTU_HOST=sucre@192.168.1.12 USB_COPY=1 bash ...
set -euo pipefail

WS="$(cd "$(dirname "$0")/../.." && pwd)"
MERCHANT="$WS/app_60"
TRACKER="$WS/releases/merchant.version"
APPS_SCRIPT_URL="${APPS_SCRIPT_URL:-https://script.google.com/macros/s/AKfycbz9ci8uxhIqsiHGTw4wUPlwhOANDeQufcVn-owieUBYCE-7LQuLRNQIbh1jq6HIRkwtuA/exec}"
GAS_SECRET="${GAS_SERVER_SHARED_SECRET:-a42b2cc5716be6ad4ae839d5988f6ee56c8d7a6d65b3ad6c}"
GCS_BUCKET="${GCS_BUCKET:-lukice-pos-releases-5-0}"
UBUNTU_HOST="${UBUNTU_HOST:-sucre@192.168.1.13}"
USB_COPY="${USB_COPY:-1}"
REMOTE_DIR="${REMOTE_DIR:-/home/sucre/lukice_pos_5}"

if [[ -z "${BUILD_NAME:-}" || -z "${BUILD_NUMBER:-}" ]]; then
  read -r BUILD_NAME BUILD_NUMBER < <(python3 "$WS/server/scripts/next_version_50.py" "$TRACKER" --write)
fi

echo "Sync app_60 → Ubuntu $REMOTE_DIR"
rsync -az --delete \
  --exclude build/ --exclude .dart_tool/ --exclude .git/ --exclude .venv_img/ \
  "$MERCHANT/" "$UBUNTU_HOST:$REMOTE_DIR/"

ssh -o ConnectTimeout=20 "$UBUNTU_HOST" "bash -s" <<REMOTE
set -euo pipefail
source "\$HOME/lukice_env.sh"
cd "$REMOTE_DIR"
python3 - <<PY
from pathlib import Path
import re
p = Path('pubspec.yaml')
t = p.read_text()
t2, n = re.subn(r'^version:\\s*.+\$', 'version: ${BUILD_NAME}+${BUILD_NUMBER}', t, count=1, flags=re.M)
if n != 1:
    raise SystemExit('pubspec version update failed')
p.write_text(t2)
print('version:', [l for l in t2.splitlines() if l.startswith('version:')][0])
PY
bash tool/build_linux_release.sh
bash p9/rebuild_lukice_5.sh
REMOTE

NAME="lukice_pos-linux-5.0-${BUILD_NAME}_${BUILD_NUMBER}.zip"
REMOTE_ZIP="$REMOTE_DIR/build/linux/x64/release/$NAME"
LOCAL_DIR="$WS/releases/linux"
mkdir -p "$LOCAL_DIR"
scp -o ConnectTimeout=30 "$UBUNTU_HOST:$REMOTE_ZIP" "$LOCAL_DIR/"
cp -f "$LOCAL_DIR/$NAME" "$LOCAL_DIR/lukice_pos-linux-5.0-${BUILD_NUMBER}.zip"

echo "Upload GCS $NAME"
gcloud storage cp "$LOCAL_DIR/$NAME" "gs://$GCS_BUCKET/$NAME"
GCS_URL="https://storage.googleapis.com/$GCS_BUCKET/$NAME"

echo "Import Drive (linux)"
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
  bash "$WS/server/scripts/usb_merchant_50.sh" copy-linux "$LOCAL_DIR/$NAME"
fi

echo "DONE linux ${BUILD_NAME}+${BUILD_NUMBER}"
