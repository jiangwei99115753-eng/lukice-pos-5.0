# 5.0 打包 / 上传（单独存放）

本目录 = **5.0 P9 / 手机** 发版脚本。

源码：隔壁 `../merchant/`（原 `app_60/`）。常量：`constants.sh`。版本号：[`../docs/PACK_VERSION.md`](../docs/PACK_VERSION.md)（年月日+时钟，禁 Unix 分钟）。

文档：[`../docs/MERCHANT_50_PACK_PRINT.md`](../docs/MERCHANT_50_PACK_PRINT.md)

```bash
cd /Users/jiang/Desktop/LukicePOS/05_merchant_5.0/pack_upload

TARGET=p9 bash release_android_50.sh      # lukice_pos-p9-5.0-*
TARGET=phone bash release_android_50.sh   # lukice_pos-android-5.0-*
```

上传：脚本内 GCS → Web App `import50Releases` → 夹 `1fp5apD…`。  
产物只进本目录 `apk/`，不拷桌面。验 OTA：`bash verify_ota.sh android 51013033`。  
报错立刻停。管理端不走本目录。
