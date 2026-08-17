#!/usr/bin/env python3
"""Shim: next_version_50.py 已迁到 apps_script_5.0/pack_upload/。"""
import runpy
from pathlib import Path

runpy.run_path(
    str(Path(__file__).resolve().parents[2] / "pack_upload" / "next_version_50.py"),
    run_name="__main__",
)
