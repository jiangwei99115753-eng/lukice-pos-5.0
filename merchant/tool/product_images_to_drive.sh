#!/usr/bin/env bash
# Watch Mac Desktop/產品圖片:
#   1) lock (pause Ubuntu→Mac pull)
#   2) compress oversized / non-jpg
#   3) push Mac → Ubuntu Desktop/11111
#   4) upload changed *.jpg to Drive
#   5) unlock
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
COMPRESS="${COMPRESS_SCRIPT:-$ROOT/compress_drive_images.sh}"
UPLOAD_PY="${UPLOAD_SCRIPT:-$ROOT/upload_product_images_to_drive.py}"
if [[ ! -x "$COMPRESS" && -x "$HOME/bin/compress_drive_images.sh" ]]; then
  COMPRESS="$HOME/bin/compress_drive_images.sh"
fi
if [[ ! -f "$UPLOAD_PY" && -f "$HOME/bin/upload_product_images_to_drive.py" ]]; then
  UPLOAD_PY="$HOME/bin/upload_product_images_to_drive.py"
fi

LOCAL_DIR="${PRODUCT_IMAGES_DIR:-$HOME/Desktop/產品圖片}"
REMOTE_HOST="${SYNC_UBUNTU_HOST:-ubuntu}"
REMOTE_DIR="${SYNC_UBUNTU_DIR:-Desktop/11111/}"
INTERVAL_SEC="${PRODUCT_IMAGES_INTERVAL_SEC:-15}"
LOG_DIR="${HOME}/Library/Logs"
LOG_FILE="${LOG_DIR}/product_images_to_drive.log"
STATE_DIR="${HOME}/.local/state/lukice_product_images"
SNAP_FILE="${STATE_DIR}/dir.snapshot"
LOCK_FILE="${STATE_DIR}/LOCK_MAC_SOURCE"
RUN_LOCK_DIR="${STATE_DIR}/RUN.lockdir"

mkdir -p "$LOCAL_DIR" "$LOG_DIR" "$STATE_DIR"

log() {
  echo "$(date '+%Y-%m-%d %H:%M:%S') $*" | tee -a "$LOG_FILE"
}

dir_snapshot() {
  if [[ ! -d "$LOCAL_DIR" ]]; then
    echo ""
    return
  fi
  (
    cd "$LOCAL_DIR"
    shopt -s nullglob
    for f in *.*; do
      [[ -f "$f" ]] || continue
      [[ "$f" == .* ]] && continue
      printf '%s|%s|%s\n' "$f" "$(stat -f%z "$f")" "$(stat -f%m "$f")"
    done | sort
  )
}

push_to_ubuntu() {
  rsync -az --delete --exclude '.*' \
    -e "ssh -o BatchMode=yes -o ConnectTimeout=10" \
    "$LOCAL_DIR/" \
    "${REMOTE_HOST}:${REMOTE_DIR}" >>"$LOG_FILE" 2>&1
}

acquire_mac_source_lock() {
  echo "$$ $(date -u +%Y-%m-%dT%H:%M:%SZ)" >"$LOCK_FILE"
}

release_mac_source_lock() {
  rm -f "$LOCK_FILE"
}

try_acquire_run_lock() {
  if mkdir "$RUN_LOCK_DIR" 2>/dev/null; then
    return 0
  fi
  if [[ -d "$RUN_LOCK_DIR" ]]; then
    age=$(( $(date +%s) - $(stat -f%m "$RUN_LOCK_DIR") ))
    if [[ "$age" -gt 1800 ]]; then
      rm -rf "$RUN_LOCK_DIR"
      mkdir "$RUN_LOCK_DIR"
      return 0
    fi
  fi
  return 1
}

release_run_lock() {
  rm -rf "$RUN_LOCK_DIR"
}

run_once() {
  local before after
  before="$(dir_snapshot)"
  if [[ -f "$SNAP_FILE" ]] && [[ "$before" == "$(cat "$SNAP_FILE")" ]]; then
    return 0
  fi

  if ! try_acquire_run_lock; then
    log "another run in progress — skip"
    return 0
  fi

  acquire_mac_source_lock
  sleep 2

  log "change detected → compress"
  "$COMPRESS" "$LOCAL_DIR" >>"$LOG_FILE" 2>&1 || true

  log "push → Ubuntu"
  if ! push_to_ubuntu; then
    log "WARN: push to Ubuntu failed"
  fi

  log "upload → Drive"
  if ! python3 "$UPLOAD_PY" >>"$LOG_FILE" 2>&1; then
    log "WARN: Drive upload had errors (see log)"
  fi

  after="$(dir_snapshot)"
  printf '%s\n' "$after" >"$SNAP_FILE"
  release_mac_source_lock
  release_run_lock
  log "cycle done"
}

if [[ "${1:-}" == "--once" ]]; then
  rm -f "$SNAP_FILE"
  run_once
  exit 0
fi

log "watcher started dir=$LOCAL_DIR interval=${INTERVAL_SEC}s"
while true; do
  run_once || {
    release_mac_source_lock || true
    release_run_lock || true
  }
  sleep "$INTERVAL_SEC"
done
