# Telpo P9 热敏打印实现分析

日期：2026-07-30  
设备：`192.168.1.8:5555`（`ro.device.features` 含 `printer`）  
分析对象：`PosWebPrinter.apk` + `framework.jar` 字符串 + `libusb_printer*.so` / `libtelpo_serial.so`  
更新：补充实机探针——Manager **两参构造、无 getInstance**；仅 `createPackageContext(PosWebPrinter)` **不够**；独立 `EscPos(Context).EscPosCommandExe(byte[])`。

---

## 1. 结论（给 Lukice POS）

**正确打印路径是走系统 Binder 服务 `ThermalPrinter`，不要直接写 tty，也不要启动 AutomationTest。**

| 层级 | 类 / 服务 | 作用 |
|------|-----------|------|
| 推荐构造 | `ServiceManager` → `IThermalPrinterService.Stub.asInterface` → **`new ThermalPrinterServiceManager(ctx, service)`** | **唯一可靠入口**（无 `getInstance(Context)`） |
| 备选 App API | `com.common.apiutil.printer.UsbThermalPrinter` | 需 ClassLoader 能加载 framework 的 `UsbPrinterManager` |
| Binder 接口 | `com.common.sdk.thermalprinter.IThermalPrinterService` | AIDL Stub/Proxy |
| 服务名 | **`ThermalPrinter`**（`service list`） | `ServiceManager.getService("ThermalPrinter")` |
| EscPos 独立类 | `com.common.sdk.thermalprinter.escpos.EscPos` | `new EscPos(Context).EscPosCommandExe(byte[])` |
| 字体服务 | `telpofont` → `IFontService` | 点阵字体 |
| Native | `libusb_printer(_android).so`：`Prn_*` / `usb_printer_*` | USB 通道实际出纸 |
| 电源 | `/dev/telpoio`、gpio `printer_power` / `telpoio/power_status` | **由 `start()`/`stop()` 管，勿裸写** |

Lukice `MainActivity.kt` 反射 `UsbThermalPrinter` 的方法序列方向正确；若落到 `UsbThermalPrinter_NEW` 或仅靠 PosWebPrinter 的 package context，会在 `start()` 失败（见 §1.1）。

---

## 1.1 准确 Binder 构造路径（实机探针纠正）

### 关键事实

| 错误假设 | 实机/签名真相 |
|----------|----------------|
| `ThermalPrinterServiceManager.getInstance(Context)` | **不存在**。构造器是 **`(Context, IThermalPrinterService)`** |
| 只 `createPackageContext("com.pos.poswebprinter")` 再反射 `UsbThermalPrinter_NEW` | **不够**。`start()` 加载 `com.common.sdk.printer.UsbPrinterManager`（framework）→ 外来 ClassLoader 常 `ClassNotFoundException` → `InternalErrorException` |
| EscPos 只能挂在 `UsbThermalPrinter` | framework 另有：`new EscPos(Context).EscPosCommandExe(byte[])` |

### 正确构造（必须显式拿 Binder）

```java
IBinder binder = ServiceManager.getService("ThermalPrinter");
IThermalPrinterService service =
    IThermalPrinterService.Stub.asInterface(binder);
ThermalPrinterServiceManager mgr =
    new ThermalPrinterServiceManager(context, service);  // 两参；无 getInstance
// 随后 mgr.start() / reset / addString / printString / EscPosCommandExe / stop
```

Kotlin 反射等价：

```kotlin
val sm = Class.forName("android.os.ServiceManager")
val raw = sm.getMethod("getService", String::class.java)
    .invoke(null, "ThermalPrinter") as android.os.IBinder

val stubClz = Class.forName(
    "com.common.sdk.thermalprinter.IThermalPrinterService\$Stub"
)
val service = stubClz.getMethod("asInterface", android.os.IBinder::class.java)
    .invoke(null, raw)

val mgrClz = Class.forName(
    "com.common.sdk.thermalprinter.ThermalPrinterServiceManager"
)
val iface = Class.forName(
    "com.common.sdk.thermalprinter.IThermalPrinterService"
)
val mgr = mgrClz.getConstructor(
    android.content.Context::class.java,
    iface
).newInstance(context, service)
```

### 为何 PosWebPrinter 包上下文不够

```
UsbThermalPrinter_NEW.start()
  → Class.forName("com.common.sdk.printer.UsbPrinterManager")  // framework.jar
  → PosWebPrinter / 第三方 App ClassLoader 找不到
  → ClassNotFoundException
  → InternalErrorException
```

DEX 证据：`PosWebPrinter.apk` 含字符串 `com.common.sdk.printer.UsbPrinterManager`、`InternalErrorException`、`com.common.sdk.thermalprinter.ThermalPrinterServiceManager`。

因此：

1. 必须能解析 framework 中的 `IThermalPrinterService` / `ThermalPrinterServiceManager`（及可选 `EscPos` / `UsbPrinterManager`）；或  
2. 直接按上面 **getService → asInterface → new Manager(ctx, service)**；且  
3. **不要指望**「只 `createPackageContext(PosWebPrinter)`」就能完整打印——**没有 ThermalPrinter Binder + framework 类可见性则不足**。

---

## 2. 调用链（文本）

```
Lukice POS (Flutter MethodChannel)
  └─ 推荐：显式 Binder（勿 getInstance；勿仅 PosWebPrinter context）
       ├─ ServiceManager.getService("ThermalPrinter")
       ├─ IThermalPrinterService.Stub.asInterface(binder)
       └─ new ThermalPrinterServiceManager(context, service)   // 两参构造
            ├─ start() / stop() / reset / addString / printString / EscPosCommandExe …
            └─ Binder → ThermalPrinterService
                 ├─ EscPos 引擎；或独立 new EscPos(ctx).EscPosCommandExe(bytes)
                 ├─ 字体 telpofont / /system/tpfonts/*.tpfnt
                 └─ JNI libusb_printer*.so → Prn_* / usb_printer_* → /dev/bus/usb

  └─ 备选：UsbThermalPrinter（apiutil，需 framework 可见 UsbPrinterManager）
       ※ UsbThermalPrinter_NEW + 仅 createPackageContext(PosWebPrinter)
         → ClassNotFound(UsbPrinterManager) → InternalErrorException
```

`PosWebPrinter` 的 `MyPrintService` 是系统 `PrintService` 插件（位图路径）。收银小票应直接走 Binder Manager，不必走 PrintService。

---

## 3. 调用链（Mermaid）

```mermaid
flowchart TD
  A[Lukice POS] --> S["ServiceManager.getService ThermalPrinter"]
  S --> AI["IThermalPrinterService.Stub.asInterface"]
  AI --> C["new ThermalPrinterServiceManager ctx, service"]
  C -->|start/stop/print| F[ThermalPrinterService]
  A -.可选.-> E2["new EscPos ctx .EscPosCommandExe"]
  E2 --> F
  A -.易失败.-> B["UsbThermalPrinter_NEW via PosWebPrinter context"]
  B -.->|ClassNotFound UsbPrinterManager| X[InternalErrorException]
  F --> G[EscPos 引擎]
  F --> H[IFontService / tpfonts]
  F --> I[libusb_printer.so Prn_*]
  I --> J["/dev/bus/usb"]
  C -.上电.-> K["/dev/telpoio + gpio printer_power"]
  F -.上电.-> K
```

---

## 4. 文本打印：精确方法序列

在已构造的 `ThermalPrinterServiceManager`（或 framework 可见的 `UsbThermalPrinter`）上：

```text
1. ServiceManager.getService("ThermalPrinter")
2. IThermalPrinterService.Stub.asInterface(binder)
3. new ThermalPrinterServiceManager(context, service)
4. start()                          // 上电 + 打开会话
5. reset()
6. setGray(int)                     // 常用 5~7
7. setAlgin(int)                    // 0左 / 1中 / 2右（拼写 Algin）
8. （可选）setBold / setFontSize / enlargeFontSize / setLeftIndent / setLineSpace …
9. addString(String)                // 可多次
10. printString()                   // 或 printStringAndWalk()
11. walkPaper(int)                  // 若未用 printStringAndWalk
12. stop()                          // finally 必调
```

状态：`checkStatus()`（缺纸/过热等 → `NoPaperException` / `OverHeatException` / `LowPowerException`）。

---

## 5. EscPos 字节：精确方法序列

### 路径 A — Manager / UsbThermalPrinter（需先 start）

```text
1. 按 §1.1 构造 ThermalPrinterServiceManager(ctx, service)
2. start()
3. reset()
4. EscPosCommandExe(byte[] escpos)
5. （可选）walkPaper(n)
6. stop()
```

### 路径 B — framework 独立 EscPos 类（实机确认）

```text
1. new com.common.sdk.thermalprinter.escpos.EscPos(context)
2. esc.EscPosCommandExe(byte[])
```

仍建议保证上电/会话有效（通常先 Manager.`start()`）。**不要**只靠 PosWebPrinter package context。

framework 线索：`EscPos` / `EscPosCom` / `EscPosUtil`；`EscPosESCINIT`、`EscPosESCWalkPaper`、`EscPosGSPrintBarcore`、`EscPosGSPrinterQcode` 等；Manager 侧 `getEscPosData` / `getEscPosFlag` / `getEscPosType`。

---

## 6. PosWebPrinter：MyPrintService 流程

```text
MyPrintService.onCreatePrinterDiscoverySession → MyPrintDiscoverySession
MyPrintService.onPrintJobQueued
  → checkPrinter / funcPrinterConnect
  → 文档转位图 → UsbThermalPrinter_NEW.start → printLogo/printString → stop
MyPrintService.onRequestCancelPrintJob
```

| 类 | 说明 |
|----|------|
| `com.pos.poswebprinter.UsbThermalPrinter_NEW` | 内嵌封装；**外来 context 下 start 易因 UsbPrinterManager 失败** |
| `com.common.apiutil.printer.UsbThermalPrinter` | 通用 API（需 framework 类可见） |
| `com.common.apiutil.printer.NewUsbThermalPrinter` | 新版 API |
| `com.telpo.tps550.api.printer.UsbThermalPrinter` | 旧包名兼容 |
| `com.common.apiutil.printer.ThermalPrinter` | 串口路径（含 `printerPowerOn/Off`） |

---

## 7. Binder / framework 证据

`notes/services.txt`：

```text
ThermalPrinter: [com.common.sdk.thermalprinter.IThermalPrinterService]
telpofont:      [com.common.sdk.thermalprinter.IFontService]
```

`framework.jar` strings：`ThermalPrinterServiceManager`、`IThermalPrinterService$Stub$Proxy`、`addString`/`printString`/`EscPosCommandExe`、`THERMALPRINTER_SERVICE`。

---

## 8. Native 库分析

### `libusb_printer.so` / `libusb_printer_android.so`

- `usb_printer_init/write/read/exit`；`Prn_Init`/`Prn_Start`/`Prn_Str`/`Prn_Exit`/…
- 路径偏向 `/dev/bus/usb`；字体 `/system/tpfonts/telpo*.tpfnt`
- **无** `SetPrinterPower` 符号（电源在 Java/sysfs/telpoio）

### `libtelpo_serial.so`

- JNI `TelpoSerial.open` / `serial_open` / `close`

### `libprinter_font.so`

- `register_android_printer_UsbprinterService` → 依赖 `libusb_printer_android.so`

### 设备节点

```text
/dev/telpoio     存在（电源/IO）
/dev/ttyS0..S2   存在（勿未上电裸写）
```

电源字符串（**禁止 App 直接 echo**）：`/sys/class/gpio-ctrl/printer_power/enable`、`print_pow/ctrl`、`echo 3|4 > /sys/class/telpoio/power_status`；广播 `com.telpo.printer.thermalprinter.start|stop`。

---

## 9. 禁止事项（What NOT to do）

1. **不要启动 AutomationTest**（或其它厂测 APK）——会关 WiFi / 打乱外设电源。  
2. **不要未 `start()` 就写 `/dev/ttyS*`**。  
3. **不要 App 直接 echo sysfs/telpoio 电源节点**。  
4. **不要无必要 pull 完整 38MB framework.jar**（用 strings|grep）。  
5. **不要漏调 `stop()`**。  
6. **不要依赖 PosWebPrinter PrintService 做收银小票**。  
7. **不要以为 `createPackageContext("com.pos.poswebprinter")` 就够**——缺 `UsbPrinterManager` → `InternalErrorException`；**必须有 ThermalPrinter Binder**。  
8. **不要调用不存在的 `ThermalPrinterServiceManager.getInstance(Context)`**——用 getService → asInterface → `new Manager(ctx, service)`。

---

## 10. Lukice 推荐伪代码

```kotlin
// === 正确：显式 Binder + 两参 Manager（无 getInstance）===
val binder = ServiceManager.getService("ThermalPrinter")
val service = IThermalPrinterService.Stub.asInterface(binder)
val mgr = ThermalPrinterServiceManager(context, service)

mgr.start()
try {
  mgr.reset()
  mgr.setGray(7)
  mgr.setAlgin(0)
  mgr.addString(text)
  mgr.printString()
  mgr.walkPaper(80)
} finally {
  mgr.stop()
}

// EscPos — Manager
mgr.start()
try {
  mgr.reset()
  mgr.EscPosCommandExe(bytes)
} finally {
  mgr.stop()
}

// EscPos — 独立类
// EscPos(context).EscPosCommandExe(bytes)
```

**避免：** 仅 `createPackageContext("com.pos.poswebprinter")` + `UsbThermalPrinter_NEW.start()`。

---

## 11. 本地产物清单

| 路径 | 说明 | 状态 |
|------|------|------|
| `apk/PosWebPrinter.apk` | ~13MB | 已有 |
| `apk/OSService_A14.apk` / `omc_service_osapi.apk` / `AutomationTest.apk` | 存档；**勿跑 AutomationTest** | 已有 |
| `lib/libusb_printer.so` 等 4 个 so | Native | 已有 |
| `tpfonts/*.tpfnt` | 字体 | 已有 |
| `notes/framework_thermal_*.txt` / `services.txt` / `native_lib_*.txt` / `poswebprinter_dex_analysis.txt` / `dev_nodes.txt` | 证据 | 已有 |
| `notes/PRINT_ANALYSIS.md` | 本报告 | 已更新 |

---

## 12. 十行摘要：正确打印路径

1. `ServiceManager.getService("ThermalPrinter")` 取 IBinder。  
2. `IThermalPrinterService.Stub.asInterface(binder)`。  
3. `new ThermalPrinterServiceManager(context, service)`（**两参**；**无** `getInstance(Context)`）。  
4. `start()` 上电开会话；`finally stop()`。  
5. 文本：`reset` → `setGray`/`setAlgin` → `addString` → `printString`。  
6. 字节：Manager.`EscPosCommandExe` 或 `new EscPos(ctx).EscPosCommandExe(bytes)`。  
7. 需要时 `walkPaper(n)`。  
8. 底层 → `ThermalPrinterService` → `libusb_printer` `Prn_*` → `/dev/bus/usb`。  
9. **仅** `createPackageContext(PosWebPrinter)` **不够**（缺 Binder/framework 类 → `UsbPrinterManager` CNFE → `InternalErrorException`）。  
10. **禁止** AutomationTest、**禁止** 未上电写 tty/sysfs。
