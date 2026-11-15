#!/usr/bin/env bash
# U 盘 / 本机：Lukice POS 5.0 Ubuntu 一键安装（从 zip，无需 Flutter）
#
# 用法（Ubuntu 终端）：
#   bash /media/$USER/Ventoy/APK/install_ubuntu_pos_5.sh
#   bash install_ubuntu_pos_5.sh /path/to/lukice_pos-linux-5.0-*.zip
#
# 行为：找最新 5.0 linux zip → 解压到 ~/lukice_pos_5/.../bundle → 桌面快捷方式 → 启动
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_ROOT="${LUKICE5_INSTALL_ROOT:-$HOME/lukice_pos_5/build/linux/x64/release}"
BUNDLE="$INSTALL_ROOT/bundle"
RUNNER="$HOME/run_lukice_pos_5.sh"
LOG="/tmp/lukice5.log"
ZIP_ARG="${1:-}"

echo "══════════════════════════════════════════"
echo " Lukice POS 5.0 — Ubuntu 一键安装"
echo "══════════════════════════════════════════"

mount_ventoy() {
  if mountpoint -q /media/"$USER"/Ventoy 2>/dev/null; then
    return 0
  fi
  local part
  part="$(lsblk -pn -o NAME,LABEL 2>/dev/null | awk '$2=="Ventoy"{print $1; exit}')"
  if [[ -n "$part" ]]; then
    udisksctl mount -b "$part" 2>/dev/null || sudo mount -t exfat "$part" "/media/$USER/Ventoy" 2>/dev/null || true
  fi
}

find_linux_zip() {
  local d zip
  if [[ -n "$ZIP_ARG" && -f "$ZIP_ARG" ]]; then
    echo "$ZIP_ARG"
    return 0
  fi
  for d in \
    "$SCRIPT_DIR" \
    "/media/$USER/Ventoy/APK" \
    /media/*/Ventoy/APK \
    "$HOME/Downloads"
  do
    [[ -d "$d" ]] || continue
    zip="$(ls -1 "$d"/lukice_pos-linux-5.0-*.zip 2>/dev/null | sort -V | tail -1 || true)"
    if [[ -n "$zip" && -f "$zip" ]]; then
      echo "$zip"
      return 0
    fi
  done
  return 1
}

verify_zip() {
  local zip="$1" tmp so
  tmp="$(mktemp -d)"
  unzip -q "$zip" "bundle/lib/libapp.so" -d "$tmp"
  so="$tmp/bundle/lib/libapp.so"
  # pipefail + grep -q 会对 strings 触发 SIGPIPE(141)，勿用 strings | grep -q
  if ! grep -qF 'Lukice POS 5.0' < <(strings "$so"); then
    rm -rf "$tmp"
    return 1
  fi
  if ! grep -qF 'AKfycbz9ci8' < <(strings "$so"); then
    rm -rf "$tmp"
    return 1
  fi
  if ! grep -qF 'bundle/lukice_pos_5' < <(unzip -l "$zip"); then
    rm -rf "$tmp"
    return 1
  fi
  rm -rf "$tmp"
  return 0
}

mount_ventoy || true

echo "→ 查找 Linux 5.0 安装包…"
if ! ZIP="$(find_linux_zip)"; then
  echo "✗ 未找到 lukice_pos-linux-5.0-*.zip" >&2
  echo "  请确认 U 盘已插入，或：$0 /path/to/zip" >&2
  exit 1
fi
echo "  包: $ZIP ($(du -h "$ZIP" | awk '{print $1}'))"

if ! verify_zip "$ZIP"; then
  echo "✗ 安装包不是 5.0 商户版（缺少 Lukice POS 5.0 / 5.0 Web App）" >&2
  echo "  请换 U 盘里正确的 lukice_pos-linux-5.0-*.zip" >&2
  exit 1
fi

echo "→ 停止旧版 Lukice POS…"
pkill -f '/lukice_pos_5$' 2>/dev/null || true
pkill -f 'bundle/lukice_pos_5' 2>/dev/null || true
pkill -f '/lukice_pos_4$' 2>/dev/null || true
sleep 1

echo "→ 解压到 $BUNDLE …"
rm -rf "$BUNDLE"
mkdir -p "$INSTALL_ROOT"
unzip -q -o "$ZIP" -d "$INSTALL_ROOT"
chmod +x "$BUNDLE/lukice_pos_5"

if [[ ! -x "$BUNDLE/lukice_pos_5" ]]; then
  echo "✗ 解压后缺少可执行文件: $BUNDLE/lukice_pos_5" >&2
  exit 1
fi

VERSION_JSON="$BUNDLE/data/flutter_assets/version.json"
if [[ -f "$VERSION_JSON" ]]; then
  echo "→ 版本: $(tr -d '\n' < "$VERSION_JSON")"
fi

echo "→ 写入启动脚本 $RUNNER"
cat > "$RUNNER" <<'EOS'
#!/usr/bin/env bash
source "$HOME/lukice_env.sh" 2>/dev/null || true

export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=$XDG_RUNTIME_DIR/bus}"

if [[ -S "$XDG_RUNTIME_DIR/wayland-0" ]]; then
  export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-0}"
  export XDG_SESSION_TYPE=wayland
  export GDK_BACKEND=wayland
  unset DISPLAY
else
  export DISPLAY="${DISPLAY:-:0}"
  export GDK_BACKEND=x11
  if [[ -f "$XDG_RUNTIME_DIR/gdm/Xauthority" ]]; then
    export XAUTHORITY="$XDG_RUNTIME_DIR/gdm/Xauthority"
  elif [[ -f "$HOME/.Xauthority" ]]; then
    export XAUTHORITY="$HOME/.Xauthority"
  fi
fi

BUNDLE="$HOME/lukice_pos_5/build/linux/x64/release/bundle"
export LD_LIBRARY_PATH="$BUNDLE/lib:${LD_LIBRARY_PATH:-}"
cd "$BUNDLE" || exit 1

run_app() {
  exec ./lukice_pos_5
}

if getent group lp | grep -q "$(id -un)"; then
  exec sg lp -c "cd \"$BUNDLE\" && env ${DISPLAY:+DISPLAY=\"$DISPLAY\"} ${XAUTHORITY:+XAUTHORITY=\"$XAUTHORITY\"} ${WAYLAND_DISPLAY:+WAYLAND_DISPLAY=\"$WAYLAND_DISPLAY\"} ${GDK_BACKEND:+GDK_BACKEND=\"$GDK_BACKEND\"} XDG_RUNTIME_DIR=\"$XDG_RUNTIME_DIR\" DBUS_SESSION_BUS_ADDRESS=\"$DBUS_SESSION_BUS_ADDRESS\" LD_LIBRARY_PATH=\"$LD_LIBRARY_PATH\" ./lukice_pos_5"
fi
run_app
EOS
chmod +x "$RUNNER"

ICON="$BUNDLE/data/flutter_assets/assets/brand/app_icon.png"
DESKTOP_DIR="$HOME/.local/share/applications"
mkdir -p "$DESKTOP_DIR" "$HOME/Desktop"

write_desktop() {
  local path="$1"
  cat > "$path" <<EOF
[Desktop Entry]
Type=Application
Name=Lukice POS 5.0
Comment=Lukice POS 5.0 商户版
Exec=$RUNNER
Icon=$ICON
Terminal=false
Categories=Office;
StartupNotify=true
StartupWMClass=com.lukice.pos.v4
EOF
  chmod +x "$path" 2>/dev/null || true
}

echo "→ 创建桌面快捷方式…"
rm -f "$DESKTOP_DIR/LukicePOS5.desktop" \
  "$HOME/Desktop/LukicePOS5.desktop" \
  "$HOME/Desktop/Lukice POS 5.0.desktop"
write_desktop "$DESKTOP_DIR/lukice-pos-5.desktop"
write_desktop "$HOME/Desktop/Lukice-POS-5.desktop"
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$DESKTOP_DIR" 2>/dev/null || true
fi

echo "→ 启动 Lukice POS 5.0…"
nohup setsid "$RUNNER" >"$LOG" 2>&1 < /dev/null &
sleep 3
if pgrep -af lukice_pos_5 >/dev/null; then
  pgrep -af lukice_pos_5 | head -3
  echo "══════════════════════════════════════════"
  echo " ✓ 安装完成，Lukice POS 5.0 已启动"
  echo "   日志: $LOG"
  echo "   再次启动: $RUNNER"
  echo "   或双击桌面「Lukice POS 5.0」"
  echo "══════════════════════════════════════════"
else
  echo "⚠ 进程未检测到，请在本机图形界面终端运行:" >&2
  echo "   $RUNNER" >&2
  echo "   日志: $LOG" >&2
  tail -20 "$LOG" 2>/dev/null || true
  exit 2
fi
