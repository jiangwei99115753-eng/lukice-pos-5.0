#!/usr/bin/env bash
# 每次打包自动升级版本：1.0.YYMMDD + Unix分钟 versionCode（单调，防跨年回退）
# 打包前：若已有 release APK，按旧版本号移到 history/ 保留
# 用法：./tool/build_p9.sh
# 产物：release APK（本项目 release 签名 = debug keystore，与 USB/Drive 更新共用）
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if [[ -z "${JAVA_HOME:-}" ]]; then
  for candidate in \
    "$ROOT/.jdk17/jdk-17.0.20+8/Contents/Home" \
    "/Users/jiang/Downloads/lukice_pos/.jdk17/jdk-17.0.20+8/Contents/Home" \
    "$(cd "$ROOT/.." && pwd)/lukice_pos/.jdk17/jdk-17.0.20+8/Contents/Home"
  do
    if [[ -d "$candidate" ]]; then
      export JAVA_HOME="$candidate"
      break
    fi
  done
fi
if [[ -n "${JAVA_HOME:-}" ]]; then
  export PATH="$JAVA_HOME/bin:$PATH"
fi

APK_DIR="build/app/outputs/flutter-apk"
APK_LATEST="$APK_DIR/app-armeabi-v7a-release.apk"
APK_HISTORY_DIR="$APK_DIR/history"

# 在升版本之前归档当前 APK（文件名带旧 version）
if [[ -f "$APK_LATEST" ]]; then
  PREV_VERSION="$(
    python3 - <<'PY'
from pathlib import Path
import re
text = Path("pubspec.yaml").read_text()
m = re.search(r"^version:\s*(\S+)", text, flags=re.M)
print(m.group(1) if m else "unknown")
PY
  )"
  # 版本号里的 + 在文件名中改为 _，避免部分工具把 + 当空格
  PREV_SAFE="${PREV_VERSION//+/_}"
  mkdir -p "$APK_HISTORY_DIR"
  ARCHIVE="$APK_HISTORY_DIR/app-armeabi-v7a-release-${PREV_SAFE}.apk"
  if [[ -f "$ARCHIVE" ]]; then
    ARCHIVE="$APK_HISTORY_DIR/app-armeabi-v7a-release-${PREV_SAFE}-$(date +%H%M%S).apk"
  fi
  mv -f "$APK_LATEST" "$ARCHIVE"
  echo "→ Archived previous APK → $ARCHIVE"
fi

# 4.0 与现网 2.0 隔断：版本名用 4.0.YYMMDD（勿再用 1.0.*）
BUILD_NAME="4.0.$(date +%y%m%d)"
# versionCode：必须单调，且高于历史手工号 40xxxxxx（纯 Unix 分钟约 29xxxxxx 会「假最新 / 无法升级」）
BUILD_NUMBER="$(
  python3 - <<'PY'
from pathlib import Path
import re, time
text = Path("pubspec.yaml").read_text()
m = re.search(r"^version:\s*[^\s+]+\+(\d+)", text, flags=re.M)
prev = int(m.group(1)) if m else 0
unix_min = int(time.time() // 60)
# 41000000：压过旧 400000xx；再与 prev+1 / unix 取最大，保证每次打包递增
floor = 41000000
print(max(unix_min, prev + 1, floor))
PY
)"
APPS_SCRIPT_URL="${APPS_SCRIPT_URL:-https://script.google.com/macros/s/AKfycbw5h55UMep7iccOVU3171uAnvG4sLsZsVV6m4v81X4JwCmljFAYGOJSuQP5aNRB0UJCYA/exec}"

# 同步写入 pubspec，便于源码与安装包版本一致
python3 - <<PY
from pathlib import Path
path = Path("pubspec.yaml")
text = path.read_text()
import re
text2, n = re.subn(
    r"^version:\s*.+$",
    f"version: ${BUILD_NAME}+${BUILD_NUMBER}",
    text,
    count=1,
    flags=re.M,
)
if n != 1:
    raise SystemExit("未能更新 pubspec.yaml 的 version 行")
path.write_text(text2)
print(f"version -> ${BUILD_NAME}+${BUILD_NUMBER}")
PY

# Flutter plugins often pin Kotlin 1.7/1.8 in their own android/build.gradle.
# Release + kotlin-stdlib 2.2 then fails with "metadata 2.2.0, expected 1.8.0".
# Re-pin plugin buildscripts to 2.2.0 (pub-cache; re-applied every build).
python3 - <<'PY'
from pathlib import Path
import json, re
root = Path('.')
plugins_file = root / '.flutter-plugins-dependencies'
if not plugins_file.exists():
    raise SystemExit(0)
android = json.loads(plugins_file.read_text()).get('plugins', {}).get('android', [])
changed = 0
for p in android:
    for name in ('build.gradle', 'build.gradle.kts'):
        f = Path(p['path']) / 'android' / name
        if not f.exists():
            continue
        text = f.read_text()
        orig = text
        def bump(m):
            ver = m.group(2)
            parts = [int(x) for x in re.split(r'[^0-9]+', ver) if x.isdigit()]
            if parts and (parts + [0, 0])[:3] >= [2, 2, 0]:
                return m.group(0)
            return f"{m.group(1)}2.2.0{m.group(3)}"
        text = re.sub(r"(ext\.kotlin_version\s*=\s*['\"])([^'\"]+)(['\"])", bump, text)
        text = re.sub(r"(kotlin_version\s*=\s*['\"])([^'\"]+)(['\"])", bump, text)
        text = re.sub(
            r'(org\.jetbrains\.kotlin:kotlin-gradle-plugin:)([0-9]+\.[0-9]+\.[0-9]+)',
            lambda m: m.group(0)
            if tuple(int(x) for x in m.group(2).split('.')) >= (2, 2, 0)
            else m.group(1) + '2.2.0',
            text,
        )
        if text != orig:
            f.write_text(text)
            changed += 1
            print(f"kotlin pin -> 2.2.0: {f}")
print(f"plugin kotlin pins updated: {changed}")
PY

# release：与 Drive 在线更新同一产物；android/app/build.gradle 中 release 使用 debug 签名
flutter build apk --release --split-per-abi --target-platform android-arm \
  --build-name="$BUILD_NAME" \
  --build-number="$BUILD_NUMBER" \
  --dart-define=APPS_SCRIPT_URL="$APPS_SCRIPT_URL"

# Drive 友好别名（同目录；构建主路径仍是 app-armeabi-v7a-release.apk）
DRIVE_ALIAS="$APK_DIR/lukice_pos-p9-4.0-latest.apk"
# 带 versionCode：丢进 Drive 更新文件夹即可自动识别，无需改 AdminConfig
DRIVE_CODED="$APK_DIR/lukice_pos-p9-4.0-${BUILD_NUMBER}.apk"
DRIVE_NAMED="$APK_DIR/lukice_pos-p9-4.0-${BUILD_NAME}_${BUILD_NUMBER}.apk"
cp -f "$APK_LATEST" "$DRIVE_ALIAS"
cp -f "$APK_LATEST" "$DRIVE_CODED"
cp -f "$APK_LATEST" "$DRIVE_NAMED"

echo "✓ Built P9 APK  version ${BUILD_NAME}+${BUILD_NUMBER}"
echo "  latest : $APK_LATEST"
echo "  Drive  : $DRIVE_ALIAS  （可选覆盖 latest）"
echo "  Auto   : $DRIVE_CODED  ← 推荐丢进 LukicePOS-Releases-p9-4.0（勿进 …-Releases-2.0 / …-5.0）"
echo "  Named  : $DRIVE_NAMED"
echo "  history: $APK_HISTORY_DIR/"
echo "  隔离：仅 *-4.0-*；见 docs/RELEASE_ISOLATION.md"
