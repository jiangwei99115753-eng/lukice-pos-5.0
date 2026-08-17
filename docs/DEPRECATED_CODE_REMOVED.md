# app_60 废弃代码清理（2026-08-17）

5.0 商户 `app_60/lib/` 第二轮清理：移除无 UI 入口的管理端 dead code，6.0 预研迁出。

## 迁出（6.0 预研 → `wip_6.0/merchant/`）

| 原路径 | 说明 |
|--------|------|
| `presentation/screens/booking/` | 预订 UI，未注册 go_router |
| `data/datasources/remote/booking_remote_datasource.dart` | GAS 无 booking action |
| `presentation/providers/shell/app_shell_provider.dart` | 商户/供应商双壳，未接 UI |

## 已删除（5.0 不应含 — 属管理端或无入口）

### Presentation

- `presentation/providers/billing/billing_management_*` — `listBillingMerchants` 等，设置无入口
- `presentation/providers/vip/vip_management_*` — VIP 管理，设置无入口
- `presentation/providers/users/user_management_*` — 用户/设备管理，设置无入口
- `presentation/screens/settings/reports/` + `providers/reports/` — 设置无入口；本地报表仍用 `transactions/local_sales_report_dialog.dart`
- `presentation/screens/settings/sync/sync_status_screen.dart` — 设置无入口；**后台 `sync_notifier` 保留**（POS/支出等自动同步）

### Domain / Data 全链

- **用户管理：** `user_usecases`、`user_repository`、`*managed_user*`、`*managed_device*`、`user_remote_datasource*`、`create_user_params`、`update_user_status_params`
- **VIP 管理：** `vip_usecases`、`vip_repository`、`*vip_*` datasource/model/entity（结账仅写 `vipNumber` 字符串，未走 `resolveVip`）
- **Billing 管理 API：** `billing_remote_datasource` 内 `listMerchants` / `rechargeMerchant` / `merchantOps`；`billing_snapshot_entity` 内 `BillingMerchant*` / `BillingRechargeResult`

### 测试

- `test/vip_local_datasource_test.dart`

## 保留（仍在用）

| 组件 | 用途 |
|------|------|
| `billing_remote_datasource.downloadCompanyReport` | 交易页「公司全量报表」 |
| `BillingSnapshotEntity` | 登录会话计费快照、`billing_local_guard` |
| `report_repository` + `GetLocalReportUsecase` | `local_sales_report_dialog` |
| `sync_notifier` + `sync_repository` | 写单后自动同步 |
| `app_user_entity.canSupplier` / `dispatchKind` | JSON 前向兼容 |

## 管理端真源

商户/计费/VIP/用户管理 UI 在 **`admin_app/`** + **`server/`** + 5.0 GAS 管理 action，不在 `app_60`。

## app_60/p9 混线清理（2026-08-17 P1）

迁至 **`_archive/p9_legacy_34/`**：`rebuild_lukice_3/4`、`run_lukice_pos_3/4`、3/4 desktop、`ubuntu_finish_51013033.sh`。

5.0 保留：`rebuild_lukice_5.sh`、`install_ubuntu_pos_5.sh`、**`ubuntu_finish_linux.sh`**（读 pubspec 或 env 版本，不写死 code）。

## 文档 / 产物整理（2026-08-17 P2）

- `docs/5.0_HANDOFF.md` → 指针；真源 `apps_script_5.0/docs/5.0_HANDOFF.md`
- 3.0 方案（`SETTLEMENT_3.0.md`、`docs/结算方案.md` 等）文首加归档说明
- `INSTALL.md` / `PROJECT.md` 路径改为 `~/Desktop/…`
- `android-kotlin-pin.mdc`（两处）去掉绝对 pin 路径
- 新增 `app_60/tool/README.md`、`releases/README.md`
- 删除 `releases/linux/*51013032*` 及重复短文件名 zip（约 40MB）

## v1 / api22 OTA 客户端（2026-08-17 P4）

- `app_update_service.dart`：`packageName == com.lukice.pos.v4.api22` → `platform=api22`（优先于 ABI=v7a→p9 误判）
- 缓存清理 regex 增加 `api22` 前缀
- **须重新打 api22 包并上传 Drive 后，V1 机上才生效**
