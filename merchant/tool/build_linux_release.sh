#!/usr/bin/env bash
# Build 5.0 merchant Linux release bundle on Ubuntu and zip for Drive OTA.
#
# Run ON the Ubuntu test machine (has Flutter + lukice_env):
#   bash ~/lukice_pos_5/tool/build_linux_release.sh
#
# Output (under ~/lukice_pos_5/build/linux/x64/release/):
#   lukice_pos-linux-5.0-{versionCode}.zip
#   lukice_pos-linux-5.0-{versionName}_{versionCode}.zip
#
# Upload to LukicePOS-Releases-5.0 only (not …-p9-4.0 / …-2.0).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
if [[ -f "$HOME/lukice_env.sh" ]]; then
  # shellcheck disable=SC1090
  source "$HOME/lukice_env.sh"
fi

cd "$ROOT"

PUBSPEC="$ROOT/pubspec.yaml"
VERSION_LINE="$(grep -E '^version:' "$PUBSPEC" | head -1 | sed 's/^version:[[:space:]]*//')"
VERSION_NAME="${VERSION_LINE%%+*}"
VERSION_CODE="${VERSION_LINE##*+}"
VERSION_NAME_SAFE="${VERSION_NAME//+/_}"

APPS_SCRIPT_URL="${APPS_SCRIPT_URL:-https://script.google.com/macros/s/AKfycbz9ci8uxhIqsiHGTw4wUPlwhOANDeQufcVn-owieUBYCE-7LQuLRNQIbh1jq6HIRkwtuA/exec}"
if [[ "$APPS_SCRIPT_URL" == *AKfycbw5h55* || "$APPS_SCRIPT_URL" == *AKfycbxgrs97* ]]; then
  echo "APPS_SCRIPT_URL points at 2.0/4.0 Web App. Use 5.0 AKfycbz9ci8…" >&2
  exit 1
fi

echo "Building Linux release ${VERSION_NAME}+${VERSION_CODE} …"
flutter build linux --release \
  --dart-define=APPS_SCRIPT_URL="$APPS_SCRIPT_URL" \
  --dart-define=LINUX_BINARY_NAME=lukice_pos_5

OUT_DIR="$ROOT/build/linux/x64/release"
BUNDLE="$OUT_DIR/bundle"
if [[ ! -x "$BUNDLE/lukice_pos_5" ]]; then
  echo "ERROR: missing $BUNDLE/lukice_pos_5" >&2
  exit 1
fi

CODED="$OUT_DIR/lukice_pos-linux-5.0-${VERSION_CODE}.zip"
NAMED="$OUT_DIR/lukice_pos-linux-5.0-${VERSION_NAME_SAFE}_${VERSION_CODE}.zip"

rm -f "$CODED" "$NAMED"
(
  cd "$OUT_DIR"
  zip -qr "$(basename "$CODED")" bundle
)
cp -f "$CODED" "$NAMED"

echo "BUILD_DONE"
echo "  $CODED"
echo "  $NAMED"
echo "Upload either file to Drive folder LukicePOS-Releases-5.0 only (not …-p9-4.0 / …-2.0)."
