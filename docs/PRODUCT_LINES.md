# Lukice POS — 产品线与代码归属（2.0 / 4.0 / 5.0 / v1 / 6.0）

**用途：** 你报「哪条线出问题」，AI 只改对应目录；禁止默认 5.0、禁止用 A 线源码打 B 线包。

**Cursor 规则（自动记忆）：** [`.cursor/rules/product-lines-map.mdc`](../.cursor/rules/product-lines-map.mdc) · [`.cursor/rules/flutter-pos-origin.mdc`](../.cursor/rules/flutter-pos-origin.mdc)

---

## 源码真源（共同祖先）

**用户指定：** 各线现网工程均从 **`~/Downloads/flutter_pos-main`** 改出（Clean Architecture POS 原始 Flutter 工程）。

| 路径 | 角色 |
|------|------|
| **`~/Downloads/flutter_pos-main`** | **真源** — 查 lineage、恢复逻辑、对照架构时用 |
| `02_merchant_2.0/lukice_pos_p9/` | 2.0 现网（自真源 fork） |
| `04_merchant_4.0/merchant/` | 4.0 现网 |
| `05_merchant_5.0/merchant/` | 5.0 现网 |
| `~/Downloads/lukice_pos` | 旧本机拷贝，**不是**真源 |
| GitHub `jiangwei99115753-eng/lukice-pos-5.0` | 2026-08-17 备份，**不是**历史真源 |

---

## 一眼认版本（机上 / APK）

| 你看到的 | 产品线 | versionCode 轨 |
|---------|--------|----------------|
| 界面 **Lukice POS 2.0** 或 code **29*** | **2.0** | 9 位 `29{YYMMDD}s` |
| 界面 **Lukice POS 4.0** 或 code **41*** | **4.0** | 9 位 `41{YYMMDD}s` |
| 界面 **Lukice POS 5.0** 或 code **51*** | **5.0** | 9 位 `51{YYMMDD}s` |
| 包名 **com.lukice.pos.v4.api22** 或 code **61*** | **v1 / api22**（走 5.0 OTA 基础设施） | 9 位 `61{YYMMDD}s` |
| 管理端 APK 或 code **71*** | **管理端** | 9 位 `71{YYMMDD}s` |
| 预订 / 供应商双壳等未发布功能 | **6.0 预研**（未发版） | 尚无正式轨 |

**只认 versionCode** 判 OTA；versionName `5.0.2608180750`  alone 不会触发更新。  
打包号规则（年月日+时钟）：[`PACK_VERSION.md`](PACK_VERSION.md)。

---

## 总表：改哪里

| 线 | 商户 Flutter 源码 | 商户 GAS | 管理端 | Server | 打包入口 |
|----|-------------------|----------|--------|--------|----------|
| **2.0** | `~/Desktop/LukicePOS/02_merchant_2.0/lukice_pos_p9/` | `02_merchant_2.0/gas/` | — | — | `02_merchant_2.0/pack_upload/` |
| **4.0** | `~/Desktop/LukicePOS/04_merchant_4.0/merchant/` | `04_merchant_4.0/gas/` | **`06_admin_5.0/admin/`** | **`06_admin_5.0/server/`** | `04_merchant_4.0/pack_upload/`（只 arm64） |
| **5.0** | **`05_merchant_5.0/merchant/`** | **`05_merchant_5.0/gas/`** | **`06_admin_5.0/admin/`** | **`06_admin_5.0/server/`** | **`05_merchant_5.0/pack_upload/`** |
| **v1** | **`07_merchant_v1/merchant/`** | 现网仍走 **5.0 GAS**（共用 Web App） | — | — | **`07_merchant_v1/pack_upload/`** |
| **6.0 预研** | `05_merchant_5.0/wip_6.0/` | **尚无** | 未定 | 未定 | **禁止当 5.0 发版** |

---

## 易混名（必读）

| 名字 | 实际含义 | 不是 |
|------|----------|------|
| **`05_merchant_5.0/merchant/`**（原 `app_60/`） | **5.0 商户 Flutter 工程**（发 510xxxxx 包的唯一源码树） | ❌ 不是「产品 6.0」 |
| **`server60/`** | **已删**（2026-08-17） | ❌ 改 **`06_admin_5.0/server/`** |
| **根 `server/`、`admin_app/`** | **已删** | ❌ 改 **`06_admin_5.0/`** |
| **`05_merchant_5.0/admin/` · `server/`** | **已迁出**（2026-08-18） | ❌ 改 **`06_admin_5.0/admin/`** · **`server/`** |
| **`_archive/`**（`Desktop/LukicePOS`） | 3.0、V1 备份 | ❌ 非现网 |
| **`04_merchant_4.0/merchant/`** | **4.0 商户**（界面 4.0，API `AKfycbw5h55…`） | ❌ 不是 5.0；❌ 不是发 5.0 包的源 |
| **`07_merchant_v1/`** | **v1 / api22 商户**（SUNMI V1） | ❌ 不是 5.0；OTA 仍走 5.0 Web App |
| **Flutter SDK `^3.6.0`** | Dart/Flutter 工具链版本 | ❌ 与产品 6.0 无关 |

---

## 各线详情

### 2.0（现网，管理员测试线）

- **路径：** `/Users/jiang/Desktop/LukicePOS/02_merchant_2.0/`（Flutter：`lukice_pos_p9/`）
- **包名：** `com.lukice.pos`（与 4.0/5.0 的 `com.lukice.pos.v4` 不同）
- **Web App：** `AKfycbxgrs97…`
- **Drive：** `LukicePOS-Releases-2.0` · `1llIUoX1eES6-3kln1k1HTau7kXJyQUeU`
- **APK 前缀：** P9 `lukice_pos-p9-2.0-*`；手机 arm64 `lukice_pos-android-2.0-*`（只要这两份，不要胖包/linux）
- **Sheet / GAS：** `02_merchant_2.0/gas/`（`lukice_pos_p9/apps_script` 为 symlink）
- **分类：** `02_merchant_2.0/docs/CODEMAP.md`
- **Ubuntu：** 若有旧装，一般为历史路径；**新装 5.0 用 `lukice_pos_5`**
- **打包口令（单独目录）：** `Desktop/LukicePOS/02_merchant_2.0/pack_upload/`

### 4.0（现网主力商户）

- **路径：** `/Users/jiang/Desktop/LukicePOS/04_merchant_4.0`
  - 商户 Dart：**`merchant/`**（不是 `05_merchant_5.0/merchant`）
  - GAS：**`gas/`**（不是 5.0 `gas/`）
- **品牌：** `lib/core/app_brand.dart` → `Lukice POS 4.0`
- **Web App：** `AKfycbw5h55…`
- **Drive：** `LukicePOS-Releases-p9-4.0` · `1gWAQrQ3K_WQZQ0s_2Yh0KB9DwILk5jrU`
- **APK：** **只** `lukice_pos-android-4.0-*`（arm64）。**不再打** P9/v7a `lukice_pos-p9-4.0-*`。
- **versionCode：** 9 位 `41{YYMMDD}{seq}`（见 [`PACK_VERSION.md`](PACK_VERSION.md)）
- **打包口令（单独目录）：** `Desktop/LukicePOS/04_merchant_4.0/pack_upload/`（与 5.0 `05_merchant_5.0/pack_upload/`、2.0 `02_merchant_2.0/pack_upload/` 分开）
- **Ubuntu 安装目录（历史）：** `~/lukice_pos_4` · 二进制 `lukice_pos_4`

### 5.0（现网试点商户）

- **工作区根：** `/Users/jiang/Desktop/LukicePOS/05_merchant_5.0`（只含商户 + GAS + 打包）
- **管理端 / Server：** **`/Users/jiang/Desktop/LukicePOS/06_admin_5.0/`**（已从本目录迁出）
- **商户 Flutter：** **`merchant/`**（原 `app_60/`，唯一发 5.0 商户包源）
- **GAS：** `gas/Code.gs` / `Server50.gs` / `SheetOps.gs`（写桥仍给 06 Server 用，不拆）
- **Web App：** `AKfycbz9ci8uxhIqsiHGTw4wUPlwhOANDeQufcVn-owieUBYCE-7LQuLRNQIbh1jq6HIRkwtuA/exec`
- **Sheet：** `1RG6kucN03ackBblT-rlyz3FF2S6AmoGh3VRYWFYXCGc`
- **Drive：** `LukicePOS-Releases-5.0` · `1fp5apD_5WBrOrNBvlUqZC0KSsldo3g3A`
- **APK 前缀：** `lukice_pos-{p9|android}-5.0-*`
- **versionCode：** 9 位 `51{YYMMDD}{seq}`（见 [`PACK_VERSION.md`](PACK_VERSION.md)）
- **打包口令（单独目录）：** `05_merchant_5.0/pack_upload/`
- **品牌：** `merchant/lib/core/app_brand.dart` → `Lukice POS 5.0`
- **Ubuntu 商户：** `~/lukice_pos_5` · 二进制 `lukice_pos_5` · U 盘一键 `Ventoy/APK/install_ubuntu_pos_5.sh`
- **Ubuntu 管理端：** `~/lukice_pos_admin` → Server `:8090`

**与 4.0 `merchant/lib/` 的关系：** 两条分叉；5.0 发版 **必须 rsync/编译 5.0 `merchant/`**，禁止只同步 `04_merchant_4.0/merchant/`。

### v1 / SUNMI api22（现网；源码已从 5.0 分出）

- **工作区根：** `/Users/jiang/Desktop/LukicePOS/07_merchant_v1/`
- **设备：** SUNMI V1-B18（Android **5.1 / API 22**，v7a）
- **包名：** `com.lukice.pos.v4.api22`
- **源码：** `07_merchant_v1/merchant/`（**禁止**用 5.0 `merchant/` 打 v1）
- **打包口令：** `07_merchant_v1/pack_upload/`（`bash pack.sh`；Ubuntu + `flutter-api22`）
- **历史上怎么装上的：** USB `adb install`（`setup_v1_device.sh`）。脚本以前**只改包名**，APK 仍是 minSdk 23，所以后来 OTA 下载成功、安装秒关。
- **Web App / Drive 夹：** 仍与 5.0 共用（机上 URL 已写死）；**文件名前缀** `lukice_pos-api22-5.0-*`（短名必传）
- **versionCode：** 9 位 `61{YYMMDD}{seq}`（作废 52 轨；见 [`PACK_VERSION.md`](PACK_VERSION.md)）
- **客户端 OTA：** `platform=api22`（禁止当 `p9`）
- **全文：** [`../../07_merchant_v1/docs/V1_API22_OTA.md`](../../07_merchant_v1/docs/V1_API22_OTA.md)

### 6.0（预研，未发版 — Ubuntu 上未完成）

**尚无独立产品目录、无 GAS、无 OTA 轨、无正式 versionCode。**

当前在 **`wip_6.0/merchant/`**（未接路由或 GAS 无 action）：

| 路径 | 内容 |
|------|------|
| `presentation/screens/booking/` | 预订 UI（未注册路由） |
| `data/datasources/remote/booking_remote_datasource.dart` | 预订 API 客户端 |
| `presentation/providers/shell/` | merchant / supplier 双壳 |
| `domain/entities/app_user_entity.dart` | `canSupplier`、`dispatchKind` 等字段 |

**规则：** 用户说「6.0」→ 只改上述 WIP + 将来新建的 `6.0` 目录；**禁止**把 6.0 功能打进 `*-5.0-*` 发版包，除非用户明确说「6.0 上线」。

**4.0 `merchant/lib/` 已有、5.0 合并时需指明版本：** 支出多币种 `cash_currency.dart` 等 — 属 4.0 领先，不是 6.0。

---

## OTA / 上传（分线）

只走各线 `pack_upload/`（`pack-all-lines.mdc`）。

| 线 | 目录 |
|----|------|
| 2.0 | `02_merchant_2.0/pack_upload/` |
| 4.0 | `04_merchant_4.0/pack_upload/` |
| 5.0 | `05_merchant_5.0/pack_upload/` |
| v1 | `07_merchant_v1/pack_upload/` |

---

## 报障 → 改代码 速查

```
用户说「2.0」     → LukicePOS/02_merchant_2.0/lukice_pos_p9
用户说「4.0」     → LukicePOS/04_merchant_4.0/merchant + gas/
用户说「5.0 商户」→ LukicePOS/05_merchant_5.0/merchant/ (+ gas/ 若 API)
用户说「5.0 管理端/server」→ 06_admin_5.0/admin/ 或 server/
用户说「v1 / api22 / V1」→ LukicePOS/07_merchant_v1/merchant/ + pack_upload/
用户说「6.0」     → 05_merchant_5.0/wip_6.0/；不发 5.0 OTA
用户说「Ubuntu POS」→ 先问界面是 4.0 还是 5.0，再选 lukice_pos_4 或 lukice_pos_5 源
```

**「已是最新」：** 先认机上 versionCode 轨 → 再查对应 Drive 夹；禁止默认当 5.0。

---

## 历史错误（禁止再犯）

1. 用 **`04_merchant_4.0/merchant/`** 打 **5.0** Linux/APK → Ubuntu 显示 4.0。
2. 把 **`merchant/`**（原 `app_60/`）当成 **产品 6.0** 或反过来忽略它才是 **5.0 商户源**。
3. 5.0 APK 丢进 4.0 Drive 夹，或 4.0 手机用 5.0 Web App 查更新。
4. 商户未 pin Kotlin 2.2 就 `flutter build`；或对管理端（仍 1.8.22）误跑 pin；或对 **v1** 误跑 pin（v1 用 Ubuntu Kotlin 2.0.21）。见 `pack-all-lines.mdc`。

---

*最后更新：2026-08-18（v1 分出至 `07_merchant_v1`）*
