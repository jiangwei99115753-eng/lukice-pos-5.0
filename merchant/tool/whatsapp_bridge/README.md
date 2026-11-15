# Lukice WhatsApp bridge

Personal WhatsApp **delivery pipe** (`POST /send`). It does **not** build or
schedule daily/monthly reports.

| Who | Builds text | Sends |
|-----|-------------|--------|
| 2.0 / 4.0 | Sheet Apps Script midnight (`_WhatsAppTargets`) | `POST /send` |
| 5.0 | Node Server (`wa_targets` + 六类订阅) | `POST /send` |

**Recommended now: Compute Engine** (persistent disk / session).  
Cloud Run remains available via `deploy.sh` if you prefer serverless.

---

## A. Compute Engine（推荐）— 从这里开始

### 0. 前提

- 已安装并登录 `gcloud`
- 项目：`gcloud config set project deft-idiom-361411`（或你的项目）
- 计费已开通

### 1. 一键创建虚拟机并安装

在 Mac 上：

```bash
cd /Users/jiang/Desktop/LukicePOS/05_merchant_5.0/merchant
chmod +x tool/whatsapp_bridge/deploy_compute_engine.sh tool/whatsapp_bridge/vm_setup.sh

# 可沿用之前 Cloud Run 的 token，或新生成
export BRIDGE_TOKEN='a39c45407f8d752ad148aabb8312d4c93a7c56ed7b0c9203'

./tool/whatsapp_bridge/deploy_compute_engine.sh
```

脚本会：

1. 启用 Compute API  
2. 创建防火墙规则（TCP `8080`，tag `lukice-wa-bridge`）  
3. 创建 `e2-micro` 虚拟机 `lukice-wa-bridge`（新加坡 `asia-southeast1-b`）  
4. 安装 Node 20 + systemd 服务  
5. 创建并绑定只读报表服务账号，开启 Sheets API
6. 打印服务账号邮箱、**外网 IP**、QR 链接

部署结束后，把 3.0 主表共享给脚本打印的服务账号邮箱，权限选
**查看者**。不要下载 JSON 密钥。

### 2. 手机扫码

浏览器打开脚本打印的：

```text
http://外网IP:8080/qr?token=你的TOKEN
```

WhatsApp → 已关联的设备 → 扫码。

### 3. 收件人与定时发送（不在桥上）

桥 **没有** 日报/月报调度，也没有 `/reports/daily`。

- **2.0 / 4.0**：本表 `_WhatsAppTargets` + Apps Script 午夜 00:00 → `POST /send`
- **5.0**：Server `wa_targets` 六类订阅 + 总闸 → `POST /send`

手动测通道：

```bash
curl -s -X POST 'http://外网IP:8080/send' \
  -H 'X-Bridge-Token: 你的TOKEN' \
  -H 'Content-Type: application/json' \
  -d '{"to":"8562099115753","text":"bridge ping"}'
```

### 4. 关掉 Cloud Run（省钱）

CE 跑通后：

```bash
gcloud run services delete lukice-wa-bridge --region=asia-southeast1 --project=deft-idiom-361411
```

或先缩到 0：

```bash
gcloud run services update lukice-wa-bridge --region=asia-southeast1 --min-instances=0 --project=deft-idiom-361411
```

### 5. 常用运维

```bash
# SSH
gcloud compute ssh lukice-wa-bridge --zone=asia-southeast1-b

# 看日志
sudo journalctl -u lukice-wa-bridge -f

# 重启
sudo systemctl restart lukice-wa-bridge

# 看外网 IP
gcloud compute instances describe lukice-wa-bridge --zone=asia-southeast1-b --format='get(networkInterfaces[0].accessConfigs[0].natIP)'
```

更新代码后再次运行 `./deploy_compute_engine.sh` 即可（会覆盖上传并重启服务；**一般不用重扫码**，session 在 VM 磁盘 `/opt/lukice-wa-bridge/auth_info`）。

---

## B. Cloud Run（备选）

```bash
export BRIDGE_TOKEN='…'
./tool/whatsapp_bridge/deploy.sh
```

注意：重部署容器可能丢 session，要重新扫码。CE 更适合长期挂机。

---

## API

| Method | Path | Header |
|--------|------|--------|
| GET | `/health` | — |
| GET | `/qr?token=` | or `X-Bridge-Token` |
| POST | `/send` | `X-Bridge-Token` + JSON `{ "to":"856…", "text":"…" }` |
| POST | `/reports/daily` | **410 gone**（已删除；2.0/4.0 Sheet / 5.0 Server 拼文） |
| POST | `/reports/monthly` | **410 gone** |

长文自动按约 3500 字切条。

## 风险说明

非官方个人号协议，有封号风险；建议专用号。端口 `8080` 对公网开放，**务必保管好 BRIDGE_TOKEN**。
