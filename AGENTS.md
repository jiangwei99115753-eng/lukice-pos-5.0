# Lukice POS 5.0 工作区

本目录是 **5.0 唯一工作区**。之后所有修改、新建都在这里，不要再改 `lukice_pos_p9_4.0/server` 或 `lukice_pos_p9_4.0/admin_app`。

**多线并存（2.0 / 4.0 / 5.0 / v1 / 6.0 预研）总图：** [`docs/PRODUCT_LINES.md`](docs/PRODUCT_LINES.md) · Cursor 规则 [`.cursor/rules/product-lines-map.mdc`](.cursor/rules/product-lines-map.mdc)  
用户报「哪条线有问题」或注明 **2.0 / 4.0 / 5.0 / v1 / 6.0** → **只改该线目录，禁止混改**（`.cursor/rules/edit-one-line-only.mdc`）。`merchant/`（原 `app_60/`）= **5.0 商户**，不是产品 6.0。

## 布局

| 路径 | 说明 |
|------|------|
| `gas/` | 5.0 GAS：`Code.gs` / `Server50.gs` / `SheetOps.gs` |
| `.clasp.json` | `rootDir=gas`；Web App 用 `.clasp.webapp.json` |
| `merchant/` | 5.0 商户 Flutter（原 `app_60/`） |
| `admin/` | Flutter 管理端（原 `admin_app/`） |
| `server/` | Node + PG 管理端后端 |
| `pack_upload/` | **5.0 打包/上传**（与 2.0/4.0 分开） |
| `docs/` | 交接 / 产品线 / 排错 |
| `releases/` | version tracker |
| `archive/` | 旧脚本与 clasp 备份 |
| `wip_6.0/` | 6.0 预研，禁止打进 5.0 发版 |

## 约束（始终）

- **当前唯一任务：写完管理端 + 服务器代码。**
- **安装 / 部署必须先问用户：** 服务器 VM、Ubuntu、Sheet、clasp、商户 App、管理端安装包。未点头前不做。
- 不 clasp / 不 scp / 不碰 VM，直到用户明确说全部改完、可以上传。
- 不 logout WhatsApp 现网桥。**禁止删** `auth_info/session-*.json`。店管收不到走 LID，见 `.cursor/rules/lessons-2026-08-18-wa-session.mdc`。
- 不碰 4.0 现网表 / `gas/`（4.0 GAS）。
- 5.0 Sheet 是隔离测试表。
- 菜单真源在 PG；Sheet 只做中转；商户 App 仍读 Sheet。
- **数据源多线仍开**（展示已收店铺计费；写/报表/2.0 同库未收）。见 `docs/5.0_DATA_SOURCES.md`。未点头不要擅自收成一条。
- 只改本仓库 `server/` + `admin/`（GAS 仅当管理端/服务器需要对应 action 时才改 `gas/*.gs`）。

## 打包原则（必守）

只走各线 **`pack_upload/`**，见 [`.cursor/rules/pack-all-lines.mdc`](.cursor/rules/pack-all-lines.mdc)。

- **5.0：** [`pack_upload/README.md`](pack_upload/README.md) — `TARGET=p9|phone bash release_android_50.sh`
- **4.0：** `LukicePOS/04_merchant_4.0_and_5.0/pack_upload/`
- **2.0：** `LukicePOS/02_merchant_2.0/pack_upload/`
- OTA **只认 versionCode**。Kotlin 报错立刻停。不要用已迁走的 `server/scripts/release_android_50.sh`。

## 常用命令

```bash
# GAS（仅用户要求上传时）
clasp push --force
# Web App：临时换 .clasp.json ← .clasp.webapp.json 再 push，完后改回 sheet-bound

# Server
cd server && cp .env.example .env   # 若尚无 .env
npm install && npm run migrate:dev && npm run dev

# Admin
cd admin && flutter pub get && flutter test
```
