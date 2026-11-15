# 5.0 商户 — 分类存放

管理端 + Server 在隔壁 **`../06_admin_5.0/`**，不在本目录。

```
05_merchant_5.0/
├── merchant/       Flutter 商户 App（包名 com.lukice.pos.v4，原 app_60）
├── gas/            Apps Script（clasp rootDir=gas；含 Server50 写桥）
├── pack_upload/    商户打包 / 上传（P9 v7a + 手机 arm64）
├── docs/           文档 / 产品线总图
├── releases/       version tracker
└── wip_6.0/        6.0 预研（禁止打进 5.0 发版）
```

| 要找 | 去哪 |
|------|------|
| 商户 Dart / 安卓 | `merchant/lib/` · `android/` |
| 云端 API / OTA | `gas/` |
| 打 APK、传 Drive | `pack_upload/` |
| 6.0 预研 | `wip_6.0/` |
| 管理端 / Server | **`../06_admin_5.0/`** |

正式路径：`Desktop/LukicePOS/05_merchant_5.0/`。  
约束见 [`AGENTS.md`](AGENTS.md)。文档：[`docs/README.md`](docs/README.md) · 多线总图：[`docs/PRODUCT_LINES.md`](docs/PRODUCT_LINES.md)。

```bash
cd pack_upload
TARGET=p9 bash release_android_50.sh
TARGET=phone bash release_android_50.sh
```
