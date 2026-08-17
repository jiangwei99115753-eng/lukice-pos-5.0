#!/usr/bin/env bash
# Ensure `adb` is available. Downloads Google platform-tools into p9/.cache if needed.
# Safe to source or execute. Sets ADB to absolute path when using local cache.
set -euo pipefail

P9_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CACHE_DIR="${P9_DIR}/.cache"
PT_DIR="${CACHE_DIR}/platform-tools"

_detect_os() {
  case "$(uname -s)" in
    Darwin) echo "darwin" ;;
    Linux) echo "linux" ;;
    *) echo "unsupported" ;;
  esac
}

_find_system_adb() {
  if command -v adb >/dev/null 2>&1; then
    command -v adb
    return 0
  fi
  # Common Homebrew path
  if [[ -x /opt/homebrew/bin/adb ]]; then
    echo /opt/homebrew/bin/adb
    return 0
  fi
  if [[ -x /usr/local/bin/adb ]]; then
    echo /usr/local/bin/adb
    return 0
  fi
  return 1
}

ensure_adb() {
  local existing
  if existing="$(_find_system_adb)"; then
    export ADB="$existing"
    export PATH="$(dirname "$ADB"):$PATH"
    echo "→ adb: $ADB ($("$ADB" version 2>/dev/null | head -1))"
    return 0
  fi

  if [[ -x "${PT_DIR}/adb" ]]; then
    export ADB="${PT_DIR}/adb"
    export PATH="${PT_DIR}:$PATH"
    echo "→ adb: $ADB (local cache)"
    return 0
  fi

  local os
  os="$(_detect_os)"
  if [[ "$os" == "unsupported" ]]; then
    echo "✗ 不支持的系统，请手动安装 Android platform-tools（adb）。" >&2
    exit 1
  fi

  local zip_url="https://dl.google.com/android/repository/platform-tools-latest-${os}.zip"
  local zip_path="${CACHE_DIR}/platform-tools-${os}.zip"

  echo "→ 未找到 adb，正在下载 Google platform-tools（${os}）…"
  mkdir -p "$CACHE_DIR"
  if command -v curl >/dev/null 2>&1; then
    curl -fL --retry 5 --retry-delay 2 -o "$zip_path" "$zip_url"
  elif command -v wget >/dev/null 2>&1; then
    wget -O "$zip_path" "$zip_url"
  else
    echo "✗ 需要 curl 或 wget 以下载 adb。" >&2
    exit 1
  fi

  rm -rf "$PT_DIR"
  if command -v unzip >/dev/null 2>&1; then
    unzip -q "$zip_path" -d "$CACHE_DIR"
  else
    python3 - <<PY
import zipfile
zipfile.ZipFile("${zip_path}").extractall("${CACHE_DIR}")
PY
  fi

  if [[ ! -x "${PT_DIR}/adb" ]]; then
    echo "✗ 下载/解压 platform-tools 失败。" >&2
    exit 1
  fi

  export ADB="${PT_DIR}/adb"
  export PATH="${PT_DIR}:$PATH"
  echo "→ adb 已安装到: $ADB"
  "$ADB" version | head -1
}

# If executed directly:
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  ensure_adb
fi
