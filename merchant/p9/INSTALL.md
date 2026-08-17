# P9 一键无线安装

> **新机器 / 新账户完整流程**（建用户、批准、同步菜单、换号、错误码）：见  
> [新设备与账户操作手册.md](./新设备与账户操作手册.md)

## 平时只用这一条

在 `lukice_pos_p9` 文件夹打开终端，把 IP 换成你的 P9：

```bash
./p9/install.sh 192.168.1.8
```

会自动：准备 adb → 连接 →（没有包才打包）→ 分片传输重试 → 安装 → 启动 App。

换端口时：

```bash
./p9/install.sh 192.168.1.10:5555
```

安装的是 **release** 包（`app-armeabi-v7a-release.apk`），与 Drive「检查更新」同一套签名，可互相覆盖。

---

## 什么时候加 `--build`？

只有**你改了代码、要强制重新打包**时才加：

```bash
./p9/install.sh 192.168.1.8 --build
```

日常装机、换一台 P9，**不要**加 `--build`（有现成 APK 就直接装，更快）。

---

## 前置

- 电脑和 P9 同一局域网  
- P9 已开无线调试（端口多为 `5555`）  
- 本机有 Flutter 才会自动打包；若已有 `build/.../app-armeabi-v7a-release.apk`，无 Flutter 也能只装  

项目文件夹可整体挪走，路径不用改。

## 登录：新设备批准

1. 用正确账号密码登录  
2. App 进入「等待批准」  
3. Google 表 **`Devices`** → 对应行 **`approvalMarker` 填 `***`**  
4. App 点 **Check status**

## 登录：设备被锁后解锁（防刷）

错密过多（约 **3 次**）会出现 `Warning 00123` 或非白名单机 `00127`（锁的是**设备**，不是改密码）。

1. 登录页点 **Request device unlock**（提交申请）  
2. Google 表打开 **`_DeviceAuthLocks`**  
3. 找到该设备行，在 **`unlockMarker` 填 `***`**  
4. App 点 **Check unlock status**，再重新登录  

`AdminConfig.P9_DEVICE_ALLOWLIST` 配置允许的硬件关键字（默认含 P9/SUNMI 等）。账密对但型号不在白名单仍可登录，Devices 在 App 里标红，管理员可 Lock device。

## 故障

| 现象 | 处理 |
|------|------|
| connect 失败 | 核对 IP、无线调试、同一 Wi‑Fi |
| 传一半失败 | `P9_CHUNK_BYTES=2m ./p9/install.sh 192.168.1.8` |
| 装完不能用 / 等待批准 | Google 表 `Devices` 填 `***` 批准 |
| `Warning 00123` 无法登录 | 见上方「设备被锁后解锁」 |
| 在线更新装不上 | 店里必须是 release 包；用 `./p9/install.sh IP --build` 先对齐，Drive 也上传 release |
| 提示只有旧 debug APK | 执行 `--build` 生成 release，勿再装 `*-debug.apk` |

更细的说明见同目录脚本注释；根目录 `INSTALL.md`、[`UPDATE.md`](UPDATE.md)、[`../apps_script/README.md`](../apps_script/README.md) 也有入口。
