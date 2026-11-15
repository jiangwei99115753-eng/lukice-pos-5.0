# 本地菜单图片（压缩 / 改名）

不经过 Google Drive / Apps Script。原图放进来，一键压缩；能按**菜名**对上编号的会自动改成 `{code}.jpg`。

## 文件夹做什么用

| 目录 | 用途 |
|------|------|
| `raw/` | **你放原图**（可随便命名；建议文件名尽量接近菜名，如 `Beer Lao.jpg`） |
| `processed/` | 脚本输出的压缩图（最长边默认 512，JPEG），**仍用原文件名**，方便你核对 |
| `by_code/` | **给 App / 推送到 P9 用**：已自动对上的 `{code}.jpg` |
| `products.csv` | 当前菜单编号对照（从 MenuSeed 生成：code / name / group） |
| `mapping_report.csv` | 每次处理后生成：哪张对上了、哪张要人工改 |

处理后「该放哪」：

1. 开发/打包本地读图 → 用 **`by_code/`**  
2. 推到手机 → 以后可 `adb push menu_images/by_code/ …`（脚本可再加）  
3. **不要**把 `raw/` 大图打进 APK  

## 一键处理

```bash
cd /Users/jiang/Desktop/LukicePOS/05_merchant_5.0/merchant
./tool/process_menu_images.sh
```

可选参数：

```bash
./tool/process_menu_images.sh --max 512 --quality 70
```

## 改名要不要人工？

| 情况 | 要不要人工 |
|------|------------|
| 文件名 ≈ 菜名（如 `Somersby.jpg`、`Oishi.png`） | **一般自动** → 进 `by_code/j1000002.jpg` |
| 文件名已是编号（如 `j1000007.jpg`） | **自动** |
| `WhatsApp Image 2024-….jpeg` 这类 | **要人工**：在 `processed/` 里看图，复制/改名为 `by_code/{code}.jpg` |
| 多个菜共用同一张图 | **要人工**：同一张压缩图复制成多个 `{code}.jpg` |

人工改名步骤：

1. 打开 `products.csv` 查 code（例：Beer Lao → `j1000007`）  
2. 打开 `processed/` 找到对应压缩图  
3. 复制到 `by_code/` 并改名为 `j1000007.jpg`  
4. 也可看 `mapping_report.csv` 里 `status=unmatched_need_manual_rename` 的行  

## 建议命名习惯（减少人工）

往 `raw/` 丢之前，尽量改成接近菜单名，例如：

- `Beer Lao (small).jpg`  
- `Pepsi Large Bottle.jpg`  
- 或直接 `j1000007.jpg`

菜单名以 `products.csv` / Google Sheet `Menu.name` 为准。

## 更新 products.csv

菜单增删后，在项目根执行（或重新跑一次从 seed 导出）：

```bash
python3 - <<'PY'
from pathlib import Path
import re, csv
root = Path('.')
seed = (root/'gas/MenuSeed.gs').read_text()
rows = []
for m in re.finditer(r'\{([^}]*)\}', seed):
    b = m.group(1)
    name = re.search(r'name:"([^"]*)"', b)
    code = re.search(r'code:"([^"]*)"', b)
    group = re.search(r'group:"([^"]*)"', b)
    if name and code:
        rows.append((code.group(1), name.group(1), group.group(1) if group else ''))
with open('menu_images/products.csv','w',newline='',encoding='utf-8') as f:
    w = csv.writer(f); w.writerow(['code','name','group']); w.writerows(rows)
print('wrote', len(rows), 'products')
PY
```

若菜单只在 Google Sheet、不在 MenuSeed：把 Sheet 导出的 code/name 两列覆盖进 `products.csv` 即可。

## 体积参考

100 张、最长边 512、JPEG：大约 **3–8 MB**（视内容）。  
`raw/` 可保留原图备份；装机/App 只需要 `by_code/`。
