#!/usr/bin/env python3
"""Re-pin Flutter Android plugin Kotlin to 2.2.0 (same as 4.0 tool/build_p9.sh).

Plugins often ship kotlin-gradle-plugin 1.7/1.8. Release + stdlib 2.2 then fails with
"metadata 2.2.0, expected 1.8.0" and Gradle crawls. Run from the Flutter project root.
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path


def bump(m: re.Match[str]) -> str:
    ver = m.group(2)
    parts = [int(x) for x in re.split(r"[^0-9]+", ver) if x.isdigit()]
    if parts and (parts + [0, 0])[:3] >= [2, 2, 0]:
        return m.group(0)
    return f"{m.group(1)}2.2.0{m.group(3)}"


def pin_file(path: Path) -> bool:
    text = path.read_text()
    orig = text
    text = re.sub(r"(ext\.kotlin_version\s*=\s*['\"])([^'\"]+)(['\"])", bump, text)
    text = re.sub(r"(kotlin_version\s*=\s*['\"])([^'\"]+)(['\"])", bump, text)
    text = re.sub(
        r"(org\.jetbrains\.kotlin:kotlin-gradle-plugin:)([0-9]+\.[0-9]+\.[0-9]+)",
        lambda m: m.group(0)
        if tuple(int(x) for x in m.group(2).split(".")) >= (2, 2, 0)
        else m.group(1) + "2.2.0",
        text,
    )
    if text == orig:
        return False
    path.write_text(text)
    print(f"kotlin pin -> 2.2.0: {path}")
    return True


def main() -> int:
    root = Path(".").resolve()
    plugins_file = root / ".flutter-plugins-dependencies"
    if not plugins_file.exists():
        return 0
    android = json.loads(plugins_file.read_text()).get("plugins", {}).get("android", [])
    changed = 0
    for p in android:
        for name in ("build.gradle", "build.gradle.kts"):
            f = Path(p["path"]) / "android" / name
            if f.exists() and pin_file(f):
                changed += 1
    print(f"plugin kotlin pins updated: {changed}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
