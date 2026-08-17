#!/bin/bash
# Mirror Ubuntu Desktop/11111 → Mac Desktop/產品圖片 (near real-time).
# Source of truth: Ubuntu. Local deletes that still exist on Ubuntu will come back.
set -euo pipefail

REMOTE_HOST="${SYNC_UBUNTU_HOST:-ubuntu}"
REMOTE_DIR="${SYNC_UBUNTU_DIR:-Desktop/11111/}"
LOCAL_DIR="${SYNC_PRODUCT_IMAGES_DIR:-$HOME/Desktop/產品圖片}"
LOG_DIR="${HOME}/Library/Logs"
LOG_FILE="${LOG_DIR}/sync_ubuntu_product_images.log"
INTERVAL_SEC="${SYNC_INTERVAL_SEC:-3}"

mkdir -p "$LOCAL_DIR" "$LOG_DIR"

log() {
  echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >>"$LOG_FILE"
}

sync_once() {
  local lock="${HOME}/.local/state/lukice_product_images/LOCK_MAC_SOURCE"
  if [[ -f "$lock" ]]; then
    # Mac compress/upload pipeline holds the lock — do not pull from Ubuntu.
    return 0
  fi
  # Quiet when nothing changed; --delete keeps Mac as a mirror of Ubuntu.
  if rsync -az --delete \
    -e "ssh -o BatchMode=yes -o ConnectTimeout=10" \
    "${REMOTE_HOST}:${REMOTE_DIR}" \
    "${LOCAL_DIR}/" >>"$LOG_FILE" 2>&1; then
    return 0
  fi
  log "rsync failed (exit $?)"
  return 1
}

# One-shot mode (for manual / launchd StartInterval)
if [[ "${1:-}" == "--once" ]]; then
  sync_once
  exit $?
fi

log "watcher started → ${LOCAL_DIR} (every ${INTERVAL_SEC}s)"
while true; do
  sync_once || true
  sleep "$INTERVAL_SEC"
done
