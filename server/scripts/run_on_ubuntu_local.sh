#!/usr/bin/env bash
# 旧路径转发 → apps_script_5.0/pack_upload/（5.0 专用目录）
exec "$(cd "$(dirname "$0")/../.." && pwd)/pack_upload/$(basename "$0")" "$@"
