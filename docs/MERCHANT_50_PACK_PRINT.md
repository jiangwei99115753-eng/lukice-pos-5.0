# 5.0 商户 — 打包与内置打印（P9 / 手机）

**适用范围：** SUNMI P9、普通安卓手机。minSdk **23**。

源码：`05_merchant_5.0/merchant/`。打包：`05_merchant_5.0/pack_upload/`。

---

## 认线（必须先对）

| 项 | 5.0 普通商户 |
|----|-------------|
| 界面品牌 | Lukice POS **5.0** |
| 包名 | `com.lukice.pos.v4` |
| versionCode 轨 | **51**（9 位 `51{YYMMDD}{seq}`） |
| versionName | `5.0.YYMMDDHHmm` |
| OTA Web App | `AKfycbz9ci8…` |
| Drive 夹 | `LukicePOS-Releases-5.0` · `1fp5apD_5WBrOrNBvlUqZC0KSsldo3g3A` |

**禁止**用 4.0 夹、4.0 Web App、2.0 脚本打 5.0 包。

---

## 打包

入口只走 [`pack_upload/README.md`](../pack_upload/README.md)：

```bash
cd /Users/jiang/Desktop/LukicePOS/05_merchant_5.0/pack_upload

TARGET=p9 bash release_android_50.sh      # lukice_pos-p9-5.0-*
TARGET=phone bash release_android_50.sh   # lukice_pos-android-5.0-*
# TARGET=both  → 同一 versionCode 连打 P9 + 手机两份
```

| TARGET | ABI | 产物前缀 | OTA `platform` |
|--------|-----|----------|----------------|
| `p9` | armeabi-v7a | `lukice_pos-p9-5.0-*` | `p9` |
| `phone` | arm64 | `lukice_pos-android-5.0-*` | `android` |

版本号规则：[`PACK_VERSION.md`](PACK_VERSION.md)（Asia/Bangkok，年月日+时钟；**禁止 Unix 分钟**）。

tracker：`releases/merchant.version`。

---

## Kotlin（5.0 商户必守）

- **编译链：Kotlin 2.2.0**（不是 1.8，也不是 V1 那套 2.0.21）。
- 每次 `flutter build apk` **前**跑 `pack_upload/pin_kotlin_22.py`（`release_android_50.sh` 已内嵌）。
- JDK：`~/Downloads/lukice_pos/.jdk17/jdk-17.0.20+8/Contents/Home`（或工程内 `.jdk17`）。

**第一次出现：**

```text
metadata is 2.2.0, expected version is 1.8.0
```

→ **立刻停**，不要 pin / clean / 再打。见 `.cursor/rules/android-kotlin-pin.mdc`。

**禁止**对 5.0 商户跑管理端那套 Kotlin 1.8.22。

---

## OTA

| 项 | 值 |
|----|-----|
| 判定 | `remote.versionCode > 机上 code` |
| P9 扫前缀 | `lukice_pos-p9-5.0-*` |
| 手机扫前缀 | `lukice_pos-android-5.0-*` |
| 上传 | GCS → Web App `import50Releases` → 5.0 夹 |

验 OTA：

```bash
cd pack_upload
bash verify_ota.sh p9 51000000        # P9
bash verify_ota.sh android 51000000   # 手机
```

---

## 内置打印（ThermalPrinter — P9 / 手机 / V1 同路径）

### 硬件 / 服务

内置热敏走系统 Binder（V1 与 P9 **同代码路径**）：

```text
ServiceManager.getService("ThermalPrinter")
  → ThermalPrinterServiceManager
  → IThermalPrinterService
```

实现：`merchant/android/.../MainActivity.kt`

### 乱码 / 对齐（共用）

- **乱码：** 不送 raw ESC/POS；`decodeEscPosAsText`（UTF-8 → GB18030）→ `addString` + `printString`
- **居中：** 行首 `<<C>>` → `setAlgin(1)`
- **加粗：** `<<EM>>` … `<</EM>>`
- **Logo：** `printLogo` / `printLogoRaw(left=0)`；暗底反色

### Flutter 侧

- MethodChannel：`com.lukice.pos.v4/built_in_printer`
- 默认前台：**内置打印机**（`printer_repository_impl.dart` · id `built-in`）
- 方法：`isAvailable` · `printText` · `printReceipt` · `printBytes`

### 设置界面

设置 → 打印机。内置项显示 **「内置打印机」**（不再写 P9）；可另配网络 / USB / 蓝牙。

### 远程调试（无需重装）

```bash
adb shell am start -n com.lukice.pos.v4/.MainActivity \
  -a com.lukice.pos.v4.ACTION_PRINT_TEST --ei font_size 2 --ez logo true
```

---

## 禁止

- 把 5.0 工程默认 `minSdk` 改成 22
- 用 4.0 / 2.0 脚本打 5.0 包

*整理：2026-08-18*
