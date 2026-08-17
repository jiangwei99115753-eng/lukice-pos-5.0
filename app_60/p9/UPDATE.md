# 5.0 商户 Linux / Android OTA

> **5.0 only.** 4.0 见 monorepo 根 `p9/UPDATE.md`（前缀 `*-4.0-*`）。

| 文件 | 平台 |
|------|------|
| `lukice_pos-p9-5.0-{versionCode}.apk` | P9 |
| `lukice_pos-android-5.0-{versionCode}.apk` | 手机 |
| `lukice_pos-linux-5.0-{versionName}_{versionCode}.zip` | Ubuntu |
| `lukice_pos-api22-5.0-{versionCode}.apk` | SUNMI V1（api22） |

Drive 夹：**LukicePOS-Releases-5.0** · Web App **`AKfycbz9ci8…`**

## Mac 发版

```bash
cd ~/Desktop/lukice_pos_p9_4.0/apps_script_5.0
TARGET=p9|phone bash server/scripts/release_android_50.sh
bash server/scripts/release_linux_50.sh          # rsync app_60 → Ubuntu
bash server/scripts/release_merchant_50_all.sh   # 全渠道
```

## Ubuntu 本机（已 rsync `app_60` → `~/lukice_pos_5`）

```bash
cd ~/lukice_pos_5
bash p9/ubuntu_finish_linux.sh                   # 编译 + 安装 + 可选拷 U 盘
bash p9/rebuild_lukice_5.sh                      # 仅重编并重启
```

## U 盘安装（无 Flutter）

```bash
bash /media/$USER/Ventoy/APK/install_ubuntu_pos_5.sh
```

Isolation：只认 **51xxxxxx** versionCode 与 `*-5.0-*` 前缀。
