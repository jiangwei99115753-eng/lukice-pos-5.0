#!/usr/bin/env python3
"""Local Menu API diagnostic server (avoids file:// CORS).

Usage:
  python3 tool/menu_api_diag_server.py
  Open http://127.0.0.1:8766/menu_api_test.html
"""

from __future__ import annotations

import json
import urllib.error
import urllib.request
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "dev" / "pos_ui_preview"
HOST = "127.0.0.1"
PORT = 8766
DEFAULT_URL = (
    "https://script.google.com/macros/s/"
    "AKfycbxgrs97lGFO73dShoKNpSvDMvsaT1-Zlo58WeIjHpjJiDSNB85D0a7DE8CRbiKZFH0t/exec"
)


def apps_script_post(url: str, payload: dict) -> dict:
    data = json.dumps(payload).encode("utf-8")
    req = urllib.request.Request(
        url,
        data=data,
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=90) as resp:
            return json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as err:
        loc = err.headers.get("Location")
        if err.code in (301, 302, 303, 307, 308) and loc:
            with urllib.request.urlopen(loc, timeout=90) as resp:
                return json.loads(resp.read().decode("utf-8"))
        body = err.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"HTTP {err.code}: {body[:500]}") from err


class Handler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(ROOT), **kwargs)

    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def do_POST(self):  # noqa: N802
        if self.path.rstrip("/") != "/api":
            self.send_error(404, "Use POST /api")
            return
        length = int(self.headers.get("Content-Length", "0"))
        raw = self.rfile.read(length)
        try:
            body = json.loads(raw.decode("utf-8") or "{}")
            url = str(body.get("url") or DEFAULT_URL).strip()
            payload = body.get("payload")
            if not isinstance(payload, dict):
                raise ValueError("payload must be an object")
            result = apps_script_post(url, payload)
            out = json.dumps(result, ensure_ascii=False).encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(out)))
            self.end_headers()
            self.wfile.write(out)
        except Exception as exc:  # noqa: BLE001
            err = json.dumps({"ok": False, "error": str(exc)}, ensure_ascii=False).encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(err)))
            self.end_headers()
            self.wfile.write(err)

    def log_message(self, fmt: str, *args) -> None:
        print("[%s] %s" % (self.log_date_time_string(), fmt % args))


def main() -> None:
    # macOS Python often lacks certifi; disable verify only for this diag tool.
    try:
        import ssl

        ssl._create_default_https_context = ssl._create_unverified_context  # type: ignore[attr-defined]
    except Exception:
        pass

    server = ThreadingHTTPServer((HOST, PORT), Handler)
    print(f"Serving {ROOT}")
    print(f"Open http://{HOST}:{PORT}/menu_api_test.html")
    print("Ctrl+C to stop")
    server.serve_forever()


if __name__ == "__main__":
    main()
