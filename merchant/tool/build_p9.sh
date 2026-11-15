#!/usr/bin/env bash
# 5.0 禁止用本文件打包（4.0 残留）。走 pack_upload/release_android_50.sh。
set -euo pipefail
echo "5.0 不要用 merchant/tool/build_p9.sh。" >&2
echo "用: cd ../pack_upload && TARGET=p9 bash release_android_50.sh" >&2
echo "版本规则: ../docs/PACK_VERSION.md（年月日+时钟，禁 Unix 分钟）" >&2
exit 2
