# merchant/tool — 5.0 商户工具

**5.0 发版不要依赖本目录的 Android 打包脚本**（易与 4.0 根 `tool/` 漂移）。

| 要做的事 | 用哪里 |
|----------|--------|
| **5.0 P9 / 手机 APK + OTA** | `apps_script_5.0/pack_upload/release_android_50.sh` |
| **5.0 Linux** | `merchant/tool/build_linux_release.sh`（Ubuntu）或 `pack_upload/release_linux_50.sh`（Mac） |
| **5.0 api22** | `apps_script_5.0/pack_upload/release_api22_50.sh` |
| **4.0 安卓（只 arm64）** | monorepo 根 **`pack_upload/pack.sh`** |

本目录保留：Linux 打包、`clasp_push`、菜单图处理、whatsapp_bridge 等 **5.0 工程内** 辅助脚本。
