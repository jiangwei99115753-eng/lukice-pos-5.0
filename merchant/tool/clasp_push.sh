#!/usr/bin/env bash
# Push apps_script/ to the bound Google Apps Script project via clasp.
# Prerequisites: clasp login, Apps Script API on, apps_script/.clasp.json with real scriptId.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="$ROOT/apps_script"
cd "$DIR"

if [[ ! -f .clasp.json ]]; then
  echo "Missing $DIR/.clasp.json"
  echo "Copy from .clasp.json.example and paste Script ID from:"
  echo "  Apps Script → 项目设置 → 脚本 ID"
  echo "Or: clasp clone <SCRIPT_ID> into a temp dir and copy .clasp.json here."
  exit 1
fi

if grep -q 'PASTE_SCRIPT_ID_HERE' .clasp.json 2>/dev/null; then
  echo "Replace PASTE_SCRIPT_ID_HERE in .clasp.json with the real Script ID."
  exit 1
fi

echo "→ clasp push (force) from $DIR"
clasp push --force
echo "Done. Reminder: 部署 → 管理部署 → 新版本（Web App 才生效）"
echo "Optional first-time: run setupAllOnce() in the Apps Script editor."
