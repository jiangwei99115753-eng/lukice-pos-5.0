#!/usr/bin/env bash
# Compress product images in ~/Desktop/產品圖片 (skip already-small JPEGs).
# Usage: compress_drive_images.sh [DIR]
set -euo pipefail
DIR="${1:-$HOME/Desktop/產品圖片}"
MAX_EDGE=512
MAX_BYTES=$((200 * 1024))
TMPDIR_WORK="$(mktemp -d /tmp/product_img_XXXXXX)"
trap 'rm -rf "$TMPDIR_WORK"' EXIT

CHANGED=0
echo "Working on: $DIR"
mkdir -p "$DIR"
cd "$DIR"

shopt -s nullglob
for src in *.*; do
  [[ -f "$src" ]] || continue
  [[ "$src" == .* ]] && continue
  base="$src"
  ext="${base##*.}"
  stem="${base%.*}"
  ext_lc="$(printf '%s' "$ext" | tr 'A-Z' 'a-z')"
  case "$ext_lc" in
    jpg|jpeg|png|webp|gif|avif|heic|heif|bmp|tiff|tif) ;;
    *) echo "skip $base"; continue ;;
  esac

  # Already a small JPEG — leave alone.
  if [[ "$ext_lc" == "jpg" || "$ext_lc" == "jpeg" ]]; then
    size_now=$(stat -f%z "$src")
    if [[ "$size_now" -le "$MAX_BYTES" && "$ext_lc" == "jpg" ]]; then
      echo "keep $base ($size_now B)"
      continue
    fi
  fi

  out_jpg="$TMPDIR_WORK/${stem}.jpg"
  rm -f "$out_jpg"

  if ! sips -Z "$MAX_EDGE" -s format jpeg "$src" --out "$out_jpg" >/dev/null 2>&1; then
    echo "FAIL convert $base"
    continue
  fi

  for q in 80 70 60 50 40 35 30; do
    sips -s formatOptions "$q" "$out_jpg" >/dev/null 2>&1 || true
    size=$(stat -f%z "$out_jpg")
    if [[ "$size" -le "$MAX_BYTES" ]]; then
      break
    fi
  done

  edge=$MAX_EDGE
  size=$(stat -f%z "$out_jpg")
  while [[ "$size" -gt "$MAX_BYTES" && "$edge" -gt 256 ]]; do
    edge=$((edge - 64))
    sips -Z "$edge" "$out_jpg" --out "$out_jpg" >/dev/null 2>&1
    sips -s formatOptions 45 "$out_jpg" >/dev/null 2>&1 || true
    size=$(stat -f%z "$out_jpg")
  done

  final="${stem}.jpg"
  mv -f "$out_jpg" "$final"
  if [[ "$src" != "$final" ]]; then
    rm -f "$src"
  fi
  CHANGED=1
  echo "ok  $base → $final ($(du -h "$final" | awk '{print $1}'), $(stat -f%z "$final") B)"
done

if [[ "$CHANGED" -eq 1 ]]; then
  echo "CHANGED=1"
else
  echo "CHANGED=0"
fi
