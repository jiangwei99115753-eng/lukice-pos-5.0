# merchant — 5.0 商户 Flutter

> 原目录名 `app_60/`（易与产品 6.0 混淆）。**5.0 商户发版只认本目录。** 6.0 预研在 `../wip_6.0/`。

## 归属

| 项 | 值 |
|----|-----|
| 产品线 | **5.0 商户**（及 v1 api22 变体） |
| 界面品牌 | `lib/core/app_brand.dart` → **Lukice POS 5.0** |
| Web App | `AKfycbz9ci8…`（见 `lib/core/config/app_config.dart`） |
| versionCode 轨 | **51xxxxxx**（api22：**61xxxxxx**） |
| 勿与 | `../../merchant/`（**4.0**）、`../../../lukice_pos/lukice_pos_p9/`（**2.0**） |

## 打包

```bash
# Mac — 只走 pack_upload（不要用 4.0/2.0 脚本）
TARGET=p9|phone bash ../pack_upload/release_android_50.sh
bash ../pack_upload/release_linux_50.sh   # 在 Ubuntu 上编 Linux

# v1
bash ../pack_upload/release_api22_50.sh
```

## 6.0 预研代码（已迁出 app_60）

已迁至 **`../wip_6.0/merchant/`**（booking、supplier 双壳等）。5.0 商户 `lib/` 不再包含这些文件。

改 6.0 → 动 `wip_6.0/`；改 5.0 商户 → 动本树 `lib/`。

总图：`../docs/PRODUCT_LINES.md`
