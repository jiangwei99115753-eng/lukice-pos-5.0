# app_60 — 5.0 商户 Flutter 工程

> **这不是产品 6.0。** 目录名来自历史 / Flutter SDK 3.6，**商户 5.0 发版只认本目录**。

## 归属

| 项 | 值 |
|----|-----|
| 产品线 | **5.0 商户**（及 v1 api22 变体） |
| 界面品牌 | `lib/core/app_brand.dart` → **Lukice POS 5.0** |
| Web App | `AKfycbz9ci8…`（见 `lib/core/config/app_config.dart`） |
| versionCode 轨 | **51xxxxxx**（api22：**61xxxxxx**） |
| 勿与 | `../../lib/`（**4.0**）、`../../../lukice_pos/lukice_pos_p9/`（**2.0**） |

## 打包

```bash
# Mac
TARGET=p9|phone bash ../server/scripts/release_android_50.sh
bash ../server/scripts/release_linux_50.sh   # 在 Ubuntu 上编 Linux

# v1
bash tool/build_api22_apk.sh
```

## 6.0 预研代码（已迁出 app_60）

已迁至 **`../wip_6.0/merchant/`**（booking、supplier 双壳等）。5.0 商户 `lib/` 不再包含这些文件。

改 6.0 → 动 `wip_6.0/`；改 5.0 商户 → 动本树 `lib/`。

总图：`../docs/PRODUCT_LINES.md`
