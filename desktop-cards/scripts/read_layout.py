#!/usr/bin/env python3
import json
from pathlib import Path

DEFAULTS = {
    "profile": {"anchor": "top-left", "x": 22, "y": 46, "width": 286, "height": 92},
    "leftStack": {"anchor": "bottom-left", "x": 22, "y": 24, "width": 960},
    # 右侧单列，高度由内容决定
    "desktop": {"anchor": "top-right", "x": 34, "y": 46, "width": 304},
}

path = Path(__file__).resolve().parents[1] / "layout.json"
try:
    data = json.loads(path.read_text(encoding="utf-8"))
except (OSError, ValueError):
    data = {}
for key, value in DEFAULTS.items():
    if not isinstance(data.get(key), dict):
        data[key] = value
    else:
        data[key] = {**value, **data[key]}
print(json.dumps(data, ensure_ascii=False))
