# Lukice POS 5.0

本目录是 **5.0 完整工作区**（GAS + 服务器 + 管理端）。之后所有修改都在这里。不要改 4.0 的 `apps_script/` 或 monorepo 里旧的 `server/` / `admin_app/`。

| 路径 | 说明 |
|------|------|
| `Code.gs` `Server50.gs` `SheetOps.gs` | Sheet-bound Apps Script（测试表，不併網 4.0） |
| `server/` | Node.js + PostgreSQL 管理端后端，见 [`server/README.md`](server/README.md) |
| `admin_app/` | Flutter 管理端，见 [`admin_app/README.md`](admin_app/README.md) |
| `docs/README.md` | 文档索引（身份 / 审查 / 多线） |
| `AGENTS.md` | 给后续改代码用的约束 |

本地跑服务器 / 管理端：

```bash
cd server && npm install && npm run migrate:dev && npm run dev
cd admin_app && flutter pub get && flutter run
```

`clasp push` **只推 GAS**（`.claspignore` 已排除 `server/`、`admin_app/`）。未说上传前不要 clasp / scp / 部署 VM。

---

# Lukice POS Apps Script API

本目录 GAS 只留 **3 个文件**：`Code.gs`（商户运行时）`Server50.gs`（管理写桥）`SheetOps.gs`（表格菜单/备份）。**代码由项目维护；部署到你的 Google 账号需本地授权一次。**

## 菜单表（扁平易填）

**5.0 菜单真源在 PG**（内置与 4.0 相同的种子菜单，空库启动自动灌入）。管理端 push 覆盖 Sheet `Menu`。不要再跑 `MenuSeed.gs`。

`Menu` 工作表**一行一个商品**，按列分类，手工加货只需加一行：

| 列 | 字段 | 说明 |
|----|------|------|
| A | `group` | 一级大类名称（如 Beverages） |
| B | `category` | 二级分类名称（可与大类同名；以后可拆成 Tickets / Charter） |
| C | `name` | 商品名称 |
| D | `price` | 价格（LAK） |
| E | `code` | **编号（可空）**：空则系统自动生成 `j1000001`；也可填外部序列号如 `SN123` → 写成 `j1SN123` |
| F+ | `note` / `imageUrl` / `sortOrder` / `active` / … | 备注等；`groupCode`/`categoryCode` 由系统回填 |

### 编码规则

| 层级 | 格式 | 示例 |
|------|------|------|
| 一级大类 | 小写字母 | `a` … `j`（存在 `groupCode` 列） |
| 二级分类 | 一级 + 数字 | `a1`, `d2`（`categoryCode`） |
| 产品 | 二级 + 6 位流水 **或** 二级 + 序列号 | `a1000001` / `a1SN123`（与 `id`/`sku` 相同） |

首次字母表（新增大类用下一个字母，或留空 `groupCode` 让系统分配）：

**旅游 / 零售（餐厅模式不显示）：**  
`a` General · `b` Accommodation · `c` Activities · `d` BUS · `e` Balloon · `f` Buggy · `g` Laundry · `h` Shuttle · `i` Train  

**餐饮（餐厅模式显示）：**  
`j` Beverages · `k` 川菜 · `l` 泰国菜 · `m` 烧烤 · `n` 老挝菜 · `o` 法国菜  

加新菜系：在 Menu 填 `group`=`泰国菜`（等），`code` 可空 → 同步后自动用上表字母。`note` 只写单品备注。

### 手工加商品

1. 在对应大类区域**新增一行**，填 `group` / `category` / `name` / `price`。  
2. `code` 可留空。  
3. 运行脚本 `normalizeMenuSheet()`（或 App 同步菜单时会自动补号并写回）。  
4. App「菜单」页点同步。

### 菜品图片（5.0：本机上传，不扫 Drive）

真源在 **PG**。管理端本机选图 → Server `UPLOADS_DIR` + `image_url` → `POST /ops/menu/push` 写 Sheet `Menu.imageUrl`。商户 App 仍读 Sheet。

不要再用 4.0 Drive 图夹 / `syncProductImages` / 30 分钟定时。`/ops/menu/sync-images` 已 `01006`。Server 挂了收银不受影响，只是没有新缩略图。

### 权限 `Users.allowedMenuPrefixes`

- 填法：`a1+b` 或 `j1+d`（`+` / `,` / 空格分隔）。  
- 匹配：`code == prefix` 或 `code.startsWith(prefix)`（`b` 含 `b1`/`b1000001`；`a1` **不含** `a2`）。  
- **空 = 全部普通菜单**；**不含 General（`a…`）**。超级管理员始终全部可见。  
- **General（整组 `a` / `a1` / `a2…`）**：仅 `admin` / `super_admin`，或其他账号在白名单**显式**写 `a`（或 `a1` / `a2`）。  
- `getMenu` 按前缀过滤；`uploadSale` 校验 `productId`；偏好不可越权勾选。  
- 分组字母：`a` General（管理员） · `b` Accommodation · `c` Activities · `d` BUS · `e` Balloon · `f` Buggy · `g` Laundry · `h` Shuttle · `i` Train  

### 菜单导入 / 重种

**真源：** [`MenuSeed.gs`](MenuSeed.gs)（扁平行）。不要用 `menu_seed/_archive/`。

1. 更新 Apps Script 中的 `MenuSeed.gs` + `Code.gs` 并保存。  
2. 运行 `seedMenuFromPosSystem()` — **清空并重写** `Menu` 表头与数据（会换 productId；历史 `SalesLedger` 仍保留旧 id 文本，不强制回填）。  
3. 可选增量：`syncBeveragesMenu()` / `syncSichuanMenu()` / **`syncThaiMenu()`** / **`syncAdminServicesMenu()`**（General→Admin 服务 SKU）。  
   或 Web App：`{"action":"syncThaiMenu"}` / `{"action":"syncSichuanMenu"}`。
4. **部署 → 新版本**；App 同步菜单（建议员工重登一次以刷新权限字段）。

可选 CSV：[`menu_seed/Menu_import.csv`](menu_seed/Menu_import.csv)（与 seed 对齐）。说明见 [`menu_seed/README.md`](menu_seed/README.md)。

---

> 推荐用 **clasp** 推送（见下方「clasp」），减少手贴漏文件。仍可手贴分文件源。

## clasp（推送到 Google，免手贴）

本机已可安装 `@google/clasp`。在 `apps_script/` 目录操作。

1. **打开 Google Apps Script API**（必做一次）：  
   https://script.google.com/home/usersettings → 打开「Google Apps Script API」
2. 本机登录（若尚未）：`clasp login`
3. 取得 **脚本 ID**：打开 4.0 表 → 扩展程序 → Apps Script → **项目设置 → 脚本 ID**  
   （或对空表：`clasp create --type sheets --title "Lukice POS 4.0" --parentId <SpreadsheetID>`）
4. 写入配置：

```bash
cd apps_script
cp .clasp.json.example .clasp.json
# 把 PASTE_SCRIPT_ID_HERE 换成真实脚本 ID
```

5. 推送仓库源码到云端：

```bash
./tool/clasp_push.sh
# 等同：cd apps_script && clasp push --force
```

6. 编辑器跑一次 **`setupAllOnce()`**（首次）：空 Menu 会自动 `seedMenuFromPosSystem`；清理遗留定时器；并安装菜品图 **30 分钟**自动同步。然后 **部署 → 管理部署 → 新版本**。

`menu_seed/`、`dist/`、`*.md` 已在 `.claspignore` 中，不会上传。

---

## 首次部署 API（手贴备选）

1. 打开目标 Google Spreadsheet → 扩展程序 → Apps Script。
2. 清空默认代码，**同项目粘贴分文件源**（测试阶段直接贴，不必打包）：
   - `Code.gs`（主 API）
   - `Settlement.gs`（结算）
   - `SheetUX.gs`（表页整理 + Reports 菜单）
   - `MenuSeed.gs` / `MenuImages.gs`
   - `Billing.gs`（**必贴**）
   - `AddMerchant.gs` / `Backup.gs` / `Audit.gs`
   - `財務報表/FinanceReport.gs` + `WhatsAppSend.gs`
   - （可选）稳定后再用 `./tool/pack_apps_script.sh` 打成 `dist/` 五文件
3. **不必手动填 `SPREADSHEET_ID`**：代码会自动获取并写入脚本属性。
   - 优先：绑定表格 / 已保存的 ID / Drive 中名为「Lukice POS」的表 / 自动新建
   - （可选）`BOOTSTRAP_ADMIN_PHONE` / `BOOTSTRAP_ADMIN_PASSWORD`：自定义初始超管；不设则默认为 `99115753` / `admin23`
4. 在编辑器运行一次 `setupAllOnce()`（同 `setupLukicePos()`）并完成授权。  
   - 一次完成：建表、Billing、备份、收件人、**删除遗留 Summary/UsersDevices**、整理可见表页  
   - 日常操作说明：[`docs/表格日常操作.md`](../docs/表格日常操作.md)  
   - 若表里已有旧超管、要改回默认测试号：运行 `resetSuperAdminToDefaults()`  
   - 账号密码只存在 Google `AdminConfig`（盐+哈希），App 内不保存明文
5. 部署 → 新建部署 → 类型选 **网页应用**：
   - 执行身份：我
   - 具有访问权限的用户：任何人
6. 复制 Web App URL，构建 App 时传入：

```bash
flutter run --dart-define=APPS_SCRIPT_URL=https://script.google.com/macros/s/AKfycbz9ci8uxhIqsiHGTw4wUPlwhOANDeQufcVn-owieUBYCE-7LQuLRNQIbh1jq6HIRkwtuA/exec
```

7. **每次更新 Script 后**：再跑需要的 setup/seed，然后 **新建部署版本**（或管理部署 → 编辑 → 新版本），App 才能用到新 API。

> Web App「新版本」仍需在界面点一次；`clasp push` 只更新脚本源码。

## 请求格式

`POST` JSON：

```json
{ "action": "authenticate", "...": "..." }
```

成功：

```json
{ "ok": true, "data": { } }
```

失败：

```json
{ "ok": false, "error": "错误信息" }
```

## API 一览

| action | 权限 | 用途 |
|--------|------|------|
| `health` | 无 | 连通性检查 |
| `authenticate` | 无 | 登录；累计约 3 次失败锁设备；返回 `p9Match` |
| `checkRegistration` | 无 | 轮询设备是否已批准 |
| `checkDeviceAuthLock` | 无 | 查询本机是否仍被设备锁锁定（可消费 unlockMarker `***`） |
| `requestDeviceUnlock` | 无 | 客户申请解锁本机（写入 `_DeviceAuthLocks.unlockRequest=pending`） |
| `validateSession` | 会话 | 续期本地离线授权 |
| `signOut` | 会话 | 吊销会话 |
| `changePassword` | 会话 | 修改当前账号密码 |
| `addUser` / `listUsers` / `updateUserStatus` | — | 5.0 已删，返回 `01006`（管理端操作） |
| `listDevices` / `approveDevice` / `revokeDevice` / `lockDevice` | — | 5.0 已删，返回 `01006`（管理端操作） |
| `listBillingMerchants` / `rechargeMerchant` / `merchantOps` | — | 5.0 已删，返回 `01006`（管理端操作） |
| `getMenu` | 会话 | 拉取菜单（按权限前缀过滤）+ 偏好 + 销量排序 |
| `saveMenuPreferences` | 会话 | 保存大类选择（拒绝越权） |
| `resolveVip` / `listVips` / `updateVip` | — | 5.0 已删，返回 `01006` |
| `downloadCompanyReport` | 主设备 admin/会计 | 全店合并日报/月报（Sheet；每机每小时 3 次） |
| `uploadSale` | 会话 | 上传销售/退款（UUID 幂等；校验菜单权限；VIP 折扣 01006） |
| `uploadExpense` | 会话 | 上传支出（UUID 幂等） |
| `getReport` | 会话 | 云端区间汇总；admin 可 `allUsers:true` |

## 设备批准

1. **管理端 → 设备** 批准 / 启用；或
2. 在 Sheet `Devices.approvalMarker` 填 `***`，商户点「检查批准状态」。

例外（3.0 测试版）：内置超级管理员 `99115753 / admin23` 可在任意设备直接登录，
不受设备批准、设备拒绝/锁定或 P9 硬件匹配限制；设备记录会自动标记为 `approved`。
此测试后门由 `CONFIG.ENABLE_BUILT_IN_TEST_SUPER_ADMIN` 控制，正式上线前必须重新评估并关闭。

## 设备解锁（防刷锁机，不是改密码）

登录失败过多会锁定**设备**（`Warning 00123` / 非白名单机 `00127`），与账号密码重置无关。累计约 **3 次**失败后锁定（不会单次永久锁）。

1. 客户在登录页点 **Request device unlock** → 表 `_DeviceAuthLocks` 出现/更新行，`unlockRequest=pending`  
2. 管理员在 **`_DeviceAuthLocks.unlockMarker` 填 `***`**（与 Devices 批准同一标记）  
3. 客户点 **Check unlock status** 后再登录（`00127` 解锁前无 Sign in 按钮）

### P9 硬件白名单

`AdminConfig.P9_DEVICE_ALLOWLIST`（默认 `P9,SUNMI,Imin,PAX`）：匹配 `manufacturer`/`model` 关键字。  
账密正确但未命中白名单仍可登录；`Devices.p9Match=false` 在管理端设备列表标红，管理员可锁定设备。

`setupLukicePos()` 会创建 `_DeviceAuthLocks` 与白名单空键。详见 [`p9/INSTALL.md`](../p9/INSTALL.md)。

## 创建商户 / 员工（5.0）

**不要**再用表格菜单 `AddMerchant.gs` / `Billing.gs`（4.0 遗留）。开户、充值、加员工、批准设备一律走 **管理端 App → Server → 写桥**。

新机用该手机号+密码登录 → 管理端批准，或 Sheet `Devices.approvalMarker` 填 `***`。

**手工填表**：在 `Users` 填 `phone`、`displayName`、`password`（明文暂存），可选填 `allowedMenuPrefixes`，再点菜单 **同步 Users 明文密码**；同步后 `password` 清空。

已存在的账号若要限权：直接改 `Users.allowedMenuPrefixes`，App 重新登录或同步菜单后生效。

**新建默认菜单权限**：
- `99115753` = **POS admin**（超管）：应用模式 / 错误码 / 清本机销售 / 换汇。`Users.role` 也可写 `pos_admin`。  
- `2059725770` / `2094184265` / `85261037083` = **商户 admin**（店管）：无上述 POS 调试项；菜为空=全部菜。换汇要另开编号 **`x`**（`d+x` 或 `ALL+x`）。  
- 后三个为系统默认店管：`setup` / `ensureDefaultShopAdmins_()` 写入 `role=admin`，默认密码 **`Aa123456`**（已存在不改密）  
- 其他新商户 → 默认 `d`；员工 `staff`。换汇对任何店/员工都是独立菜单 **`x`**，不随空/ALL 菜权限送出。

**备用**：编辑器运行 `createStaffUserInSheet()`（在 `Code.gs`）。

不要在表格里手写 `passwordHash`：哈希带随机盐，手填几乎必然登不进去。

## 商户订阅 / 充值（5.0）

充值 / 席位 / 换机走 **管理端 → Server → PG**，再按需推 Sheet `Devices` 到期字段。不要再用 `Billing.gs`、表格「商户充值」、或商户 App「商户管理」。

到期后仍可登录；宽限期后拦截 `getMenu` / `uploadSale` / `uploadExpense`（错误码 **01001**）。

## 独立财务报表（第三份表）

逻辑在 **[`財務報表/FinanceReport.gs`](./財務報表/FinanceReport.gs)** + **[`財務報表/WhatsAppSend.gs`](./財務報表/WhatsAppSend.gs)**。  
**3.0 测试**：可粘进**主表同一 Apps Script 项目**（单表）；详见 [`docs/WhatsApp与单表.md`](../docs/WhatsApp与单表.md)。  
**现网 2.0**：仍用独立财务表时，不要把 3.0 改动贴回去。

## 审计日志（AuditLog）

逻辑在 **`Audit.gs`**。`setupLukicePos()` 创建 `AuditLog` 表。只记：登录失败、设备锁/解锁申请、订阅拦截、上传/菜单拒绝。不记 `sale_ok`、成功同步、心跳；充值看 `RechargeLog`。

## 备份到另一份表格

逻辑全部在 **`Backup.gs`**（自包含，不依赖 `Code.gs` / `AddMerchant.gs`）。

**说明**：备份的是表格里的**数据**（菜单、销售、用户、设备、配置等全部工作表）。Apps Script 源码不在表格文件中。

**步骤**：

1. 把 `Backup.gs` 粘贴进 Apps Script 项目并保存。  
2. 完整项目跑 `setupLukicePos()`（会装每日 02:00 备份；菜单由 `AddMerchant.onOpen` 绘制）。  
3. 刷新表格 → **Lukice POS → 高级**：  
   - **创建备份副本** 或 **设置备份表格 ID**  
   - **立即完整备份**  
   - （可选）**安装每日自动备份** / **另存日期快照**  
4. 副本中 `_BackupMeta` 记录最近备份时间。

## 安卓 / 多平台在线更新（5.0 Drive，与 4.0 隔离）

商户 App **只打 GAS** `getAppUpdate`，文件必须在 Drive（Server 挂了也能升）。

**推荐**：表格 **Lukice POS → 高级 → 配置 5.0 更新文件夹**（`setupP9UpdateOnce`），把各平台产物丢进 **`LukicePOS-Releases-5.0`**；`getAppUpdate` 按 `platform` 实时扫前缀，取最大 versionCode。管理端 **系统 → 升级包** 只读 Server `.env`（`UPDATE_DRIVE_*`），不读 GS；可复制发给用户手工下载。

命名：`lukice_pos-{channel}-5.0-{versionCode}.{ext}`

| channel | 文件 | 客户端 platform |
|---------|------|-----------------|
| `p9` | `.apk` v7a ~20MB | `p9`（32 位 / P9） |
| `android` | `.apk` arm64 ~20MB | `android`（64 位手机） |
| `linux` | `.zip`（release bundle） | `linux` / `ubuntu` |
| `win` | `.zip`（预留） | `win` |

**禁止**回退 4.0 夹 `LukicePOS-Releases-p9-4.0` / `1gWAQrQ3K_WQZQ0s_2Yh0KB9DwILk5jrU`。AdminConfig 里若仍是该 ID 会被忽略。

Linux 打包（在 Ubuntu）：上传 `lukice_pos-linux-5.0-*.zip`。

`action=getAppUpdate`（可不登录）。相关 `AdminConfig`：

| key | 说明 |
|-----|------|
| `P9_UPDATE_FOLDER_ID` | 5.0 Drive 更新夹（各平台共用） |
| `P9_UPDATE_VERSION_*` / `DRIVE_FILE_ID` | 扫描缓存（不再作下载回退，避免漏出 4.0 APK） |
| `P9_UPDATE_NOTES` / `FORCE` / `SHA256` | 说明、强制更新、可选校验 |

部署：用户点头后再 `clasp push` → 新版本 → 跑一次 `setupP9UpdateOnce()`（会新建/绑定 5.0 夹并清 4.0 缓存）。

## 触发器策略（5.0）

| 保留自动 | 仅手动 |
|----------|--------|
| 每日备份 02:00 | Menu 由管理端 push |
| 审批清理 03:00、onEdit 审批 | 5.0 更新夹扫描（App 检查更新会实时扫） |

**已移除**：Apps Script WhatsApp 午夜定时、P9 小时定时、菜品图 Drive→Menu、分册财务、空的 Finance/WA/Backup onOpen。  
菜单 **高级 → 清理遗留定时器**（或 `setupLukicePos`）可清现场残留。日报由 **Server** `wa_report_settings` 发，不要 PATCH 现网 CE 桥。

## 数据表

可见：`Users`（含 `allowedMenuPrefixes`）、`Devices`（批准/锁机/计费）、`Menu`、`Ledger`。  
隐藏：`AdminConfig` `_Sessions` `_UserMenu` `_FxRates` `_PosAudit`。VIP / 分册流水 / `_DeviceAuthLocks` 已退役或并入上表。

菜单真源在 PG；Sheet 只做中转。App 只同步与本机自定义价。

## 安全（务必阅读）

当前 API 部署为 **网页应用 +「任何人」可访问**，登录时密码经 HTTPS JSON 发到 Script。这能防普通链路窃听，**不能**当成银行级后端：

- **不要**把 Web App URL 发到公开群 / 网页；仅装在自家设备。
- 已有防护：登录限流、设备失败锁定（`_DeviceAuthLocks`）、日上传上限、本地凭证挡错密刷 API。
- 生产请尽快：改掉默认超管密码、限制知情范围、规划迁正式后端。
- 不要把 Spreadsheet ID、密码写进 Flutter 源码；`AdminConfig` 仅所有者可编辑。
- App 成功登录后会在本机存**密码哈希**（非明文），用于旧设备本地验密、少打 Google。
