# 5.0 本地 release 产物（非 OTA 真源）

**Drive 真源**在 `LukicePOS-Releases-5.0`；此处仅供回滚 / 验包 / U 盘拷贝。

| 文件/目录 | 说明 |
|-----------|------|
| `merchant.version` | 5.0 P9/手机 versionName+code tracker（勿手改除非救急） |
| `linux/` | Linux zip；可删**旧 code** 的副本，保留最新 1 个 code 即可 |
| `admin-android/` | 管理端 APK |
| `*.tgz` | `merchant/` rsync 快照包（可选；占空间大时可删旧版） |

清理示例（保留 51013033，删上一版 51013032 的 linux 重复名）：

```bash
rm -f releases/linux/*51013032*
rm -f releases/linux/lukice_pos-linux-5.0-51013033.zip   # 保留带 versionName 的长文件名即可
```

`lukice_pos_5_merchant_*.tgz`（或旧名 `lukice_pos_5_app60_*.tgz`）：Mac→Ubuntu rsync 快照，可留最新一份。
