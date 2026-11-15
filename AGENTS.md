# Lukice POS 5.0 商户工作区

本目录是 **5.0 商户** 工作区（`LukicePOS/05_merchant_5.0/`）。  
管理端 + Server 已迁到 **`LukicePOS/06_admin_5.0/`**。不要再在本目录找 `admin/` / `server/`。

**多线并存（2.0 / 4.0 / 5.0 / v1 / 6.0 预研）总图：** [`docs/PRODUCT_LINES.md`](docs/PRODUCT_LINES.md) · Cursor 规则 [`.cursor/rules/product-lines-map.mdc`](.cursor/rules/product-lines-map.mdc)  
用户报「哪条线有问题」或注明 **2.0 / 4.0 / 5.0 / v1 / 6.0** → **只改该线目录，禁止混改**（`.cursor/rules/edit-one-line-only.mdc`）。`merchant/`（原 `app_60/`）= **5.0 商户**，不是产品 6.0。**v1 在 `../07_merchant_v1/`**。

## 布局

| 路径 | 说明 |
|------|------|
| `gas/` | 5.0 GAS：`Code.gs` / `Server50.gs` / `SheetOps.gs`（写桥仍给 06 Server 用） |
| `.clasp.json` | `rootDir=gas`；Web App 用 `.clasp.webapp.json` |
| `merchant/` | 5.0 商户 Flutter（原 `app_60/`） |
| `pack_upload/` | **5.0 商户打包/上传**（与 2.0/4.0 分开） |
| `docs/` | 文档 / 产品线 / 排错（入口 [`docs/README.md`](docs/README.md)） |
| `releases/` | version tracker |
| `wip_6.0/` | 6.0 预研，禁止打进 5.0 发版 |

管理端 Flutter / Node Server → **`06_admin_5.0/`**。

## 约束（始终）

- **本目录只改 5.0 商户：** `merchant/`、`gas/`、`pack_upload/`。用户说「v1」→ 去 `07_merchant_v1/`。用户说「管理端 / Server」→ 去 `06_admin_5.0/`。
- **一次需求只改一层**（数据 / APK / Server），见 [`docs/CHANGE_SURFACE.md`](docs/CHANGE_SURFACE.md)。
- **安装 / 部署必须先问用户：** 服务器 VM、Ubuntu、Sheet、clasp、商户 App。未点头前不做。
- 不 clasp / 不 scp / 不碰 VM，直到用户明确说全部改完、可以上传。
- 不 logout WhatsApp 现网桥。**禁止删** `auth_info/session-*.json`。店管收不到走 LID，见 `.cursor/rules/lessons-2026-08-18-wa-session.mdc`。
- 不碰 4.0 现网表 / `04_merchant_4.0/gas/`。
- 5.0 Sheet 是隔离测试表。
- 菜单真源在 PG；Sheet 只做中转；商户 App 仍读 Sheet。
- **数据源多线仍开**（展示已收店铺计费；写/报表/2.0 同库未收）。见 [`docs/PRODUCT_LINES.md`](docs/PRODUCT_LINES.md)。未点头不要擅自收成一条。
- GAS 仅当商户 App 需要对应 action 时才改 `gas/*.gs`。`Server50.gs` 给 06 Server 写桥用，不要拆走。

## 打包原则（必守）

只走各线 **`pack_upload/`**，见 [`.cursor/rules/pack-all-lines.mdc`](.cursor/rules/pack-all-lines.mdc)。

- **5.0：** [`pack_upload/README.md`](pack_upload/README.md) — `TARGET=p9|phone bash release_android_50.sh`；成品只放本目录 `apk/`，不拷桌面
- **4.0：** `LukicePOS/04_merchant_4.0/pack_upload/`
- **2.0：** `LukicePOS/02_merchant_2.0/pack_upload/`
- **v1：** `LukicePOS/07_merchant_v1/pack_upload/`
- **管理端：** `LukicePOS/06_admin_5.0/pack_upload/`
- OTA **只认 versionCode**。打包号见 [`docs/PACK_VERSION.md`](docs/PACK_VERSION.md)（年月日+时钟，禁 Unix 分钟）。Kotlin 报错立刻停。不要用已迁走的 `server/scripts/release_android_50.sh`。
- 管理端不走本目录打包。

## 常用命令

```bash
# GAS（仅用户要求上传时）
clasp push --force
# Web App：临时换 .clasp.json ← .clasp.webapp.json 再 push，完后改回 sheet-bound
```
