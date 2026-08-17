# Lukice POS 5.0 工作区

本目录是 **5.0 唯一工作区**。之后所有修改、新建都在这里，不要再改 `lukice_pos_p9_4.0/server` 或 `lukice_pos_p9_4.0/admin_app`。

**多线并存（2.0 / 4.0 / 5.0 / v1 / 6.0 预研）总图：** [`docs/PRODUCT_LINES.md`](docs/PRODUCT_LINES.md) · Cursor 规则 [`.cursor/rules/product-lines-map.mdc`](.cursor/rules/product-lines-map.mdc)  
用户报「哪条线有问题」→ **只改对应目录**；`app_60/` = **5.0 商户**，不是产品 6.0。

## 布局

| 路径 | 说明 |
|------|------|
| `Code.gs` / `Server50.gs` / `SheetOps.gs` | 5.0 GAS：商户 API、管理写桥、表格菜单 |
| `.clasp.webapp.json` | standalone Web App（login / admin action） |
| `server/` | Node + PG 管理端后端 |
| `admin_app/` | Flutter 管理端 |
| `docs/README.md` | 文档索引 |
| `docs/5.0_HANDOFF.md` | 现网身份 / 部署 |
| `docs/PRODUCT_LINES.md` | **2.0 / 4.0 / 5.0 / v1 / 6.0 代码归属（改线必查）** |
| `docs/5.0_BOUNDARY_REVIEW.md` | 边界审查 |
| `docs/5.0_DATA_SOURCES.md` | 数据源多线（已知，后期再改） |

## 约束（始终）

- **当前唯一任务：写完管理端 + 服务器代码。**
- **安装 / 部署必须先问用户：** 服务器 VM、Ubuntu、Sheet、clasp、商户 App、管理端安装包。未点头前不做。
- 不 clasp / 不 scp / 不碰 VM，直到用户明确说全部改完、可以上传。
- 不 logout WhatsApp 现网桥。WA 菜单与六类订阅见 `.cursor/rules/whatsapp-50.mdc`。
- 不碰 4.0 现网表 / `apps_script/`（4.0 GAS）。
- 5.0 Sheet 是隔离测试表。
- 菜单真源在 PG；Sheet 只做中转；商户 App 仍读 Sheet。
- **数据源多线仍开**（展示已收店铺计费；写/报表/2.0 同库未收）。见 `docs/5.0_DATA_SOURCES.md`。未点头不要擅自收成一条。
- 只改本仓库 `server/` + `admin_app/`（GAS 仅当管理端/服务器需要对应 action 时才改 `*.gs`）。

## 打包原则（必守）

- 安卓 / OTA **只认 versionCode**，必须严格大于 **已装 + 已出货**；只改 `5.0.YYMMDD` 不会触发更新。
- `versionCode = max(unix分钟, tracker+1, 已有APK文件名+1, 已知已装+1, 51000000)`。禁止冻死在某个 `51002015`。
- 商户 / 管理端包名不同，code **分轨**。安卓 = **P9（v7a）与手机（arm64）两份**，两个 Drive。`TARGET=p9` / `TARGET=phone`（或 `both` 同一 code）。不要胖包。
- 脚本：`release_android_50.sh` / `release_admin_android_50.sh`（`pin_kotlin_22.py`）。不要并行打两端。
- **Kotlin 全线记忆（无数次翻车）**：症状 `metadata 2.2.0, expected 1.8.0`。商户 **2.0 / 4.0 / 5.0 / app_60** 工程锚点均为 **Kotlin 2.2.0**，打包前必须 pin 插件；管理端目前仍 **1.8.22**，若同症则升到 2.2.0 再 pin。详表见 `.cursor/rules/android-kotlin-pin.mdc`。
- 详见 `.cursor/rules/version-50.mdc`。桌面图标：商户 `Lukice POS 5.0`；管理端 `Lukice POS Admin 5.0`。
- **2.0 / 4.0 / 5.0 / v1 在线更新分线（禁止混夹）**：见 `.cursor/rules/ota-update-lines.mdc`。用户报「已是最新」必须先认机上版本轨再查对应 Drive，禁止默认当 5.0。
- **发版上传路径（禁止再猜鉴权）**：见 `.cursor/rules/ota-upload-paths.mdc`。5.0=GCS+`import50Releases`；4.0=clasp/`drive.file`→`1gWAQrQ3…`（SA 不能写）；裸 gcloud token 无 Drive scope。
- **今日踩坑总表**：`.cursor/rules/lessons-2026-08-16.mdc`（混线、Kotlin、Drive 鉴权、APK 不能当源码、v1 也要 OTA 等）。
- **v1 OTA**：包名 `com.lukice.pos.v4.api22`，前缀 `lukice_pos-api22-5.0-*`，versionCode 轨 **v1xxxxxx**（与 51 分轨；数字地板 **61000000**；作废 52），走 5.0 Web App +（推荐）5.0 夹；客户端须 `platform=api22`，禁止当 p9。细节见 ota 两则规则；改代码前确认方案。

## 常用命令

```bash
# GAS（仅用户要求上传时）
clasp push --force
# Web App：临时换 .clasp.json ← .clasp.webapp.json 再 push，完后改回 sheet-bound

# Server
cd server && cp .env.example .env   # 若尚无 .env
npm install && npm run migrate:dev && npm run dev

# Admin
cd admin_app && flutter pub get && flutter test
```
