# 6.0 商户预研（自 `05_merchant_5.0/merchant/` 迁出）

**不属于 5.0 现网。** 恢复 6.0 开发时从此目录拷回 `merchant/lib/` 对应路径，并补 GAS action / 路由。

| 文件 | 说明 |
|------|------|
| `presentation/screens/booking/` | 订场/预约 UI，未注册 go_router |
| `data/datasources/remote/booking_remote_datasource.dart` | `listBookableProducts` / `createBooking` 等 |
| `presentation/providers/shell/app_shell_provider.dart` | 商户/供应商双壳切换（未接 UI） |

`app_user_entity.canSupplier` / `dispatchKind` 仍留在 5.0 实体里以便 JSON 前向兼容。
