#!/usr/bin/env python3
"""5.0 versionName + versionCode. Prints: BUILD_NAME BUILD_NUMBER

定稿（2026-11-16）：
  occupied = max(Drive 前缀文件名, tracker, pack_upload/apk 成品名)
  next     = occupied + 1
  若三者皆空 → 51{YYMMDD}0（Asia/Bangkok）
  Drive 读失败 → refuse（禁止静默回落）

只认商户前缀（禁止 api22 / 61*）：
  lukice_pos-p9-5.0-*.apk
  lukice_pos-android-5.0-*.apk
  lukice_pos-linux-5.0-*.zip

不扫 build/ manifest（split-per-abi +1000 会污染）。
Tracker: releases/merchant.version
"""
from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from datetime import datetime
from pathlib import Path
from urllib.parse import quote
from zoneinfo import ZoneInfo

PREFIX_MERCHANT = 51
FLOOR_MERCHANT = 51_000_000
TZ = ZoneInfo("Asia/Bangkok")
ANDROID_MAX = 2_100_000_000
BRAND = "5.0"
DRIVE_FOLDER_ID = "1fp5apD_5WBrOrNBvlUqZC0KSsldo3g3A"

# 短名 …-512611150.apk / 长名 …-5.0.2611152332_512611150.apk
APK_CODE_RE = re.compile(
    r"^lukice_pos-(?:p9|android)-5\.0-(?:5\.0\.\d+[_+])?(\d+)\.apk$",
    re.I,
)
ZIP_CODE_RE = re.compile(
    r"^lukice_pos-linux-5\.0-(?:5\.0\.\d+[_+])?(\d+)\.zip$",
    re.I,
)
# Drive 列表用：文件名里抽 9 位 51*（仍要过前缀门）
CODE_IN_NAME_RE = re.compile(r"(?:[_+]|^|-)(\d{9})\.(?:apk|zip)$", re.I)


def read_prev(path: Path) -> int:
    if not path.exists():
        return 0
    text = path.read_text()
    m = re.search(r"(?:^version:\s*)?[^\s+]+\+(\d+)", text, flags=re.M)
    if m:
        return int(m.group(1))
    m = re.search(r"^(\d+)\s*$", text.strip(), flags=re.M)
    return int(m.group(1)) if m else 0


def code_from_merchant_name(name: str) -> int | None:
    """只收 5.0 商户 p9/android/linux；拒 api22。"""
    n = str(name or "").strip()
    if not n or "api22" in n.lower():
        return None
    m = APK_CODE_RE.search(n) or ZIP_CODE_RE.search(n)
    if not m:
        return None
    code = int(m.group(1))
    if not str(code).startswith(str(PREFIX_MERCHANT)):
        return None
    if code < FLOOR_MERCHANT or code >= ANDROID_MAX:
        return None
    return code


def codes_from_apk_dir(folder: Path) -> list[int]:
    if not folder.is_dir():
        return []
    out: list[int] = []
    for f in folder.glob("*.apk"):
        c = code_from_merchant_name(f.name)
        if c is not None:
            out.append(c)
    for f in folder.glob("*.zip"):
        c = code_from_merchant_name(f.name)
        if c is not None:
            out.append(c)
    return out


def clasp_access_token() -> str:
    cfg_path = Path.home() / ".clasprc.json"
    if not cfg_path.is_file():
        raise SystemExit("refuse: Drive list needs ~/.clasprc.json (clasp OAuth)")
    try:
        cfg = json.loads(cfg_path.read_text())["tokens"]["default"]
    except Exception as e:
        raise SystemExit(f"refuse: cannot read clasp tokens: {e}") from e
    data = (
        f"client_id={cfg['client_id']}"
        f"&client_secret={cfg['client_secret']}"
        f"&refresh_token={cfg['refresh_token']}"
        f"&grant_type=refresh_token"
    )
    try:
        tok = json.loads(
            subprocess.check_output(
                [
                    "curl",
                    "-sS",
                    "--connect-timeout",
                    "8",
                    "https://oauth2.googleapis.com/token",
                    "-d",
                    data,
                ],
                text=True,
            )
        )
    except subprocess.CalledProcessError as e:
        raise SystemExit(f"refuse: clasp token refresh failed: {e}") from e
    access = tok.get("access_token")
    if not access:
        raise SystemExit(f"refuse: clasp token refresh failed: {tok}")
    return str(access)


def drive_codes(folder_id: str = DRIVE_FOLDER_ID) -> list[int]:
    """列出 5.0 夹内商户前缀文件名中的 versionCode。失败则 raise/SystemExit。"""
    access = clasp_access_token()
    codes: list[int] = []
    page_token = ""
    while True:
        q = quote(f"'{folder_id}' in parents and trashed=false")
        url = (
            "https://www.googleapis.com/drive/v3/files"
            f"?q={q}&fields=nextPageToken,files(name)"
            f"&pageSize=200&supportsAllDrives=true&includeItemsFromAllDrives=true"
        )
        if page_token:
            url += f"&pageToken={quote(page_token)}"
        try:
            raw = json.loads(
                subprocess.check_output(
                    [
                        "curl",
                        "-sS",
                        "--connect-timeout",
                        "15",
                        "-H",
                        f"Authorization: Bearer {access}",
                        url,
                    ],
                    text=True,
                )
            )
        except subprocess.CalledProcessError as e:
            raise SystemExit(f"refuse: Drive list failed: {e}") from e
        if raw.get("error"):
            raise SystemExit(f"refuse: Drive list error: {raw['error']}")
        for item in raw.get("files") or []:
            name = str(item.get("name") or "")
            c = code_from_merchant_name(name)
            if c is not None:
                codes.append(c)
                continue
            # 宽松兜底：前缀对且末尾 9 位 51*
            low = name.lower()
            if "api22" in low:
                continue
            if not (
                low.startswith("lukice_pos-p9-5.0-")
                or low.startswith("lukice_pos-android-5.0-")
                or low.startswith("lukice_pos-linux-5.0-")
            ):
                continue
            m = CODE_IN_NAME_RE.search(name)
            if m:
                c2 = int(m.group(1))
                if str(c2).startswith(str(PREFIX_MERCHANT)) and FLOOR_MERCHANT <= c2 < ANDROID_MAX:
                    codes.append(c2)
        page_token = str(raw.get("nextPageToken") or "")
        if not page_token:
            break
    return codes


def make_name(now: datetime) -> str:
    return f"{BRAND}.{now.strftime('%y%m%d%H%M')}"


def make_code(now: datetime, occupied_max: int, any_source: bool) -> int:
    """有来源 → occupied+1；全空 → 当日 51{YYMMDD}0。"""
    yymmdd = now.strftime("%y%m%d")
    day_base = int(f"{PREFIX_MERCHANT}{yymmdd}0")
    if not any_source or occupied_max <= 0:
        nxt = day_base
    else:
        nxt = int(occupied_max) + 1
    if nxt < FLOOR_MERCHANT or nxt >= ANDROID_MAX:
        raise SystemExit(f"refuse: versionCode out of range (occupied={occupied_max} next={nxt})")
    if not str(nxt).startswith(str(PREFIX_MERCHANT)):
        raise SystemExit(
            f"refuse: next code left 51-track (occupied={occupied_max} next={nxt})"
        )
    return nxt


def local_finished_codes(tracker: Path) -> list[int]:
    """只认 pack_upload/apk 与 releases/linux，不扫 build/。"""
    ws = tracker.resolve().parent  # releases/
    ws_root = ws.parent
    pack = ws_root / "pack_upload"
    codes: list[int] = []
    codes += codes_from_apk_dir(pack / "apk")
    codes += codes_from_apk_dir(ws / "linux")
    return codes


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("tracker", help="releases/merchant.version")
    p.add_argument("--write", action="store_true", help="persist new version into tracker")
    p.add_argument("--read", action="store_true", help="print current tracker version without bump")
    args = p.parse_args()
    path = Path(args.tracker)
    if args.read:
        if not path.exists():
            raise SystemExit(f"tracker missing: {path}")
        text = path.read_text()
        m = re.search(r"^([^\s+]+)\+(\d+)", text, flags=re.M)
        if not m:
            raise SystemExit(f"no version in tracker: {path}")
        print(f"{m.group(1)} {m.group(2)}")
        return

    prev = read_prev(path)
    local = local_finished_codes(path)
    drive = drive_codes()
    sources = [c for c in [prev, *local, *drive] if c and c > 0]
    occupied = max(sources) if sources else 0
    now = datetime.now(TZ)
    name = make_name(now)
    code = make_code(now, occupied, bool(sources))
    print(
        f"version next={name}+{code} occupied_max={occupied} "
        f"drive_max={max(drive) if drive else 0} "
        f"local_max={max(local) if local else 0} tracker={prev}",
        file=sys.stderr,
        flush=True,
    )
    if args.write:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(f"{name}+{code}\n")
    print(f"{name} {code}")


if __name__ == "__main__":
    try:
        main()
    except SystemExit:
        raise
    except Exception as e:
        print(f"refuse: next_version_50 failed: {e}", file=sys.stderr)
        raise SystemExit(1) from e
