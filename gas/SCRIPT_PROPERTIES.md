# 5.0 Apps Script + 新表

## 新表（5.0，不是 4.0 现网）
https://docs.google.com/spreadsheets/d/1RG6kucN03ackBblT-rlyz3FF2S6AmoGh3VRYWFYXCGc/edit

## 表格绑定脚本（打开表时有菜单「Lukice POS → 解锁设备登录…」）
编辑器: https://script.google.com/d/17GL6YP2QFbT39FM9BNYfJfXYCxMYxJaom31Oh3gvj1vRPPjGjJfxRF-T/edit

首次请在编辑器运行一次 `setupLukicePos50`（授权 + 建表页）。

## Web App（商户端 + 服务器，只认这一条）
https://script.google.com/macros/s/AKfycbz9ci8uxhIqsiHGTw4wUPlwhOANDeQufcVn-owieUBYCE-7LQuLRNQIbh1jq6HIRkwtuA/exec

（v6 = 登录修复：*** 强制批准、计费席位回退、默认多一台设备。不要再用 v1–v4 URL。）

独立脚本: https://script.google.com/d/1J5Qm36aLvlL4f-knf6WEmvllf8UImY3TYBnxXwBH_PPLk90k4B_L4ODC/edit

## 脚本属性（可自动回退，建议仍写上）

| Key | Value |
| --- | --- |
| SPREADSHEET_ID | 1RG6kucN03ackBblT-rlyz3FF2S6AmoGh3VRYWFYXCGc |
| SERVER_SHARED_SECRET | a42b2cc5716be6ad4ae839d5988f6ee56c8d7a6d65b3ad6c |

## 解锁 / 登录修复入口
1. 新表菜单：Lukice POS → **修复登录（解锁+计费+配额）**（无弹窗，优先用这个）
2. 新表菜单：Lukice POS → 解锁设备登录…
3. Ubuntu 管理端：顶部开锁图标
4. 解完后商户 App 点「检查解锁状态」再登录
