#!/usr/bin/env bash
# Build phone Android (arm64) release APK for Drive OTA.
#
# Output (under build/app/outputs/flutter-apk/):
#   lukice_pos-android-4.0-{versionCode}.apk
#   lukice_pos-android-4.0-{versionName}_{versionCode}.apk
#   lukice_pos-android-4.0-latest.apk
#
# Drop into the same Drive folder as P9 / Linux updates.
# App getAppUpdate(platform=android) picks the highest versionCode.
#
# P9 still uses: ./tool/build_p9.sh  → lukice_pos-p9-4.0-*.apk (armeabi-v7a)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

# Flutter plugins often ship Kotlin 1.7/1.8; without pin → "metadata 2.2.0, expected 1.8.0".
# Prefer shared pin script; fall back to sibling 4.0 tree path.
PIN_KOTLIN=""
for cand in \
  "$ROOT/../server/scripts/pin_kotlin_22.py" \
  "$ROOT/../../server/scripts/pin_kotlin_22.py"; do
  if [[ -f "$cand" ]]; then PIN_KOTLIN="$cand"; break; fi
done
if [[ -n "$PIN_KOTLIN" ]]; then
  python3 "$PIN_KOTLIN"
else
  echo "WARN: missing pin_kotlin_22.py — release may fail on Kotlin metadata" >&2
fi

# Prefer project-local JDK 17 if present (Mac portable).
if [[ -z "${JAVA_HOME:-}" ]]; then
  for cand in \
    "$ROOT/.jdk17"/jdk-17*/Contents/Home \
    "$ROOT/.jdk17"/jdk-17* \
    "$HOME/Desktop/lukice_pos/.jdk17"/jdk-17*/Contents/Home; do
    if [[ -x "${cand}/bin/java" ]]; then
      export JAVA_HOME="$cand"
      break
    fi
  done
fi
if [[ -n "${JAVA_HOME:-}" ]]; then
  export PATH="$JAVA_HOME/bin:$PATH"
fi

PUBSPEC="$ROOT/pubspec.yaml"
VERSION_LINE="$(grep -E '^version:' "$PUBSPEC" | head -1 | sed 's/^version:[[:space:]]*//')"
VERSION_NAME="${VERSION_LINE%%+*}"
VERSION_CODE="${VERSION_LINE##*+}"
VERSION_NAME_SAFE="${VERSION_NAME//+/_}"

APPS_SCRIPT_URL="${APPS_SCRIPT_URL:-https://script.google.com/macros/s/AKfycbw5h55UMep7iccOVU3171uAnvG4sLsZsVV6m4v81X4JwCmljFAYGOJSuQP5aNRB0UJCYA/exec}"

echo "Building Android phone (arm64) ${VERSION_NAME}+${VERSION_CODE} …"
flutter build apk --release --split-per-abi --target-platform android-arm64 \
  --dart-define=APPS_SCRIPT_URL="$APPS_SCRIPT_URL"

APK_DIR="$ROOT/build/app/outputs/flutter-apk"
SRC="$APK_DIR/app-arm64-v8a-release.apk"
if [[ ! -f "$SRC" ]]; then
  echo "ERROR: missing $SRC" >&2
  exit 1
fi

CODED="$APK_DIR/lukice_pos-android-4.0-${VERSION_CODE}.apk"
NAMED="$APK_DIR/lukice_pos-android-4.0-${VERSION_NAME_SAFE}_${VERSION_CODE}.apk"
LATEST="$APK_DIR/lukice_pos-android-4.0-latest.apk"

cp -f "$SRC" "$CODED"
cp -f "$SRC" "$NAMED"
cp -f "$SRC" "$LATEST"

# Also copy friendly names to Desktop for easy transfer.
cp -f "$CODED" "$HOME/Desktop/lukice_pos-android-4.0-${VERSION_CODE}.apk"
cp -f "$LATEST" "$HOME/Desktop/lukice_pos-android-4.0-latest.apk"

echo "BUILD_DONE"
echo "  $CODED"
echo "  $NAMED"
echo "  Desktop: ~/Desktop/lukice_pos-android-4.0-${VERSION_CODE}.apk"
echo "Upload to Drive folder LukicePOS-Releases-p9-4.0 only (not …-2.0 / …-5.0)."
echo "Isolation: docs/RELEASE_ISOLATION.md"
