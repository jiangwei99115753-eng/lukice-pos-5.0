# Lukice POS — 产品线与代码归属（2.0 / 4.0 / 5.0 / v1 / 6.0）

**用途：** 你报「哪条线出问题」，AI 只改对应目录；禁止默认 5.0、禁止用 A 线源码打 B 线包。

**Cursor 规则（自动记忆）：** [`.cursor/rules/product-lines-map.mdc`](../.cursor/rules/product-lines-map.mdc)

---

## 一眼认版本（机上 / APK）

| 你看到的 | 产品线 | versionCode 轨 |
|---------|--------|----------------|
| 界面 **Lukice POS 2.0** 或 code **29xxxxxx** | **2.0** | ~297xxxxx |
| 界面 **Lukice POS 4.0** 或 code **41xxxxxx** | **4.0** | 41000000+ |
| 界面 **Lukice POS 5.0** 或 code **51xxxxxx** | **5.0** | 51000000+ |
| 包名 **com.lukice.pos.v4.api22** 或 code **61xxxxxx** | **v1 / api22**（走 5.0 OTA 基础设施） | 61000000+ |
| 预订 / 供应商双壳等未发布功能 | **6.0 预研**（未发版） | 尚无正式轨 |

**只认 versionCode** 判 OTA；versionName `5.0.260817`  alone 不会触发更新。

---

## 总表：改哪里

| 线 | 商户 Flutter 源码 | 商户 GAS | 管理端 | Server | 打包入口 |
|----|-------------------|----------|--------|--------|----------|
| **2.0** | `~/Desktop/lukice_pos/lukice_pos_p9/` | 同目录 `apps_script/` | — | — | `tool/build_p9.sh` |
| **4.0** | `~/Desktop/lukice_pos_p9_4.0/lib/` + 根 `android/` | `lukice_pos_p9_4.0/apps_script/` | **`apps_script_5.0/admin_app/`** | **`apps_script_5.0/server/`** | `tool/build_p9.sh` / `tool/build_android_release.sh` |
| **5.0** | **`apps_script_5.0/app_60/`** | **`apps_script_5.0/*.gs`** | **`apps_script_5.0/admin_app/`** | **`apps_script_5.0/server/`** | `server/scripts/release_android_50.sh` 等 |
| **v1** | 同 **5.0** `app_60/`（api22 变体） | 同 **5.0** GAS | — | — | `app_60/tool/build_api22_apk.sh` |
| **6.0 预研** | **`apps_script_5.0/wip_6.0/merchant/`**（见下 §6.0） | **尚无** | 未定 | 未定 | **禁止当 5.0 发版** |

---

## 易混名（必读）

| 名字 | 实际含义 | 不是 |
|------|----------|------|
| **`app_60/`** | **5.0 商户 Flutter 工程**（发 510xxxxx 包的唯一源码树） | ❌ 不是「产品 6.0」 |
| **`server60/`** | **已删**（2026-08-17） | ❌ 改 **`apps_script_5.0/server/`** |
| **根 `server/`、`admin_app/`** | **已删**；见 `server.MOVED.md` | ❌ 改 **`apps_script_5.0/`** 内对应目录 |
| **`_archive/`**（`Desktop/LukicePOS`） | 3.0、V1 备份 | ❌ 非现网 |
| **`lukice_pos_p9_4.0/lib/`** | **4.0 商户**（界面 4.0，API `AKfycbw5h55…`） | ❌ 不是 5.0；❌ 不是发 5.0 包的源 |
| **`apps_script_5.0/` 工作区** | 5.0 全家桶（GAS + server + admin + app_60） | ❌ 不等于整个 monorepo |
| **Flutter SDK `^3.6.0`** | Dart/Flutter 工具链版本 | ❌ 与产品 6.0 无关 |

---

## 各线详情

### 2.0（现网，管理员测试线）

- **路径：** `/Users/jiang/Desktop/lukice_pos/lukice_pos_p9`
- **包名：** `com.lukice.pos`（与 4.0/5.0 的 `com.lukice.pos.v4` 不同）
- **Web App：** `AKfycbxgrs97…`
- **Drive：** `LukicePOS-Releases-2.0` · `1llIUoX1eES6-3kln1k1HTau7kXJyQUeU`
- **APK 前缀：** `lukice_pos-p9-2.0-*`（android 同前缀）
- **Sheet / GAS：** 2.0 独立表与脚本（在 `lukice_pos_p9/apps_script/`）
- **Ubuntu：** 若有旧装，一般为历史路径；**新装 5.0 用 `lukice_pos_5`**

### 4.0（现网主力商户）

- **路径：** `/Users/jiang/Desktop/lukice_pos_p9_4.0`
  - 商户 Dart：**根目录 `lib/`**（不是 `apps_script_5.0/app_60`）
  - GAS：**`apps_script/`**（不是 `apps_script_5.0/Code.gs`）
- **品牌：** `lib/core/app_brand.dart` → `Lukice POS 4.0`
- **Web App：** `AKfycbw5h55…`
- **Drive：** `LukicePOS-Releases-p9-4.0` · `1gWAQrQ3K_WQZQ0s_2Yh0KB9DwILk5jrU`
- **APK：** 手机 `lukice_pos-android-4.0-*`；P9 `lukice_pos-p9-4.0-*`
- **versionCode：** 41xxxxxx
- **Ubuntu 安装目录（历史）：** `~/lukice_pos_4` · 二进制 `lukice_pos_4`

### 5.0（现网试点 + 管理端/server 主开发线）

- **工作区根：** `/Users/jiang/Desktop/lukice_pos_p9_4.0/apps_script_5.0`
- **商户 Flutter：** **`app_60/`**（唯一发 5.0 商户包源）
- **GAS：** 根目录 `Code.gs` / `Server50.gs` / `SheetOps.gs`
- **Web App：** `AKfycbz9ci8uxhIqsiHGTw4wUPlwhOANDeQufcVn-owieUBYCE-7LQuLRNQIbh1jq6HIRkwtuA/exec`
- **Sheet：** `1RG6kucN03ackBblT-rlyz3FF2S6AmoGh3VRYWFYXCGc`
- **Drive：** `LukicePOS-Releases-5.0` · `1fp5apD_5WBrOrNBvlUqZC0KSsldo3g3A`
- **APK 前缀：** `lukice_pos-{p9|android}-5.0-*`
- **versionCode：** 51xxxxxx
- **品牌：** `app_60/lib/core/app_brand.dart` → `Lukice POS 5.0`
- **Ubuntu 商户：** `~/lukice_pos_5` · 二进制 `lukice_pos_5` · U 盘一键 `Ventoy/APK/install_ubuntu_pos_5.sh`
- **Ubuntu 管理端：** `~/lukice_pos_admin` → Server `:8090`

**与 4.0 monorepo `lib/` 的关系：** 两条分叉；5.0 发版 **必须 rsync/编译 `app_60`**，禁止只同步 `lukice_pos_p9_4.0/lib/`。

### v1 / SUNMI api22（现网，OTA 走 5.0 基础设施）

- **设备：** SUNMI V1-B18
- **包名：** `com.lukice.pos.v4.api22`
- **源码：** 同 `app_60/` + `tool/build_api22_apk.sh`
- **Web App / Drive 夹：** 同 5.0；**文件名前缀** `lukice_pos-api22-5.0-*`
- **versionCode：** 61xxxxxx（地板 61000000；作废 52 轨）
- **客户端 OTA：** `platform=api22`（禁止当 `p9`）

### 6.0（预研，未发版 — Ubuntu 上未完成）

**尚无独立产品目录、无 GAS、无 OTA 轨、无正式 versionCode。**

当前 WIP 位于 **`apps_script_5.0/wip_6.0/merchant/`**（2026-08-17 自 `app_60/lib/` 迁出）：

| 路径 | 内容 |
|------|------|
| `wip_6.0/merchant/presentation/screens/booking/` | 预订 UI（未注册路由） |
| `wip_6.0/merchant/data/datasources/remote/booking_remote_datasource.dart` | 预订 API 客户端 |
| `wip_6.0/merchant/presentation/providers/shell/` | merchant / supplier 双壳 |
| `app_60/.../app_user_entity.dart` | `canSupplier`、`dispatchKind` 等字段（JSON 前向兼容，仍留 5.0 树） |

**规则：** 用户说「6.0」→ 只改上述 WIP + 将来新建的 `6.0` 目录；**禁止**把 6.0 功能打进 `*-5.0-*` 发版包，除非用户明确说「6.0 上线」。

**`app_60` 里缺、但 4.0 `lib/` 已有（合并时需指明版本）：** 支出多币种 `cash_currency.dart` 等 — 属 4.0 monorepo 领先，不是 6.0。

---

## OTA / 上传（分线）

详见 [`.cursor/rules/ota-update-lines.mdc`](../.cursor/rules/ota-update-lines.mdc) 与 [`.cursor/rules/ota-upload-paths.mdc`](../.cursor/rules/ota-upload-paths.mdc)。

| 线 | 上传方式 |
|----|----------|
| 2.0 | clasp 用户 OAuth → 2.0 夹 |
| 4.0 | clasp → `1gWAQrQ3…`（SA 不能写） |
| 5.0 | GCS + `import50Releases` → `1fp5apD…` |
| v1 | 同 5.0 夹，前缀 `api22` |

### 4.0 商户打包（从 monorepo 根 `lukice_pos_p9_4.0/` 执行）

| 目标 | 命令 | 源码 | 上传 |
|------|------|------|------|
| P9 APK | `./tool/build_p9.sh` | 根 `lib/` + `android/` | clasp → `1gWAQrQ3…` |
| 手机 APK | `./tool/build_android_release.sh` | 同上 | 同上 |
| Linux | `bash ~/lukice_pos_4/tool/build_linux_release.sh` | Ubuntu 上 `~/lukice_pos_4` | clasp → 同上 |

共用 **`tool/release_env_40.sh`**：相对 JDK、`apps_script_5.0/server/scripts/pin_kotlin_22.py`、拒绝 2.0/5.0 Web App URL。

### 5.0 商户打包（标准入口，均从 `apps_script_5.0/` 执行）

| 目标 | 命令 | 源码树 |
|------|------|--------|
| P9 APK | `TARGET=p9 bash server/scripts/release_android_50.sh` | `app_60/` |
| 手机 APK | `TARGET=phone bash server/scripts/release_android_50.sh` | `app_60/` |
| P9+手机同 code | `TARGET=both bash server/scripts/release_android_50.sh` | `app_60/` |
| api22 | `bash server/scripts/release_api22_50.sh` | `app_60/` |
| Linux + Ubuntu | `bash server/scripts/release_linux_50.sh` | rsync **`app_60`** → `~/lukice_pos_5` |
| 全渠道 | `bash server/scripts/release_merchant_50_all.sh` | 同上 |
| U 盘 / 收尾 | `bash server/scripts/usb_merchant_50.sh` · `finish_merchant_50_ubuntu.sh` | `app_60/` |

脚本内 `WS` 一律 `$(dirname …)/../..` 相对定位，**不依赖** `/Users/jiang/Desktop/…` 绝对路径（symlink `lukice_pos_p9_4.0` 仍可用）。

---

## 报障 → 改代码 速查

```
用户说「2.0」     → lukice_pos/lukice_pos_p9
用户说「4.0」     → lukice_pos_p9_4.0/lib + apps_script/
用户说「5.0 商户」→ apps_script_5.0/app_60/ (+ 5.0 GAS 若 API)
用户说「5.0 管理端/server」→ apps_script_5.0/admin_app/ 或 server/
用户说「v1 / api22 / V1」→ app_60/ + build_api22_apk.sh
用户说「6.0」     → wip_6.0/merchant/；不发 5.0 OTA
用户说「Ubuntu POS」→ 先问界面是 4.0 还是 5.0，再选 lukice_pos_4 或 lukice_pos_5 源
```

**「已是最新」：** 先认机上 versionCode 轨 → 再查对应 Drive 夹；禁止默认当 5.0。

---

## 历史错误（禁止再犯）

1. 用 **`lukice_pos_p9_4.0/lib/`** 打 **5.0** Linux/APK → Ubuntu 显示 4.0。
2. 把 **`app_60`** 当成 **产品 6.0** 或反过来忽略它才是 **5.0 商户源**。
3. 5.0 APK 丢进 4.0 Drive 夹，或 4.0 手机用 5.0 Web App 查更新。
4. 未 pin Kotlin 就在任意线 `flutter build`（见 `android-kotlin-pin.mdc`）。

---

*最后更新：2026-08-17*
