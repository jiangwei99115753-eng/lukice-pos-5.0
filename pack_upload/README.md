# 5.0 打包 / 上传（单独存放）

本目录 = **5.0（含 v1/api22）发版脚本**。  
不要用 `server/scripts/release_*`（已迁走）。不要打 2.0/4.0。

源码：隔壁 `../merchant/`（原 `app_60/`）。常量：`constants.sh`。

```bash
cd /Users/jiang/Desktop/LukicePOS/04_merchant_4.0_and_5.0/apps_script_5.0/pack_upload

TARGET=p9 bash release_android_50.sh      # lukice_pos-p9-5.0-*
TARGET=phone bash release_android_50.sh   # lukice_pos-android-5.0-*
# TARGET=both 同一 versionCode 连打两份

bash release_linux_50.sh
bash release_api22_50.sh                  # v1，前缀 lukice_pos-api22-5.0-*，platform=api22
```

上传：脚本内 GCS → Web App `import50Releases` → 夹 `1fp5apD…`。  
备用直传：`upload_drive_releases_50_user.mjs`。禁止 SA 写 Drive、禁止喂 4.0 夹。

产物会进 `apk/`。验 OTA：`bash verify_ota.sh android 51013033`（curl 必须 follow redirect）。  
报错立刻停。管理端不走本目录（`../admin/`，Kotlin 1.8.22，勿进商户 Drive）。
