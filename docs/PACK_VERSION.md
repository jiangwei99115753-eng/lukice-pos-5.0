# 打包版本 — 年月日 + 时钟（2026-08-18 定稿）

时区：**Asia/Bangkok（UTC+7）**。  
OTA **只认 versionCode**：`remote > 机上` 才升。`versionName` 给人看，不参与能不能升。

Android `versionCode` 上限 `2100000000`。禁止 `YYMMDDHHmm` 当 code（10 位会炸）。

## 公式

```
versionName = {品牌}.{YYMMDDHHmm}          例 5.0.2608180750
versionCode = {轨2位}{YYMMDD}{seq}         9 位；seq=当日 0–9

base = int(f"{轨}{YYMMDD}0")
新 code = 若已占用已在今日 base 上 → 已占用+1
          否则 max(base, 已占用+1)
```

**各线（2026-11-16）：** `occupied = max(Drive 线前缀, tracker/pubspec, pack_upload/apk)` → `next = occupied + 1`。  
全空才用当日 `{轨}{YYMMDD}0`。商户线 Drive 读失败 → refuse。不扫 `build/` manifest。  
**5.0** 前缀只认 `lukice_pos-{p9|android}-5.0-*.apk` / `linux-5.0-*.zip`（禁止 api22）。  
**管理端**无商户 Drive，只认本机成品。旧「一天 10 包」硬停已废。

## 各线

| 线 | 品牌（versionName） | 轨 | 例 code（2026-08-18 第一包） | 地板 / 锚点 |
|----|---------------------|----|------------------------------|-------------|
| **2.0** | `1.0.YYMMDDHHmm` | **29** | `292608180` | 机上锚点 **29784481** |
| **4.0** | `4.0.YYMMDDHHmm` | **41** | `412608180` | 41000000 |
| **5.0** | `5.0.YYMMDDHHmm` | **51** | `512608180` | 51000000 |
| **v1** | `5.0.YYMMDDHHmm-api22` | **61** | `612608180` | 61000000 |
| **管理端** | `5.0.YYMMDDHHmm` | **71** | `712608180` | 与商户 51 分轨 |

认线仍看 **前缀**：`29*` / `41*` / `51*` / `61*` / `71*`。9 位仍以这些数字开头。

## 实现

| 线 | 脚本 |
|----|------|
| 2.0 | `02_merchant_2.0/pack_upload/next_version_code.py` |
| 4.0 | `04_merchant_4.0/pack_upload/next_version_40.py` |
| 5.0 | `05_merchant_5.0/pack_upload/next_version_50.py` |
| **v1** | `07_merchant_v1/pack_upload/next_version_50.py` |
| 管理端 | `06_admin_5.0/pack_upload/next_version_admin.py` |

## 禁止

- `time.time() // 60`（Unix 分钟）当 versionCode
- 只改 versionName 指望能 OTA
- 猜尾号；未问清机上完整 code 就上传
- 文件名里的 code 和 APK 内 `android:versionCode` 不一致（GAS 扫的是文件名）
- 把 A 线的号打进 B 线包
- 管理端用 51 轨（会和 5.0 商户撞眼；管理端固定 **71**）
