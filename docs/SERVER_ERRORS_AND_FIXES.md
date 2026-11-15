# 5.0 服务器报错与修复记录

> **用途**：集中记录现网 VM / GAS / PG 上的报错、根因、修复方案与部署状态，供后期排查对照。  
> **工作区**：Server 源码 `06_admin_5.0/server/` · 管理端入口 [`../../06_admin_5.0/docs/README.md`](../../06_admin_5.0/docs/README.md) · **现网身份**：[`5.0_HANDOFF.md`](./5.0_HANDOFF.md)  
> **更新约定**：每次修完一项，在文末「修复履历」追加一行，并把对应问题的 **状态** 改为 `已修复` + 日期。

---

## 1. 现网组件速查

| 组件 | 位置 / 标识 |
|------|-------------|
| VM | GCP `lukice-wa-bridge` · `asia-southeast1-b` |
| Server | systemd `lukice-pos-server` · `:8090` · `/opt/lukice/server/dist/index.js` |
| WA 桥 | systemd `lukice-wa-bridge` · `:8080` |
| 健康检查 | **`/healthz`**、**`/readyz`**（不是 `/health`） |
| PG | `lukice_pos`（`ALLOW_SHARED_40_DB=true`，与 4.0 共库） |
| 5.0 Sheet | `1RG6kucN03ackBblT-rlyz3FF2S6AmoGh3VRYWFYXCGc` |
| GAS Web App | `AKfycbz9ci8…`（商户 + 管理写桥） |
| 错误汇聚 | Sheet `_PosAudit` → ingest → PG **`error_events`** |

---

## 2. 如何查报错（运维口令）

### 2.1 SSH 到 VM

```bash
gcloud compute ssh lukice-wa-bridge --zone=asia-southeast1-b
```

### 2.2 Server 进程与日志

```bash
systemctl status lukice-pos-server lukice-wa-bridge
curl -sS http://127.0.0.1:8090/healthz | jq .
curl -sS http://127.0.0.1:8090/readyz | jq '.sync[] | select(.source|startswith("5.0"))'
journalctl -u lukice-pos-server --since '24 hours ago' -p warning..alert --no-pager
journalctl -u lukice-wa-bridge --since '24 hours ago' --no-pager | grep -iE 'error|fail|closed|500'
ls -la /opt/lukice/server/dist/index.js   # 看部署时间
```

### 2.3 PG `error_events`（近 14 天 Top）

```bash
export $(grep -E '^DATABASE_URL=' /opt/lukice/server/.env | xargs)

psql "$DATABASE_URL" -c "
SELECT COALESCE(code,'?') AS code,
       LEFT(COALESCE(message,''),120) AS msg,
       COUNT(*)::int AS n
FROM error_events
WHERE at > NOW() - INTERVAL '14 days'
GROUP BY 1,2
ORDER BY n DESC
LIMIT 25;
"

psql "$DATABASE_URL" -c "
SELECT to_char(at AT TIME ZONE 'Asia/Bangkok','YYYY-MM-DD HH24:MI') AS t,
       source, code, LEFT(message,100) AS msg
FROM error_events
WHERE at > NOW() - INTERVAL '24 hours'
ORDER BY at DESC
LIMIT 30;
"
```

### 2.4 GAS 执行日志

Apps Script 编辑器 → **Executions**，按 action（`getMenu` / `uploadSale`）筛失败栈。

### 2.5 本地拉报错（Mac / Ubuntu，推荐）

**不是大工程**：报错已在 PG `error_events`；本地只需 **拉一份快照** 到工作区，不用每次 SSH 手打 SQL。

| 方式 | 何时用 |
|------|--------|
| **HTTP 导出** | Server 已部署 `GET /api/v1/ops/errors/export`（见 §8.7） |
| **SSH + psql 回退** | 新接口未部署时，脚本自动走 gcloud ssh |

**一次性配置**（`server/.env`，勿提交）：

```bash
GAS_SERVER_SHARED_SECRET=<与 VM / GAS 相同>
SERVER_PUBLIC_URL=http://34.143.144.52:8090
```

**拉取**（Mac 或 Ubuntu 均可）：

```bash
cd ../../06_admin_5.0/server
bash scripts/pull_error_events.sh
# 只读本地：
cat ../logs/error_events/summary.md
# 或 jq ../logs/error_events/latest.json
```

产物（已 `.gitignore`，不进 GitHub）：

| 文件 | 内容 |
|------|------|
| `logs/error_events/latest.json` | 完整 JSON（summary + recent + sync） |
| `logs/error_events/summary.md` | 人类可读 Top 码 + 最近 40 条 |
| `logs/error_events/snapshot_*.json` | 带时间戳归档 |

强制 SSH（不试 HTTP）：`USE_SSH=1 bash scripts/pull_error_events.sh`

---

## 3. 问题清单（2026-08-17 首次盘点）

> **Server 进程**：Aug 16 18:40 UTC 重启后 **active**，journal **无 err**；ingest 2.0/4.0/5.0 正常。  
> **主要问题在 GAS 业务层**（锁竞争、空指针、认证），不是 Node crash。

| ID | 优先级 | 状态 | 报错摘要 | 近 14d 次数 | 根因位置 |
|----|--------|------|----------|-------------|----------|
| **E01** | P0 | **已修复**（2026-08-17） | `getMenu fail` 锁超时（老挝语「有其它进程…」） | 39 | GAS：`getMenu`/`saveMenuPreferences` 只读；锁失败 **00410**；商户 3 次重试 |
| **E02** | P0 | **待修** | `uploadSale fail Cannot read properties of null` | 39 | GAS `Code.gs` → `uploadSale_()`（约 L1924）锁内读 Sheet/会话/设备 |
| **E03** | P0 | **部分修复** | `uploadSale` / `validateSession` / `checkRegistration` 锁超时 | 6+4+3 | 同 E01；观察 00410 替代 00001 |
| **E04** | P1 | **待修** | authenticate **101** / **121** / **102** / **127** | 18+8+2+2 | GAS 认证；账号密码或会话失效 |
| **E05** | P1 | **待修** | **124** localCredentialsMismatch | 14 | 商户本地缓存凭据与 Sheet Users 不一致 |
| **E06** | P1 | **待修** | **116** approveDevice | 10 | Devices 表未批准 / 机号冲突 |
| **E07** | P1 | **已部署**（2026-08-17） | PG 菜单 auto-push + Sheet **叠加** | — | `pushToSheet.ts` + `serverReplaceMenu_` overlay by code |
| **E08** | P1 | **架构债** | `ALLOW_SHARED_40_DB=true` 共库 warn | 每次启动 | `/opt/lukice/server/.env` · 未迁 `lukice_pos_50` |
| **E09** | P2 | **观察** | `5.0:RechargeLog` ingest last_ok **Aug 11** | — | Sheet 表可能已退役或无增量 |
| **E10** | P2 | **观察** | `5.0:_WhatsAppTargets` ingest last_ok **Aug 11** | — | 同上 |
| **E11** | P2 | **观察** | WA `closed code=500` / `Bad MAC` / closed session | 每日数次 | `lukice-wa-bridge` Baileys 自动重连 |
| **E12** | — | **非故障** | GET `/health`、`/api/v1/health` → 404 | — | 扫描器路径错误；应用 `/healthz` |
| **E13** | P2 | **已缓解** | `Unknown server action: getAdminConfig` | 3（Aug 8–9） | 历史 GAS 未部署 Server50；Aug 16 后无新记录 |
| **E14** | P2 | **已缓解** | `Unknown server action: import50Releases` | 4 | 历史 GAS 版本；本地 `Server50.gs` 已有 |
| **E15** | P2 | **待修** | 计费席位不存在（adjustBilling / rechargeMerchant） | 4+2 | GAS 计费与 Devices 席位不同步 |
| **E16** | P3 | **待修** | `saveMenuPreferences fail Cannot read properties of null` | 2 | GAS 菜单偏好读写 |
| **E18** | P0 | **已修复**（2026-08-17） | 菜单同步显示 **00001**（Ubuntu / v1） | — | 锁超时未映射 → 现 **00410** + 商户重试 |
| **E19** | P0 | **已修复**（2026-08-17 代码） | v1 菜单同步 **00005**（网络/超时） | — | getMenu **120s** + GAS 只读去锁；待 clasp + api22 发版 |
| **E20** | P1 | **已修复**（2026-08-17 代码） | v1 餐厅刷新出现 **按摩 p** 等非餐饮大类 | — | 餐厅白名单 j–o；餐厅菜单页尊重 **selectedGroupIds** |
| **E21** | P0 | **未修好**（2026-08-18） | v1 OTA **下载 OK、安装秒关** | 复现 | 现网 `61000004/05` **minSdk=23**，V1=API 22；见 [`07_merchant_v1/docs/V1_API22_OTA.md`](../../07_merchant_v1/docs/V1_API22_OTA.md) |

> **error_events 策略**：**不清历史**；新报错追加写入 PG，用于统计高频问题（见 §2.3 SQL）。

---

## 4. 修复方案（按 ID）

### E01 — GAS Script Lock 导致 getMenu 失败

**状态：已修复（2026-08-17）**

**操作摘要**

1. `getMenu_` / `saveMenuPreferences_`：`normalizeMenuSheet_({ writeBack: false })` — 读路径不写 Sheet。
2. `withScriptLock_`：`waitLock(30000)`，失败抛 **`00410`**（不再落老挝语裸错 → 00001）。
3. 商户 `syncMenu()`：对 00410 / 00122 / 00005 自动重试 3 次（900ms 递增）。
4. **`error_events` 不删除**，继续累积对比修复前后频率。

**验证**  
Ubuntu / v1 点「同步菜单」应显示 **00410**（繁忙可重试）或成功；`getMenu fail` + 老挝语锁超时应减少。

**部署**  
GAS clasp push + Web App deploy；商户 Linux rebuild（`rebuild_lukice_5.sh`）。

---

### E18 — 菜单同步显示 **00001**（Ubuntu 5.0 / v1）

**用户现象**  
点「同步菜单」长时间转圈或失败，界面显示 **Warning 00001**（未知错误）。

**00001 不是独立业务 bug，而是「拉菜单失败」的兜底码**

| 环节 | 说明 |
|------|------|
| **00001 定义** | `AppErrors.unknown` — 任意无法识别成 5 位业务码的错误都会落成 00001 |
| **真实失败** | GAS `getMenu` 在 `withScriptLock_` 内等待 Script Lock **超时**（与其它写操作抢锁：`replaceMenu`、normalize 写回、`uploadSale` 等） |
| **GAS 原始报错** | 老挝语：`ການລັອກໝົດເວລາ: ມີຂະບວນການອື່ນລັ…`（锁超时：有其它进程在运行） |
| **为何显示 00001** | 商户 `AppsScriptApiClient` 收到 `ok:false` + 上述非标准文案 → `AppErrors.normalize()` 匹配不到 → **回落 00001** |
| **为何「长时间拉不到」** | 锁等满 ~20–30s 才失败；弱网 + 无自动重试 → 用户感觉一直卡在同步；PG `error_events` 里实际是 **getMenu fail + 锁超时**（近 14 天 39 次），不是 00001 字面含义 |

**因果链（简图）**

```
管理端 push 菜单 / 多机同时 getMenu / uploadSale
        ↓
GAS 全局 Script Lock 被占用
        ↓
getMenu waitLock 超时（老挝语异常）
        ↓
App 未映射 → 界面 00001
        ↓
用户：长时间拉不到菜单
```

**修复（代码已改，见 §8）**

1. `getMenu` / `saveMenuPreferences`：**只读** normalize（`writeBack: false`），减少抢锁。
2. 锁失败统一抛 **`00410`**（菜单同步繁忙）。
3. 商户 `syncMenu()`：对 00410 / 00122 / 00005 **重试 3 次**。
4. Sheet `replaceMenu` 改为 **叠加**，缩短锁内 `clear` 全表时间（仍持锁，但冲突面变小）。

**修复后预期**  
繁忙时显示 **00410**（可稍后重试），不应再误报 00001；成功则正常拉全量 snapshot 写入本地 SQLite（upsert，见 E07）。

---

### E19 — v1 菜单同步 **00005**（与 E18 不同）

**用户现象（2026-08-17）**  
SUNMI **V1**（`com.lukice.pos.v4.api22`）点「同步菜单」失败，界面 **Warning 00005**。

**00005 是什么**

| 项 | 说明 |
|----|------|
| **码定义** | `AppErrors.networkOrServer` — **网络或 HTTP 层失败**，不是 GAS 业务码 |
| **触发条件** | `TimeoutException` / `SocketException` / `ClientException` / HTTP 非 2xx / `Server request failed` |
| **与 00001 区别** | **00001** = GAS 已响应但错误文案无法识别（常见：锁超时老挝语）；**00005** = **请求没完整走完**（超时、断网、TLS、空响应） |
| **与 00410 区别** | **00410** = GAS 明确返回「菜单繁忙/抢锁」；**00005** = 多半在等响应或下载 body 时 **客户端 45s 超时** |

**v1 为何更容易 00005**

```
V1（老 CPU / WiFi 弱）
    ↓ POST getMenu → GAS 302 → GET 大 JSON（整本菜单 + 图片 URL）
    ↓ 若 GAS 仍持 Script Lock 等待 + 传 body 慢
    ↓ AppsScriptApiClient 默认 timeout = 45s（每段）
    ↓ TimeoutException → normalize → 00005
```

| 因素 | 说明 |
|------|------|
| **设备** | V1 API22，性能与 WiFi 通常弱于 P9 / Ubuntu |
| **payload 大** | `getMenu` 一次返回全量 groups/categories/products（含按摩等），JSON 体积大 |
| **双跳 HTTP** | Web App POST 禁止自动 redirect，需再 GET `googleusercontent.com` — 两段网络 |
| **GAS 仍抢锁** | `getMenu_` 仍包在 `withScriptLock_` 内（只读 normalize 也等锁），高峰时 **等锁时间计入总耗时** |
| **v1 可能未升新包** | Ubuntu 5.0 已 rebuild；**v1 若仍是旧 APK**，无 00410 映射、无 sync 重试，一次超时就 00005 |

**怎么确认（不用猜）**

1. 看 v1 上 **versionCode**（是否 ≥ 已含 `menu_repository` 重试的包）。
2. 拉本地报错：`bash server/scripts/pull_error_events.sh` → 搜 `getMenu` / `00005` / `TimeoutException`。
3. GAS Executions：若 **无** getMenu 失败记录但客户端 00005 → 几乎确定是 **HTTP 超时/网络**；若有 getMenu 且老挝语锁 → 应是 **00410**（新包）或 **00001**（旧包）。

**建议修复（2026-08-17 已改代码，待部署）**

1. **商户**：`getMenu` timeout **120s**（`menu_remote_datasource_impl.dart`）。
2. **GAS**：`getMenu_` **去掉 `withScriptLock_`**（只读 normalize）。
3. **商户**：sync 重试间隔 **1.5s × 次数**（00005/00410 时）。
4. **部署**：GAS clasp push + **api22** 发版（`07_merchant_v1/pack_upload/pack.sh` → 5.0 夹 api22 前缀）。

**验证**  
v1 同步菜单：成功，或短暂失败显示 **00410** 且重试后成功；**00005** 24h 内不再出现（`error_events` + 本地 `logs/error_events/summary.md`）。

---

### E20 — v1 餐厅刷新不应出现按摩等非餐饮菜单

**用户现象（2026-08-17）**  
V1 餐厅机只应使用 **泰菜 `l` + 饮品 `j`**；Sheet 上为其它业态加了 **按摩 `p`**。点「同步菜单」后不应多出按摩大类；与餐厅无关的菜单不应出现在 POS/餐厅界面。

**根因（三层）**

| 层 | 问题 |
|----|------|
| **数据** | 5.0 菜单是 **一张 Sheet 多业态共用**；按摩 `p` 与餐饮 `j/l` 同库。若账号 `allowedMenuPrefixes` 为空/ALL，GAS `getMenu` 会下发 **含 p 的全量** |
| **客户端餐厅过滤** | 旧逻辑 `allowsForRestaurantMode` = 「非 a–i 即可」→ **`p` 被当成餐厅菜** |
| **餐厅菜单页** | 旧逻辑餐厅模式用 `catalog.groups`（全部餐饮 eligible），**忽略** Sheet 已勾选的 `selectedGroupIds`（UserMenu 只选 l+j） |

**「刷新应该什么都没有」怎么理解**

- 若账号 **只授权 l+j** 且 **UserMenu 未勾选按摩**：刷新后 **不应出现 p**；POS 只应仍是泰菜+饮品。  
- 若 **未勾选任何大类**（`selectedGroupIds` 空）：零售模式会显示 catalog 内全部授权大类；餐厅模式在修复后也只显示 **j–o 且已授权** 的交集。  
- 按摩 **不应** 因 PG/Sheet 叠加 push 而「顺带」出现在餐厅 V1 上。

**处理方案（分工）**

| 优先级 | 动作 | 谁做 |
|--------|------|------|
| **P0 数据** | V1 餐厅账号 `Users.allowedMenuPrefixes` 设为 **`l+j`**（管理端「菜单权限」） | 运营/管理端 |
| **P0 数据** | 确认 Sheet **UserMenu** 该用户只勾选 **泰菜、饮品** 大类 | 管理端 / 商户菜单页 |
| **P1 代码** | 餐厅过滤改为 **白名单 j–o**（排除 `p` 按摩及以后新字母） | ✅ `menu_code_prefix.dart` |
| **P1 代码** | 餐厅/零售菜单页均用 **`visibleGroups`**（尊重 selectedGroupIds） | ✅ `menu_screen.dart` |
| **保留** | 按摩 `p` **留在 Sheet/PG**，给按摩业态设备；前缀 **`p`** 或独立账号授权 | 不删数据 |

**验证**  
V1 餐厅模式：同步后菜单页与 POS **只有 l、j**（及已勾选的大类），**无按摩 p**；其它业态设备仍可通过 `allowedMenuPrefixes=p` 使用按摩菜单。

**同步三步（2026-08-17 代码）**

1. **验证权限**：`getMenu` 返回 `allowedMenuPrefixes` 与会话对照；客户端再按 `MenuCodePrefix` 过滤（去掉越权如 `p`）。
2. **对照更新**：在权限内比较 `version` + 目录签名；无变化 → **跳过 SQLite 写入**，快速结束。
3. **有变化则叠加**：`replaceMenu` upsert + 删 snapshot 外 id；保留本地改价/停售。

代码：`menu_sync_policy.dart` · `menu_repository_impl.syncMenu()` · `fetchMenuBundle()`。

---

### E07 — PG 菜单 push + Sheet 叠加（非全量）

**语义（已确认并实现）**

| 层 | 行为 |
|----|------|
| **PG → Sheet**（`replaceMenu`） | 按 **code 叠加**：incoming upsert；Sheet 上 PG 未带的行 **保留**；PG `deleted=true` 写回 Sheet |
| **商户 getMenu → 本地 SQLite** | **按 id upsert** + 删除本次 snapshot 未返回的 group/category/product；保留仍存在的商品的本地改价/停售/结算 override |

**代码**  
`Server50.gs` → `serverReplaceMenu_()` 返回 `mode: 'overlay'`。

**部署**  
Server scp + restart（auto-push）；GAS clasp push。

---

### E01（旧建议，归档）

**现象**  
多台商户同时 `getMenu`，或管理端 `replaceMenu` / `normalizeMenuSheet` 运行时，其它请求 `waitLock` 超时。

**代码位置（已改）**

```4075:4090:Code.gs
function withScriptLock_(callback) {
  const lock = LockService.getScriptLock();
  try {
    lock.waitLock(30000);
  } catch (lockErr) {
    throw new Error('00410');
  }
  ...
}
```

---

### E02 — uploadSale 空指针

**现象**  
`Cannot read properties of null (reading '…')`，销售无法上传。

**代码位置**  
`Code.gs` → `uploadSale_()`（L1924 起），可能点：

- `findRecord_`（Sessions）→ `session` 为 null 但仍 dereference
- `findDevice_(userId, deviceId)` → L2083 `(findDevice_(...) || {}).machineNo`
- `appendLedger_` / `appendRecord_` / `getSpreadsheet_()` 返回 null
- `assertBillingAllowsSale_` / `assertDailyUploadRoom_` 内部

**建议修复**

1. GAS Executions 打开**完整 stack**，定位 null 属性名。
2. 对 session、sheet、actor 显式判空，抛业务码（如 `00304`）而非 JS null 错。
3. 在 `_PosAudit` / error context 写入 `action=uploadSale` + 设备 id，便于对照。

**验证**  
人工上传一笔销售 + 退款；`error_events` 无新 `Cannot read properties of null`。

**部署**  
仅 GAS clasp push（无需 restart server）。

---

### E03 — uploadSale / 会话类锁超时

**方案**  
与 **E01** 同一根因；修锁策略后一并观察 `uploadSale fail` / `validateSession fail` 锁超时条目。

---

### E04–E06 — 认证与设备

| Code | 含义 | 排查步骤 |
|------|------|----------|
| **101** | 用户名或密码错误 | Sheet `Users` 核对 hash；是否改密未同步 |
| **121** | 账号状态异常 | Users 行 `status` / 禁用标记 |
| **102/127** | 会话/设备限制 | `_Sessions` 是否 revoked；Devices 是否锁机 |
| **124** | 本地凭据不匹配 | 商户清除本地登录缓存后重登；或 Sheet 密码已改 |
| **116** | 设备未批准 | Sheet `Devices`：`approved` / 机号；管理端批准 |

**验证**  
对应店铺单设备登录 + 上传成功；该 device 的 error 不再增长。

**部署**  
多为数据/运营操作；若改 GAS 错误文案或逻辑则 clasp push。

---

### E07 — PG 菜单未自动同步 Sheet

**现象**  
PG `menu_items` = 385（按摩 `group_code=p` = 27），管理端改菜单后 Sheet `Menu` 不更新，商户 `getMenu` 仍读旧 Sheet。

**本地已完成（未部署 VM）**

- `server/src/menu/pushToSheet.ts` — PG → GAS `replaceMenu`
- `server/src/api/menu.ts` — PG 写操作后自动 push
- `server/src/index.ts` — 空库 seed 后尝试 push

**部署步骤**（用户点头后）

```bash
# Mac 本地
cd ../../06_admin_5.0/server && npm run build

# 上传 VM
gcloud compute scp --recurse server/dist server/src server/db \
  lukice-wa-bridge:/opt/lukice/server/ --zone=asia-southeast1-b

gcloud compute ssh lukice-wa-bridge --zone=asia-southeast1-b \
  --command="sudo systemctl restart lukice-pos-server && curl -sS http://127.0.0.1:8090/healthz"
```

**验证**  
管理端改一条菜单 → Sheet `Menu` 与 PG `menu_version` 一致；商户拉菜单可见变更。

**关联**  
按摩菜单若仅在 PG、未 push：部署后可 `POST /ops/menu/push` 或依赖 auto-push。

---

### E08 — 5.0 与 4.0 共库

**现象**  
启动 log：`ALLOW_SHARED_40_DB=true: 5.0 is sharing lukice_pos`。

**建议修复**（长期）

1. 新建 PG 库 `lukice_pos_50`，迁移 5.0 数据（`pos_line='5.0'`）。
2. VM `.env`：`DATABASE_URL` 指向新库，`ALLOW_SHARED_40_DB=false`。
3. 全量回归管理端 + ingest。

**验证**  
启动无 warn；5.0 查询不依赖「共库过滤」假设。

---

### E09 / E10 — ingest 停更

**现象**  
`readyz` 中 `5.0:RechargeLog`、`5.0:_WhatsAppTargets` last_ok 停在 Aug 11。

**建议修复**

1. 确认 5.0 Sheet 是否仍有这两张表 / 是否有新行。
2. 若已退役：从 server ingest 配置移除，避免误报「停更」。
3. 若仍需要：检查 SA 读权限与表名是否变更。

**验证**  
`readyz` 对应 source `last_ok_at` 更新或从 sync 列表移除。

---

### E11 — WhatsApp 桥断线

**现象**  
`WhatsApp closed code=500 reconnect=true`；偶发 `Bad MAC`、`Decrypted message with closed session`。

**建议修复**

1. **默认**：观察即可，桥会自动重连；`POST /api/v1/wa/inbound` 仍 200。
2. 若长时间 offline：查 `lukice-wa-bridge` journal，**不要**随意 logout；按 [`whatsapp-50.mdc`](../.cursor/rules/whatsapp-50.mdc) 处理。
3. 持续 Bad MAC：考虑 session 备份恢复（需用户明确授权）。

**验证**  
`readyz` → `wa: on`；超管 WA 测试消息可达。

---

### E12 — 健康检查 404

**说明**  
外部监控误用 `/health`。Server 正确端点：`/healthz`（存活）、`/readyz`（DB + ingest + WA）。

**修复**  
改监控配置，**无需改代码**。

---

### E13 / E14 — 历史 GAS action 缺失

**说明**  
Aug 8–9 曾报 `getAdminConfig` / `import50Releases` unknown；本地 `Server50.gs` 已含 handler。Aug 16 重启后无新 502。

**若再发版 OTA 前**  
确认 Web App 已 `clasp push` + deploy 到 `AKfycbz9ci8…`。

---

### E15 — 计费席位不存在

**排查**  
Sheet `Devices` 该机是否占计费席位；`MerchantBilling` 与 GAS `assertBillingAllowsSale_` 一致。

**修复**  
管理端补席位 / 同步 Devices；必要时 GAS 报错信息带上 `deviceId` 便于定位。

---

### E16 / E17 — 零星 GAS 错误

按 Executions stack 个案修；修复后在本表改状态并在「修复履历」登记。

---

## 5. 部署矩阵（修完后打勾）

| 改动类型 | 操作 |
|----------|------|
| GAS `Code.gs` / `Server50.gs` / `SheetOps.gs` | `clasp push` + Web App deploy |
| Server `server/src` | `npm run build` → scp `dist` → `systemctl restart lukice-pos-server` |
| 商户 App | `release_android_50.sh` → GCS + `import50Releases` |
| 仅 Sheet 数据 | 表格或管理端 / GAS 菜单，无需 restart server |
| PG 迁移 | 停写 → dump/restore → 改 `.env` → migrate → restart |

---

## 6. 修复履历

| 日期 | ID | 操作摘要 | 部署 | 验证结果 |
|------|-----|----------|------|----------|
| 2026-08-17 | — | **首次盘点**：SSH VM + PG `error_events` + journal；建立本文档 | 无 | Server active |
| 2026-08-17 | E01,E07,E18 | 见 **§8 修改总览** | GAS clasp ✅ · Ubuntu rebuild ✅ · VM server ⚠️ 部分失败待修 | 待复测菜单同步 |
| 2026-08-17 | — | 确立流程：**本地改完 build 验证 → git → 再部署**（见 §8.4） | — | — |
| 2026-08-17 | E19 | getMenu **120s**；GAS 只读去锁；sync 重试 1.5s 递增 | 待 clasp + api22 | 待 v1 复测 |

---

## 8. 2026-08-17 修改总览（文件 · 原因 · 部署）

### 8.1 背景

- 首次 SSH 盘点：`error_events` 最多的是 **getMenu 锁超时** 与 **uploadSale 空指针**。
- Ubuntu 5.0 / v1 测菜单报 **00001** → 实为 **长时间 getMenu 失败** 后的未知错误兜底（§E18）。
- 要求：菜单 PG→Sheet **叠加**；商户 SQLite **upsert**；`error_events` **不清**，只累积分析。

### 8.2 代码改动清单

#### GAS（商户读 Sheet · 管理写 Sheet）

| 文件 | 改动 | 原因 |
|------|------|------|
| `Code.gs` | `getMenu_` / `saveMenuPreferences_` 等：`normalizeMenuSheet_({ writeBack: **false** })` | 读菜单时不写 Sheet，避免与 push/销售抢 **Script Lock** |
| `Code.gs` | **E19**：`getMenu_` 只读路径 **不再 `withScriptLock_`** | 避免 V1 等锁导致 HTTP 超时 → 00005 |
| `Code.gs` | `withScriptLock_`：`waitLock(30000)`，失败 `throw new Error('**00410**')` | 锁超时给出标准业务码，不再落老挝语 → 00001 |
| `Server50.gs` | `serverReplaceMenu_` 改为 **按 code 叠加**（`mergeMenuPayloadIntoRecord_`） | PG push 不清空 Sheet 独有行；管理端改菜单不「全表 wipe」 |
| `Server50.gs` | 返回 `mode: 'overlay'` | 便于 Server / 日志确认叠加语义 |

#### Server（PG 真源 → 自动 push Sheet）

| 文件 | 改动 | 原因 |
|------|------|------|
| `server/src/menu/pushToSheet.ts` | **新建** `pushMenuToSheet()` → GAS `replaceMenu` | 管理端改 PG 后自动同步 Sheet，商户 `getMenu` 能读到 |
| `server/src/api/menu.ts` | CRUD / push 后调用 `pushMenuToSheet` | 不必再手动 `POST /ops/menu/push` |
| `server/src/index.ts` | 空库 seed 后尝试 push | 新环境菜单进 Sheet |
| `server/src/api/errors.ts` | 增加 **00410** 文案 | 管理端错误码表与商户一致 |

#### 商户 App `merchant/`（Ubuntu / Android；路径相对 `05_merchant_5.0/`）

| 文件 | 改动 | 原因 |
|------|------|------|
| `merchant/lib/core/errors/app_error_codes.dart` | 新增 **`menuScriptBusy` 00410**；映射老挝语锁超时 | 00001 → 00410，用户知道「繁忙稍后重试」 |
| `merchant/lib/data/repositories/menu_repository_impl.dart` | `syncMenu()` **最多 3 次重试**（00410/00122/00005）；间隔 **1.5s×次数** | 短暂网络/抢锁可自愈 |
| `merchant/lib/data/datasources/remote/menu_remote_datasource_impl.dart` | **E19**：`getMenu` HTTP timeout **120s** | V1 弱网避免 00005 |
| `merchant/lib/data/datasources/local/menu_local_datasource_impl.dart` | `replaceMenu` → **按 id upsert + 删 snapshot 外 id** | 同步不整表 DELETE；保留改价/停售/结算 override |
| `merchant/lib/data/datasources/interfaces/menu_datasource.dart` | 注释说明 merge 语义 | 与 Sheet 叠加对照 |

#### 文档

| 文件 | 改动 |
|------|------|
| `docs/SERVER_ERRORS_AND_FIXES.md` | 本文：报错清单、修复方案、修改总览 |
| `docs/5.0_HANDOFF.md` | 链到报错文档 |

### 8.3 菜单数据流（修复后目标态）

```
管理端改菜单 → PG menu_items
      ↓ auto-push（Server pushToSheet）
GAS replaceMenu（Sheet 按 code 叠加）
      ↓ getMenu（只读，00410 若锁忙）
商户 App → SQLite upsert → POS 显示
```

| 层级 | 策略 |
|------|------|
| PG → Sheet | **叠加**（code upsert；Sheet 多出行保留） |
| getMenu → SQLite | **upsert + 删除本次未返回 id**（与云端 snapshot 一致，非 Sheet 式保留本地多出来的菜） |
| 本地 override | 改价 / 停售 / 结算：商品 id 仍在则保留 |

### 8.4 部署状态（2026-08-17 当晚）

| 目标 | 结果 | 说明 |
|------|------|------|
| **GAS sheet-bound** | ✅ `clasp push` | Code.gs / Server50.gs 等 |
| **GAS Web App** | ✅ push + deploy `@27` | 商户 / Server 写桥 |
| **Ubuntu 5.0 商户** | ✅ `192.168.1.13` rsync + `rebuild_lukice_5.sh` | 含 00410 + sync 重试 + SQLite merge |
| **VM Server** | ⚠️ **未完成** | 曾 scp **不完整 dist** → `requireAnyPermission` 缺失 → **8090 crash**；须 **本地完整 build 后再 scp**（见 §8.5） |

### 8.5 部署踩坑（记入教训）

1. Mac `server/src` **缺文件**，`npm run build` 失败，却 scp 了旧 **dist** → 与 VM 完整 src 不一致 → **crash**。
2. **正确顺序**：本地改 src → **`npm run build` 必须 0 error** → 验证 `/healthz` → scp → restart。
3. VM 上 `src` 可能比 Mac 新；长期应 **GitHub 单源 + Mac 完整 clone**，避免 Mac/VM 双轨源码。
4. **`error_events` 故意不清**，用于对比修复前后 `getMenu` / 00001 / 00410 频率。

### 8.6 待办（未在本轮完成）

- [ ] VM Server：对齐 Mac/VM `src`，本地 build 通过后重新部署 auto-push
- [ ] E02 `uploadSale` 空指针（GAS 判空 + stack）
- [ ] GitHub 建仓 + baseline commit（便于回档）
- [ ] v1 若未 rebuild：需发版或 adb 同步 `merchant/` 改动
- [ ] **E19** v1 菜单 **00005**：~~加长 getMenu timeout + GAS getMenu 去锁~~ 代码 ✅ · 待 clasp + api22 发版

### 8.7 本地报错拉取（2026-08-17）

| 文件 | 改动 |
|------|------|
| `server/src/ops/errorExport.ts` | **新建** PG 快照 builder |
| `server/src/api/ops.ts` | `GET /ops/errors/export` + `X-Lukice-Server-Secret` |
| `server/scripts/pull_error_events.sh` | Mac/Ubuntu 一键拉取 → `logs/error_events/` |
| `server/.env.example` | `SERVER_PUBLIC_URL` 说明 |
| `.gitignore` | 忽略 `logs/` |

**部署后** Mac/Ubuntu 只需 `bash scripts/pull_error_events.sh`；未部署前脚本 **自动 SSH 回退**。

---

## 7. 相关文档

- [`5.0_HANDOFF.md`](./5.0_HANDOFF.md) — 现网 ID / clasp / 打包
- [`.cursor/rules/lessons-2026-08-16.mdc`](../.cursor/rules/lessons-2026-08-16.mdc) — 混线 / Kotlin / Drive 踩坑
- [`.cursor/rules/ota-update-lines.mdc`](../.cursor/rules/ota-update-lines.mdc) — OTA 分线
- [`AGENTS.md`](../AGENTS.md) — 未点头不部署

---

*最后更新：2026-08-17（§E19 v1 菜单 00005 · 本地报错拉取 §2.5）*
