#!/usr/bin/env python3
"""5.0 versionName + versionCode. Prints: BUILD_NAME BUILD_NUMBER

Rule:
  versionName = 5.0.YYMMDD          (display only)
  versionCode = max(unix_min, tracker+1, shipped artifact codes+1, floor)

Tracker: releases/merchant.version (51 track) or releases/api22.version (61 track).
"""
from __future__ import annotations

import argparse
import re
import time
from pathlib import Path

FLOOR_MERCHANT = 51_000_000
FLOOR_API22 = 61_000_000
APK_CODE_RE = re.compile(r"(?:[_+](\d+)|-(\d+))\.apk$", re.I)
ZIP_CODE_RE = re.compile(r"-(\d+)\.zip$", re.I)
MANIFEST_CODE_RE = re.compile(r'android:versionCode="(\d+)"')


def read_prev(path: Path) -> int:
    if not path.exists():
        return 0
    text = path.read_text()
    m = re.search(r"(?:^version:\s*)?[^\s+]+\+(\d+)", text, flags=re.M)
    if m:
        return int(m.group(1))
    m = re.search(r"^(\d+)\s*$", text.strip(), flags=re.M)
    return int(m.group(1)) if m else 0


def codes_from_apk_dir(folder: Path, prefix: str) -> list[int]:
    if not folder.is_dir():
        return []
    out: list[int] = []
    for f in folder.glob("*.apk"):
        name = f.name
        if prefix and not name.startswith(prefix):
            continue
        m = APK_CODE_RE.search(name)
        if not m:
            continue
        raw = m.group(1) or m.group(2)
        if raw:
            out.append(int(raw))
    return out


def codes_from_zip_dir(folder: Path, prefix: str) -> list[int]:
    if not folder.is_dir():
        return []
    out: list[int] = []
    for f in folder.glob("*.zip"):
        if prefix and not f.name.startswith(prefix):
            continue
        m = ZIP_CODE_RE.search(f.name)
        if m:
            out.append(int(m.group(1)))
    return out


def codes_from_manifests(root: Path) -> list[int]:
    if not root.is_dir():
        return []
    out: list[int] = []
    for manifest in root.glob("**/AndroidManifest.xml"):
        try:
            text = manifest.read_text(errors="ignore")
        except OSError:
            continue
        m = MANIFEST_CODE_RE.search(text)
        if m:
            out.append(int(m.group(1)))
    return out


def shipped_codes(tracker: Path) -> list[int]:
    ws = tracker.resolve().parent
    if tracker.name == "pubspec.yaml":
        ws_root = tracker.resolve().parent.parent
        codes: list[int] = []
        for prefix in ("lukice_pos_admin-android-5.0", "lukice_pos_admin-p9-5.0"):
            codes += codes_from_apk_dir(ws_root / "releases" / "admin-android", prefix)
            codes += codes_from_apk_dir(
                tracker.resolve().parent / "build" / "app" / "outputs" / "flutter-apk",
                prefix,
            )
        codes += codes_from_manifests(tracker.resolve().parent / "build" / "app")
        return codes

    ws_root = ws.parent if tracker.name.endswith(".version") else ws
    app60 = ws_root / "merchant"
    codes: list[int] = []

    if tracker.name == "api22.version":
        prefix = "lukice_pos-api22-5.0"
        codes += codes_from_apk_dir(ws / "api22", prefix)
        codes += codes_from_apk_dir(app60 / "releases" / "api22", prefix)
        codes += codes_from_manifests(app60 / "build" / "app")
        return codes

    for prefix in ("lukice_pos-android-5.0", "lukice_pos-p9-5.0"):
        codes += codes_from_apk_dir(app60 / "build" / "app" / "outputs" / "flutter-apk", prefix)
        codes += codes_from_apk_dir(ws, prefix)
    codes += codes_from_zip_dir(ws / "linux", "lukice_pos-linux-5.0")
    codes += codes_from_manifests(app60 / "build" / "app")
    return codes


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("tracker", help="releases/merchant.version or releases/api22.version")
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
    shipped = shipped_codes(path)
    shipped_max = max(shipped) if shipped else 0
    floor = FLOOR_API22 if path.name == "api22.version" else FLOOR_MERCHANT
    name = time.strftime("5.0.%y%m%d")
    if path.name == "api22.version":
        name = f"{name}-api22"
    code = max(int(time.time() // 60), prev + 1, shipped_max + 1, floor)
    if args.write:
        if path.name == "pubspec.yaml":
            text = path.read_text()
            text2, n = re.subn(r"^version:\s*.+$", f"version: {name}+{code}", text, count=1, flags=re.M)
            if n != 1:
                raise SystemExit(f"failed to update version in {path}")
            path.write_text(text2)
        else:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(f"{name}+{code}\n")
    print(f"{name} {code}")


if __name__ == "__main__":
    main()
