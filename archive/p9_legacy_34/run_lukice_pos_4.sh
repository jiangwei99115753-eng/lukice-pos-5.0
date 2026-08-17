#!/bin/bash
# Lukice POS 4.0 (settlement test build) launcher for the Ubuntu test machine.
# Runs from its own bundle/database so the 2.0 install stays untouched.
source "$HOME/lukice_env.sh" 2>/dev/null || true

export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=$XDG_RUNTIME_DIR/bus}"

# The test machine logs in through GNOME/Wayland; the X11 path has no usable
# Xauthority when launched over SSH, so prefer the Wayland socket when present.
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

BUNDLE="$HOME/lukice_pos_4/build/linux/x64/release/bundle"
# Fallback if only a debug build exists (legacy).
if [[ ! -x "$BUNDLE/lukice_pos_4" ]]; then
  BUNDLE="$HOME/lukice_pos_4/build/linux/x64/debug/bundle"
fi
export LD_LIBRARY_PATH="$BUNDLE/lib:${LD_LIBRARY_PATH:-}"
cd "$BUNDLE" || exit 1

if getent group lp | grep -q "$(id -un)"; then
  exec sg lp -c "cd \"$BUNDLE\" && env ${DISPLAY:+DISPLAY=\"$DISPLAY\"} ${XAUTHORITY:+XAUTHORITY=\"$XAUTHORITY\"} ${WAYLAND_DISPLAY:+WAYLAND_DISPLAY=\"$WAYLAND_DISPLAY\"} ${GDK_BACKEND:+GDK_BACKEND=\"$GDK_BACKEND\"} XDG_RUNTIME_DIR=\"$XDG_RUNTIME_DIR\" DBUS_SESSION_BUS_ADDRESS=\"$DBUS_SESSION_BUS_ADDRESS\" LD_LIBRARY_PATH=\"$LD_LIBRARY_PATH\" ./lukice_pos_4"
fi
exec ./lukice_pos_4
