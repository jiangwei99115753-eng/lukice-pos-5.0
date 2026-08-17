# app_60/p9 — 5.0 Ubuntu / P9 辅助脚本

**仅 5.0 商户。** 3.0/4.0 脚本已迁至 [`../../_archive/p9_legacy_34/`](../../_archive/p9_legacy_34/)。

| 脚本 | 用途 |
|------|------|
| `rebuild_lukice_5.sh` | Ubuntu 上编译并重启 `lukice_pos_5`（5.0 Web App） |
| `install_ubuntu_pos_5.sh` | U 盘/本机：从 zip 一键安装 5.0（无需 Flutter） |
| `ubuntu_finish_linux.sh` | Ubuntu 本机：清 U 盘旧 zip → 编译 → 安装 → 拷 zip 到 Ventoy |
| `ensure_adb.sh` / `install.sh` | P9 adb 安装辅助 |
| `UPDATE.md` | 5.0 OTA 说明（Linux/Android） |

Mac 侧发版 / rsync / Drive：`apps_script_5.0/server/scripts/release_linux_50.sh`、`finish_merchant_50_ubuntu.sh`。

4.0 Ubuntu 脚本在 monorepo 根 `p9/`（`~/lukice_pos_4`），**不要**在 `~/lukice_pos_5` 跑 4.0 脚本。
