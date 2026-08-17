#!/usr/bin/env bash
# 一键：压缩 menu_images/raw → processed，并尽量按菜名改名为 by_code/{code}.jpg
# 用法：
#   ./tool/process_menu_images.sh
#   ./tool/process_menu_images.sh --max 512 --quality 70
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

MAX_EDGE=512
QUALITY=70
RAW_DIR="menu_images/raw"
OUT_DIR="menu_images/processed"
CODE_DIR="menu_images/by_code"
PRODUCTS="menu_images/products.csv"
REPORT="menu_images/mapping_report.csv"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --max) MAX_EDGE="$2"; shift 2 ;;
    --quality) QUALITY="$2"; shift 2 ;;
    -h|--help)
      echo "用法: $0 [--max 512] [--quality 70]"
      echo "把原图放进 menu_images/raw/ 后运行本脚本。"
      exit 0
      ;;
    *) echo "未知参数: $1" >&2; exit 1 ;;
  esac
done

if [[ ! -d "$RAW_DIR" ]]; then
  echo "✗ 缺少 $RAW_DIR" >&2
  exit 1
fi
if [[ ! -f "$PRODUCTS" ]]; then
  echo "✗ 缺少 $PRODUCTS（可用 MenuSeed 重新生成）" >&2
  exit 1
fi
if ! command -v sips >/dev/null 2>&1; then
  echo "✗ 需要 macOS 自带 sips" >&2
  exit 1
fi

mkdir -p "$OUT_DIR" "$CODE_DIR"

files=()
while IFS= read -r line; do
  files+=("$line")
done < <(
  find "$RAW_DIR" -maxdepth 1 -type f \( \
    -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \
  \) | sort
)

if [[ ${#files[@]} -eq 0 ]]; then
  echo "→ $RAW_DIR 里没有图片。请先把原图放进去再运行。"
  exit 0
fi

echo "→ 压缩 ${#files[@]} 张（最长边 ${MAX_EDGE}px, JPEG）…"
tmp_list="$(mktemp)"
for src in "${files[@]}"; do
  [[ -f "$src" ]] || continue
  base="$(basename "$src")"
  stem="${base%.*}"
  # 去掉 macOS 拷贝产生的 " (1)" 方便匹配
  stem_clean="$(echo "$stem" | sed -E 's/ \([0-9]+\)$//')"
  out="$OUT_DIR/${stem_clean}.jpg"
  # sips 对部分 webp 可能失败，失败则跳过并记入报告侧由 python 处理
  if sips -Z "$MAX_EDGE" -s format jpeg "$src" --out "$out" >/dev/null 2>&1; then
    # 尝试压质量（部分系统支持）
    sips -s formatOptions "$QUALITY" "$out" >/dev/null 2>&1 || true
    echo "$src	$out	$stem_clean" >> "$tmp_list"
    echo "  ok  $base → $(basename "$out") ($(du -h "$out" | awk '{print $1}'))"
  else
    echo "  skip  $base（sips 无法转换）"
    echo "$src		$stem_clean	FAIL" >> "$tmp_list"
  fi
done

python3 - "$PRODUCTS" "$CODE_DIR" "$REPORT" "$tmp_list" <<'PY'
import csv, re, sys, shutil
from pathlib import Path

products_path, code_dir, report_path, tmp_list = sys.argv[1:5]
code_dir = Path(code_dir)
code_dir.mkdir(parents=True, exist_ok=True)

products = []
with open(products_path, newline='', encoding='utf-8') as f:
    for row in csv.DictReader(f):
        products.append(row)

def norm(s: str) -> str:
    s = s.lower().strip()
    s = re.sub(r"\.(jpe?g|png|webp)$", "", s)
    s = re.sub(r"[^a-z0-9\u4e00-\u9fff]+", "", s)
    return s

# index: normalized name -> code (first wins)
by_name = {}
for p in products:
    key = norm(p["name"])
    if key and key not in by_name:
        by_name[key] = p["code"]
    # also index by code itself
    by_name[norm(p["code"])] = p["code"]

rows_out = []
matched = 0
unmatched = 0
failed = 0

with open(tmp_list, encoding='utf-8') as f:
    for line in f:
        line = line.rstrip("\n")
        if not line:
            continue
        parts = line.split("\t")
        if len(parts) >= 4 and parts[3] == "FAIL":
            src, _, stem = parts[0], parts[1], parts[2]
            rows_out.append({
                "source": src,
                "processed": "",
                "stem": stem,
                "matched_code": "",
                "matched_name": "",
                "status": "convert_failed",
                "by_code_path": "",
            })
            failed += 1
            continue
        src, processed, stem = parts[0], parts[1], parts[2]
        key = norm(stem)
        code = by_name.get(key)
        matched_name = ""
        status = "unmatched_need_manual_rename"

        if not code:
            # fuzzy: product name contained in stem or vice versa
            best = None
            for p in products:
                nk = norm(p["name"])
                if not nk or len(nk) < 3:
                    continue
                if nk in key or key in nk:
                    best = p
                    break
            if best:
                code = best["code"]
                matched_name = best["name"]

        dest = ""
        if code:
            dest_path = code_dir / f"{code}.jpg"
            shutil.copy2(processed, dest_path)
            dest = str(dest_path)
            if not matched_name:
                for p in products:
                    if p["code"] == code:
                        matched_name = p["name"]
                        break
            status = "auto_renamed"
            matched += 1
        else:
            unmatched += 1

        rows_out.append({
            "source": src,
            "processed": processed,
            "stem": stem,
            "matched_code": code or "",
            "matched_name": matched_name,
            "status": status,
            "by_code_path": dest,
        })

with open(report_path, "w", newline="", encoding="utf-8") as f:
    w = csv.DictWriter(
        f,
        fieldnames=["source", "processed", "stem", "matched_code", "matched_name", "status", "by_code_path"],
    )
    w.writeheader()
    w.writerows(rows_out)

print(f"→ 自动改名到 by_code/: {matched}")
print(f"→ 需人工改名: {unmatched}（仍在 processed/，见 {report_path}）")
if failed:
    print(f"→ 转换失败: {failed}")
PY

rm -f "$tmp_list"

echo
echo "✓ 完成"
echo "  原图      : $RAW_DIR/"
echo "  压缩结果  : $OUT_DIR/   （保留原文件名，便于核对）"
echo "  可给 App  : $CODE_DIR/  （{code}.jpg，能自动对上的）"
echo "  对照表    : $REPORT"
echo "  商品清单  : $PRODUCTS"
