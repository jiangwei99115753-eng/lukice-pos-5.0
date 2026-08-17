#!/usr/bin/env python3
"""Upload ~/Desktop/產品圖片/*.jpg to the Drive product-image folder.

Uses clasp OAuth (~/.clasprc.json). Replaces same-named files in-place.
State: ~/.local/state/lukice_product_images/uploaded.json

Env:
  PRODUCT_IMAGES_DIR   default ~/Desktop/產品圖片
  PRODUCT_IMAGE_FOLDER_ID  default 1hO2Q1yI5hUUXlTZdY-TZvcIB7aZzDEVO
"""
from __future__ import annotations

import json
import os
import subprocess
import sys
import time
from pathlib import Path

FOLDER_ID = os.environ.get(
    "PRODUCT_IMAGE_FOLDER_ID", "1hO2Q1yI5hUUXlTZdY-TZvcIB7aZzDEVO"
)
IMAGES_DIR = Path(
    os.environ.get("PRODUCT_IMAGES_DIR", str(Path.home() / "Desktop" / "產品圖片"))
)
STATE_DIR = Path.home() / ".local" / "state" / "lukice_product_images"
STATE_FILE = STATE_DIR / "uploaded.json"
MAX_BYTES = 200 * 1024


def log(msg: str) -> None:
    print(f"{time.strftime('%Y-%m-%d %H:%M:%S')} {msg}", flush=True)


def clasp_access_token() -> str:
    cfg = json.loads((Path.home() / ".clasprc.json").read_text())["tokens"]["default"]
    data = (
        f"client_id={cfg['client_id']}"
        f"&client_secret={cfg['client_secret']}"
        f"&refresh_token={cfg['refresh_token']}"
        f"&grant_type=refresh_token"
    )
    out = subprocess.check_output(
        ["curl", "-sS", "https://oauth2.googleapis.com/token", "-d", data],
        text=True,
    )
    tok = json.loads(out)
    if "access_token" not in tok:
        raise RuntimeError(f"token refresh failed: {out[:400]}")
    return tok["access_token"]


def curl_json(args: list[str]) -> dict:
    out = subprocess.check_output(["curl", "-sS", *args], text=True)
    if not out.strip():
        return {}
    return json.loads(out)


def load_state() -> dict:
    if STATE_FILE.exists():
        return json.loads(STATE_FILE.read_text())
    return {}


def save_state(state: dict) -> None:
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    STATE_FILE.write_text(json.dumps(state, indent=2, ensure_ascii=False) + "\n")


def list_folder_by_name(access: str) -> dict[str, str]:
    """name(lower) -> fileId for files in product folder."""
    from urllib.parse import quote

    q = (
        f"'{FOLDER_ID}' in parents and trashed=false "
        f"and mimeType contains 'image/'"
    )
    names: dict[str, str] = {}
    page_token = ""
    while True:
        qs = (
            f"q={quote(q)}"
            f"&fields=nextPageToken,files(id,name)"
            f"&pageSize=1000"
            f"&supportsAllDrives=true"
            f"&includeItemsFromAllDrives=true"
        )
        if page_token:
            qs += f"&pageToken={quote(page_token)}"
        data = curl_json(
            [
                "-H",
                f"Authorization: Bearer {access}",
                f"https://www.googleapis.com/drive/v3/files?{qs}",
            ]
        )
        if "error" in data:
            raise RuntimeError(json.dumps(data["error"], ensure_ascii=False))
        for f in data.get("files") or []:
            names[str(f["name"]).lower()] = f["id"]
        page_token = data.get("nextPageToken") or ""
        if not page_token:
            break
    return names


def upload_or_replace(access: str, path: Path, existing_id: str | None) -> str:
    size = path.stat().st_size

    def start_session(method: str, url: str, meta_json: str) -> str:
        init = subprocess.run(
            [
                "curl",
                "-sS",
                "-D",
                "-",
                "-o",
                "/tmp/drive_img_init_body.txt",
                "-X",
                method,
                url,
                "-H",
                f"Authorization: Bearer {access}",
                "-H",
                "Content-Type: application/json; charset=UTF-8",
                "-H",
                "X-Upload-Content-Type: image/jpeg",
                "-H",
                f"X-Upload-Content-Length: {size}",
                "-d",
                meta_json,
            ],
            capture_output=True,
            text=True,
            check=True,
        )
        for line in init.stdout.splitlines():
            if line.lower().startswith("location:"):
                return line.split(":", 1)[1].strip()
        body = Path("/tmp/drive_img_init_body.txt").read_text()[:500]
        raise RuntimeError(f"no upload location: {body}")

    def put_bytes(loc: str) -> dict:
        up = subprocess.check_output(
            [
                "curl",
                "-sS",
                "-X",
                "PUT",
                loc,
                "-H",
                f"Authorization: Bearer {access}",
                "-H",
                "Content-Type: image/jpeg",
                "-H",
                f"Content-Length: {size}",
                "--data-binary",
                f"@{path}",
            ],
            text=True,
        )
        try:
            info = json.loads(up)
        except json.JSONDecodeError as e:
            raise RuntimeError(f"bad upload response: {up[:400]}") from e
        if info.get("error"):
            raise RuntimeError(json.dumps(info["error"], ensure_ascii=False)[:400])
        if not info.get("id"):
            raise RuntimeError(f"upload missing id: {up[:400]}")
        return info

    def share(file_id: str) -> None:
        subprocess.run(
            [
                "curl",
                "-sS",
                "-X",
                "POST",
                f"https://www.googleapis.com/drive/v3/files/{file_id}/permissions"
                "?supportsAllDrives=true",
                "-H",
                f"Authorization: Bearer {access}",
                "-H",
                "Content-Type: application/json",
                "-d",
                json.dumps({"role": "reader", "type": "anyone"}),
            ],
            capture_output=True,
            text=True,
            check=False,
        )

    # clasp OAuth is typically drive.file — can only update files this app created.
    if existing_id:
        try:
            loc = start_session(
                "PATCH",
                f"https://www.googleapis.com/upload/drive/v3/files/{existing_id}"
                "?uploadType=resumable&supportsAllDrives=true",
                "{}",
            )
            info = put_bytes(loc)
            share(info["id"])
            return info["id"]
        except Exception as e:
            log(f"replace skipped ({path.name}): {e} → create new")

    meta = json.dumps({"name": path.name, "parents": [FOLDER_ID]})
    loc = start_session(
        "POST",
        "https://www.googleapis.com/upload/drive/v3/files"
        "?uploadType=resumable&supportsAllDrives=true",
        meta,
    )
    info = put_bytes(loc)
    share(info["id"])
    return info["id"]


def file_fingerprint(path: Path) -> str:
    st = path.stat()
    return f"{st.st_size}:{int(st.st_mtime)}"


def normalize_local_jpgs(directory: Path) -> list[Path]:
    """Ensure only *.jpg remain (rename/remove .jpeg duplicates)."""
    for path in list(directory.iterdir()):
        if not path.is_file() or path.name.startswith("."):
            continue
        if path.suffix.lower() != ".jpeg":
            continue
        target = path.with_suffix(".jpg")
        if target.exists():
            path.unlink(missing_ok=True)
        else:
            path.rename(target)
    return sorted(
        p
        for p in directory.iterdir()
        if p.is_file() and p.suffix.lower() == ".jpg" and not p.name.startswith(".")
    )


def main() -> int:
    if not IMAGES_DIR.is_dir():
        log(f"missing dir {IMAGES_DIR}")
        return 1

    jpgs = normalize_local_jpgs(IMAGES_DIR)
    if not jpgs:
        log("no jpg files")
        return 0

    state = load_state()
    access = clasp_access_token()
    remote = list_folder_by_name(access)

    uploaded = 0
    skipped = 0
    failed = 0
    for path in jpgs:
        name = path.name  # already .jpg
        key = name.lower()
        fp = file_fingerprint(path)
        prev = state.get(key) or {}
        if prev.get("fp") == fp and prev.get("id") and key in remote:
            skipped += 1
            continue
        if path.stat().st_size > MAX_BYTES:
            log(f"skip oversize {path.name} ({path.stat().st_size} B)")
            skipped += 1
            continue

        # Only PATCH files we previously uploaded (drive.file scope). Else create new
        # (MenuImages picks newest by updated time).
        existing_id = prev.get("id") if prev.get("id") else None

        try:
            file_id = upload_or_replace(access, path, existing_id)
            state[key] = {"fp": fp, "id": file_id, "name": name}
            remote[key] = file_id
            uploaded += 1
            log(f"upload {name} → {file_id}")
            time.sleep(0.3)
        except Exception as e:
            failed += 1
            log(f"FAIL {name}: {e}")
            if "401" in str(e) or "Invalid Credentials" in str(e):
                access = clasp_access_token()

    save_state(state)
    log(f"done uploaded={uploaded} skipped={skipped} failed={failed} total={len(jpgs)}")
    if uploaded > 0 and failed == 0:
        trigger_sheet_image_sync()
    elif uploaded > 0:
        # Still try sheet sync for the ones that succeeded
        trigger_sheet_image_sync()
    return 1 if failed else 0


def trigger_sheet_image_sync() -> None:
    """Ask Apps Script to write Drive imageUrl into Menu sheet."""
    url = os.environ.get(
        "APPS_SCRIPT_URL",
        "https://script.google.com/macros/s/AKfycbw5h55UMep7iccOVU3171uAnvG4sLsZsVV6m4v81X4JwCmljFAYGOJSuQP5aNRB0UJCYA/exec",
    ).strip()
    if not url:
        log("skip sheet sync: no APPS_SCRIPT_URL")
        return
    body = '{"action":"syncProductImages"}'
    try:
        # Apps Script returns 302 → echo URL with JSON (GET).
        headers = subprocess.check_output(
            [
                "curl",
                "-sS",
                "-D",
                "-",
                "-o",
                "/dev/null",
                "-X",
                "POST",
                url,
                "-H",
                "Content-Type: application/json",
                "--data-binary",
                body,
                "--max-redirs",
                "0",
            ],
            text=True,
        )
        loc = None
        for line in headers.splitlines():
            if line.lower().startswith("location:"):
                loc = line.split(":", 1)[1].strip()
                break
        if not loc:
            log("sheet sync: no redirect location")
            return
        raw = subprocess.check_output(["curl", "-sS", "-L", loc], text=True)
        data = json.loads(raw)
        payload = data.get("data") if isinstance(data, dict) and "data" in data else data
        log(
            "sheet sync ok "
            f"updated={payload.get('updated')} unchanged={payload.get('unchanged')} "
            f"error={payload.get('error') or '-'}"
        )
    except Exception as e:
        log(f"sheet sync FAIL: {e}")


if __name__ == "__main__":
    sys.exit(main())
