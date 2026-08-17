# Lukice POS 5.0

本目录是 **5.0 工作区**。代码按类分开放，不要和 2.0 / 4.0 / 6.0 预研混用。

| 目录 | 放什么 |
|------|--------|
| [`gas/`](gas/) | Apps Script：`Code.gs` / `Server50.gs` / `SheetOps.gs`。clasp `rootDir=gas` |
| [`merchant/`](merchant/) | 商户 Flutter（原 `app_60/`，**不是 6.0**） |
| [`admin/`](admin/) | 管理端 Flutter（原 `admin_app/`） |
| [`server/`](server/) | Node + PG 管理后端 |
| [`pack_upload/`](pack_upload/) | 5.0 打包 / 上传（与 2.0/4.0 的 pack_upload 分开） |
| [`docs/`](docs/) | 交接、产品线、排错 |
| [`releases/`](releases/) | version tracker 与产物 |
| [`archive/`](archive/) | 旧脚本、clasp 备份 |
| [`wip_6.0/`](wip_6.0/) | **6.0 预研**，禁止打进 5.0 发版 |

约束见 [`AGENTS.md`](AGENTS.md)。产品线总图：[`docs/PRODUCT_LINES.md`](docs/PRODUCT_LINES.md)。

```bash
# Server
cd server && npm install && npm run migrate:dev && npm run dev

# 管理端
cd admin && flutter pub get && flutter run

# 商户发版（只走 pack_upload）
cd pack_upload
TARGET=p9 bash release_android_50.sh
TARGET=phone bash release_android_50.sh

# GAS（仅用户点头后）
clasp push --force
```
