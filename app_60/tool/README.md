# app_60/tool — 5.0 商户工具

**5.0 发版不要依赖本目录的 Android 打包脚本**（易与 4.0 根 `tool/` 漂移）。

| 要做的事 | 用哪里 |
|----------|--------|
| **5.0 P9 / 手机 APK + OTA** | `apps_script_5.0/server/scripts/release_android_50.sh` |
| **5.0 Linux** | `app_60/tool/build_linux_release.sh`（Ubuntu）或 `release_linux_50.sh`（Mac） |
| **5.0 api22** | `app_60/tool/build_api22_apk.sh` |
| **4.0 P9 / 手机** | monorepo 根 **`tool/build_p9.sh`** / **`tool/build_android_release.sh`** |

本目录保留：Linux 打包、`clasp_push`、菜单图处理、whatsapp_bridge 等 **5.0 工程内** 辅助脚本。
