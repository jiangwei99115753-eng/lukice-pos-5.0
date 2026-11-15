#!/usr/bin/env bash
# 5.0 商户请勿使用本脚本（4.0 残留，会打出 *-android-4.0-*）。
#
# 5.0 arm64：cd ../../pack_upload && TARGET=phone bash release_android_50.sh
# 4.0 arm64：../../../04_merchant_4.0/pack_upload/pack.sh
set -euo pipefail
echo "ERROR: build_android_release.sh 是 4.0 残留，5.0 请走 pack_upload/release_android_50.sh" >&2
echo "  cd $(cd "$(dirname "$0")/../../pack_upload" && pwd)" >&2
echo "  TARGET=phone bash release_android_50.sh" >&2
exit 2
