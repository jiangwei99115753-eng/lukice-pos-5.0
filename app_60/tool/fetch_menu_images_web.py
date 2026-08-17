#!/usr/bin/env python3
"""
按 products.csv 上网搜图并下载到 menu_images/by_code/{code}.jpg

优先 Openverse（CC 图库），失败再用 Wikimedia Commons。
旅游类搜索词带 "vang vieng"；重复商品共用一张图。

用法：
  .venv_img/bin/python tool/fetch_menu_images_web.py
  .venv_img/bin/python tool/fetch_menu_images_web.py --only Beverages
  .venv_img/bin/python tool/fetch_menu_images_web.py --force
"""
from __future__ import annotations

import argparse
import csv
import hashlib
import json
import shutil
import subprocess
import sys
import time
import urllib.parse
import urllib.request
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PRODUCTS = ROOT / "menu_images" / "products.csv"
OUT_DIR = ROOT / "menu_images" / "by_code"
CACHE_DIR = ROOT / "menu_images" / "web_cache"
REPORT = ROOT / "menu_images" / "web_fetch_report.csv"

UA = "LukicePOS/1.0 (menu image fetch; local POS)"

LOCAL_GROUPS = {
    "Accommodation",
    "Activities",
    "BUS",
    "Balloon & Paragliding",
    "Buggy",
    "Shuttle & Transport",
    "Train",
}

SHARE_ALIASES: dict[str, str] = {
    "g1000001": "laundry_vang_vieng",
    "g1000002": "laundry_vang_vieng",
    "g1000003": "laundry_vang_vieng",
    "g1000004": "laundry_vang_vieng",
    "g1000005": "laundry_vang_vieng",
    "g1000006": "laundry_vang_vieng",
    "g1000007": "laundry_vang_vieng",
    "g1000008": "laundry_vang_vieng",
    "g1000009": "laundry_vang_vieng",
    "g1000010": "laundry_vang_vieng",
    "f1000001": "buggy_vang_vieng",
    "f1000002": "buggy_vang_vieng",
    "f1000003": "buggy_vang_vieng",
    "f1000004": "buggy_vang_vieng",
    "b1000001": "room_vang_vieng_mountain",
    "b1000002": "room_vang_vieng_double",
    "b1000003": "room_vang_vieng_twin",
    "c1000001": "rock_climbing_vang_vieng",
    "c1000003": "rock_climbing_vang_vieng",
    "c1000002": "tour_vang_vieng",
    "c1000004": "tour_vang_vieng",
    "d1000003": "sleeping_bus_laos",
    "d1000004": "sleeping_bus_laos",
    "d1000006": "sleeping_bus_laos",
    "d1000009": "sleeping_bus_laos",
    "d1000010": "sleeping_bus_laos",
    "d1000012": "sleeping_bus_laos",
    "d1000014": "sleeping_bus_laos",
    "d1000015": "sleeping_bus_laos",
    "d1000016": "sleeping_bus_laos",
    "d1000019": "sleeping_bus_laos",
    "d1000021": "sleeping_bus_laos",
    "j1000001": "pepsi_cola_cans",
    "j1000005": "pepsi_large_bottle",
    "j1000006": "pepsi_glass_bottle",
    "j1000007": "beer_lao_can",
    "j1000008": "beer_lao_big",
    "j1000009": "bottled_water",
    "j1000010": "bottled_water_big",
}


def search_query(code: str, name: str, group: str) -> tuple[str, str]:
    if code in SHARE_ALIASES:
        key = SHARE_ALIASES[code]
    else:
        key = code

    name_clean = name.replace("PRIVSTE", "PRIVATE").strip()

    if group in LOCAL_GROUPS:
        q = f"vang vieng {name_clean}"
        if group == "BUS" and "sleeping" in name_clean.lower():
            q = "vang vieng sleeping bus"
        elif group == "BUS" and (
            "van" in name_clean.lower() or "VV-VTE" in name or "PRIVATE VAN" in name_clean.upper()
        ):
            q = "vang vieng private van"
        elif group == "Balloon & Paragliding":
            q = "vang vieng hot air balloon" if "balloon" in name_clean.lower() else "vang vieng paragliding"
        elif group == "Buggy":
            q = "vang vieng buggy"
        elif group == "Accommodation":
            if "mountain" in name_clean.lower():
                q = "vang vieng hotel mountain view"
            elif "twin" in name_clean.lower():
                q = "vang vieng hotel twin room"
            else:
                q = "vang vieng hotel double room"
        elif "kayak" in name_clean.lower():
            q = "vang vieng kayaking"
        elif "tubing" in name_clean.lower():
            q = "vang vieng river tubing"
        elif "zipline" in name_clean.lower() or "zip" in name_clean.lower():
            q = "vang vieng zipline"
        elif "scooter" in name_clean.lower():
            q = "vang vieng scooter"
        elif "tutu" in name_clean.lower():
            q = "vang vieng tuk tuk"
        elif "train" in group.lower() or "Luang Prabang" in name_clean:
            q = "vang vieng luang prabang train"
        elif "shuttle" in name_clean.lower() or "bus to Vientiane" in name_clean or "VV-VTE" in name:
            q = "vang vieng bus vientiane"
        elif "bridge" in name_clean.lower() or "THAI" in name_clean:
            q = "nong khai friendship bridge"
        elif "Bangkok" in name_clean:
            q = "laos thailand bus"
    elif group == "Beverages":
        if "Somersby" in name_clean:
            q = "Somersby cider"
        elif "Sting" in name_clean:
            q = "Sting energy drink"
        elif "Soju" in name_clean:
            q = "soju bottle"
        elif "Oishi" in name_clean:
            q = "Oishi green tea"
        elif "Beer Lao" in name_clean and ("Dark" in name_clean or "big" in name_clean):
            q = "Beer Lao bottle"
        elif "Beer Lao" in name_clean:
            q = "Beer Lao can"
        elif "Large" in name_clean and "Pepsi" in name_clean:
            q = "Pepsi bottle"
        elif "Glass" in name_clean:
            q = "Pepsi glass bottle"
        elif "Water" in name_clean or "water" in name_clean:
            q = "bottled water"
        else:
            q = "Pepsi cola cans"
    elif group == "Laundry":
        q = "laundry clothes"
    elif group == "General":
        if "Gas" in name_clean:
            q = "gasoline pump"
        elif "Expense" in name_clean:
            q = "cash money"
        else:
            q = "motorcycle repair"
    else:
        q = name_clean

    if code not in SHARE_ALIASES:
        key = "q_" + hashlib.md5(q.encode()).hexdigest()[:12]
    return key, q


def http_get_json(url: str) -> dict:
    # Prefer curl: macOS Python often lacks certifi roots → SSL failures with urllib.
    try:
        raw = subprocess.check_output(
            ["curl", "-fsSL", "--max-time", "30", "-A", UA, url],
            stderr=subprocess.DEVNULL,
        )
        return json.loads(raw.decode("utf-8", errors="replace"))
    except Exception:
        req = urllib.request.Request(url, headers={"User-Agent": UA, "Accept": "application/json"})
        with urllib.request.urlopen(req, timeout=30) as resp:
            return json.loads(resp.read().decode("utf-8", errors="replace"))


def openverse_urls(query: str, limit: int = 8) -> list[str]:
    q = urllib.parse.quote(query)
    url = f"https://api.openverse.org/v1/images/?q={q}&page_size={limit}"
    try:
        data = http_get_json(url)
    except Exception as e:
        print(f"  openverse error: {e}")
        return []
    out = []
    for item in data.get("results") or []:
        u = (item.get("url") or "").strip()
        if u.startswith("http"):
            out.append(u)
    return out


def wikimedia_urls(query: str, limit: int = 5) -> list[str]:
    q = urllib.parse.quote(query)
    url = (
        "https://commons.wikimedia.org/w/api.php"
        f"?action=query&generator=search&gsrnamespace=6&gsrsearch={q}"
        f"&gsrlimit={limit}&prop=imageinfo&iiprop=url&format=json"
    )
    try:
        data = http_get_json(url)
    except Exception as e:
        print(f"  wikimedia error: {e}")
        return []
    out = []
    for page in (data.get("query") or {}).get("pages", {}).values():
        infos = page.get("imageinfo") or []
        if infos:
            u = (infos[0].get("url") or "").strip()
            if u.startswith("http"):
                out.append(u)
    return out


def candidate_urls(query: str) -> list[str]:
    urls = openverse_urls(query)
    if len(urls) < 2:
        urls.extend(wikimedia_urls(query))
    seen: set[str] = set()
    out: list[str] = []
    for u in urls:
        if u not in seen:
            seen.add(u)
            out.append(u)
    return out


def download(url: str, dest: Path) -> bool:
    dest.parent.mkdir(parents=True, exist_ok=True)
    tmp = dest.with_suffix(".part")
    out = dest if dest.suffix.lower() == ".jpg" else dest.with_suffix(".jpg")
    try:
        subprocess.run(
            ["curl", "-fsSL", "--max-time", "45", "-A", UA, "-o", str(tmp), url],
            check=True,
        )
        if not tmp.exists() or tmp.stat().st_size < 3000:
            tmp.unlink(missing_ok=True)
            return False
        r = subprocess.run(
            ["sips", "-Z", "512", "-s", "format", "jpeg", str(tmp), "--out", str(out)],
            capture_output=True,
        )
        tmp.unlink(missing_ok=True)
        if r.returncode != 0 or not out.exists() or out.stat().st_size < 2000:
            out.unlink(missing_ok=True)
            return False
        subprocess.run(["sips", "-s", "formatOptions", "70", str(out)], capture_output=True)
        if out != dest:
            shutil.move(str(out), str(dest))
        return True
    except Exception:
        tmp.unlink(missing_ok=True)
        return False


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", help="只处理某个 group，如 Beverages")
    ap.add_argument("--force", action="store_true")
    ap.add_argument("--sleep", type=float, default=0.6)
    args = ap.parse_args()

    products = list(csv.DictReader(PRODUCTS.open(encoding="utf-8")))
    if args.only:
        products = [p for p in products if p["group"] == args.only]
    if not products:
        print("没有要处理的商品")
        return 1

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    CACHE_DIR.mkdir(parents=True, exist_ok=True)

    buckets: dict[str, list[dict]] = defaultdict(list)
    queries: dict[str, str] = {}
    for p in products:
        key, q = search_query(p["code"], p["name"], p["group"])
        buckets[key].append(p)
        queries[key] = q

    print(f"商品 {len(products)} → 唯一搜索 {len(buckets)}")
    report = []

    for i, (key, rows) in enumerate(buckets.items(), 1):
        q = queries[key]
        codes = [r["code"] for r in rows]
        if not args.force and all((OUT_DIR / f"{c}.jpg").exists() for c in codes):
            print(f"[{i}/{len(buckets)}] skip {codes[0]}… ← {q}")
            for c in codes:
                report.append({"code": c, "query": q, "status": "skipped_exists", "share_key": key})
            continue

        cache_path = CACHE_DIR / f"{key}.jpg"
        ok = cache_path.exists() and cache_path.stat().st_size > 2000 and not args.force
        if not ok:
            print(f"[{i}/{len(buckets)}] search: {q}")
            urls = candidate_urls(q)
            time.sleep(args.sleep)
            if not urls:
                print("  ✗ 无结果")
                for c in codes:
                    report.append({"code": c, "query": q, "status": "no_result", "share_key": key})
                continue
            ok = False
            for url in urls[:6]:
                print(f"  ↓ {url[:90]}…")
                if download(url, cache_path):
                    ok = True
                    break
                time.sleep(0.3)
            if not ok:
                print("  ✗ 下载失败")
                for c in codes:
                    report.append({"code": c, "query": q, "status": "download_failed", "share_key": key})
                continue
        else:
            print(f"[{i}/{len(buckets)}] cache {key} ← {q}")

        for c in codes:
            dest = OUT_DIR / f"{c}.jpg"
            shutil.copy2(cache_path, dest)
            report.append({"code": c, "query": q, "status": "ok", "share_key": key})
            print(f"  → {dest.name}")

    with REPORT.open("w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=["code", "query", "status", "share_key"])
        w.writeheader()
        w.writerows(report)

    ok_n = sum(1 for r in report if r["status"] == "ok")
    print(f"\n完成: ok={ok_n}/{len(products)}  报告: {REPORT}")
    print(f"输出: {OUT_DIR}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
