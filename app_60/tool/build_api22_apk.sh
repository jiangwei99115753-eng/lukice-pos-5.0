#!/usr/bin/env bash
# Build SUNMI V1 / api22 merchant APK (5.0 line, v1 versionCode track).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WS="$(cd "$ROOT/.." && pwd)"
APPS_SCRIPT_URL="${APPS_SCRIPT_URL:-https://script.google.com/macros/s/AKfycbz9ci8uxhIqsiHGTw4wUPlwhOANDeQufcVn-owieUBYCE-7LQuLRNQIbh1jq6HIRkwtuA/exec}"
BUILD_GRADLE="$ROOT/android/app/build.gradle"
MANIFEST="$ROOT/android/app/src/main/AndroidManifest.xml"
OUT_DIR="$WS/releases/api22"

restore_gradle() {
  python3 - <<PY || true
from pathlib import Path
bg = Path("$BUILD_GRADLE")
text = bg.read_text()
text = text.replace('applicationId = "com.lukice.pos.v4.api22"', 'applicationId = "com.lukice.pos.v4"')
bg.write_text(text)
PY
}
trap restore_gradle EXIT

if [[ -n "${BUILD_NAME:-}" && -n "${BUILD_NUMBER:-}" ]]; then
  VN="$BUILD_NAME"
  VC="$BUILD_NUMBER"
else
  read -r VN VC < <(python3 "$WS/server/scripts/next_version_50.py" "$WS/releases/api22.version" --write)
fi

if [[ -z "${JAVA_HOME:-}" ]]; then
  MERCHANT_PARENT="$(cd "$ROOT/../.." && pwd)"
  for cand in \
    "$MERCHANT_PARENT/.jdk17/jdk-17.0.20+8/Contents/Home" \
    "$MERCHANT_PARENT/.jdk17"/jdk-17*/Contents/Home; do
    if [[ -x "${cand}/bin/java" ]]; then
      export JAVA_HOME="$cand"
      break
    fi
  done
fi
[[ -n "${JAVA_HOME:-}" ]] && export PATH="$JAVA_HOME/bin:$PATH"

cd "$ROOT"
python3 "$WS/server/scripts/pin_kotlin_22.py"

python3 - <<PY
from pathlib import Path
import re
p = Path("$ROOT/pubspec.yaml")
t = p.read_text()
t2, n = re.subn(r'^version:\\s*.+\$', 'version: ${VN}+${VC}', t, count=1, flags=re.M)
if n != 1:
    raise SystemExit('pubspec version update failed')
p.write_text(t2)

bg = Path("$BUILD_GRADLE")
text = bg.read_text()
text = text.replace('applicationId = "com.lukice.pos.v4"', 'applicationId = "com.lukice.pos.v4.api22"')
bg.write_text(text)
PY

flutter build apk --release --target-platform android-arm \
  --build-name="$VN" \
  --build-number="$VC" \
  --dart-define=APPS_SCRIPT_URL="$APPS_SCRIPT_URL" \
  --dart-define=RELEASE_LINE=5.0

python3 - <<PY
from pathlib import Path
bg = Path("$BUILD_GRADLE")
text = bg.read_text()
text = text.replace('applicationId = "com.lukice.pos.v4.api22"', 'applicationId = "com.lukice.pos.v4"')
bg.write_text(text)
PY

SRC="$ROOT/build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk"
if [[ ! -f "$SRC" ]]; then
  SRC="$ROOT/build/app/outputs/flutter-apk/app-release.apk"
fi
test -f "$SRC"
mkdir -p "$OUT_DIR"
SHORT="$OUT_DIR/lukice_pos-api22-5.0-${VC}.apk"
LONG="$OUT_DIR/lukice_pos-api22-5.0-${VN}_${VC}.apk"
cp -f "$SRC" "$SHORT"
cp -f "$SRC" "$LONG"
echo "BUILD_DONE"
echo "  $SHORT"
echo "  $LONG"
