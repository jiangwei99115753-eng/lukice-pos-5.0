#!/usr/bin/env python3
"""Shim: pin_kotlin_22.py 已迁到 apps_script_5.0/pack_upload/。4.0 仍可走本路径。"""
import runpy
from pathlib import Path

runpy.run_path(
    str(Path(__file__).resolve().parents[2] / "pack_upload" / "pin_kotlin_22.py"),
    run_name="__main__",
)
