#!/usr/bin/env python3
"""Read cached grade metrics and control the dedicated user monitor service."""

import json
import subprocess
import sys
from pathlib import Path


STATE_PATH = Path("/data/Apps/ZJU-live-better/state/grades.json")
SERVICE = "zju-grade-monitor.service"


def service_active():
    result = subprocess.run(
        ["systemctl", "--user", "is-active", SERVICE],
        capture_output=True,
        text=True,
        timeout=5,
        check=False,
    )
    return result.stdout.strip() == "active"


def main():
    action = sys.argv[1] if len(sys.argv) > 1 else "status"
    if action not in {"status", "start", "stop"}:
        raise ValueError("Unsupported action")

    error = ""
    if action != "status":
        unit_action = "enable" if action == "start" else "disable"
        result = subprocess.run(
            ["systemctl", "--user", unit_action, "--now", SERVICE],
            capture_output=True,
            text=True,
            timeout=15,
            check=False,
        )
        if result.returncode:
            error = result.stderr.strip() or f"{action} failed"

    try:
        state = json.loads(STATE_PATH.read_text(encoding="utf-8"))
    except (FileNotFoundError, json.JSONDecodeError, OSError):
        state = {}

    metrics = state.get("metrics") or {}
    print(json.dumps({
        "active": service_active(),
        "metrics": {
            "gpa": metrics.get("gpa"),
            "majorGpa": metrics.get("majorGpa"),
            "totalCredits": metrics.get("totalCredits"),
        },
        "lastSync": state.get("last_sync") or "",
        "error": error,
    }, ensure_ascii=False))


if __name__ == "__main__":
    try:
        main()
    except (OSError, subprocess.TimeoutExpired, ValueError) as exc:
        print(json.dumps({"active": False, "metrics": {}, "lastSync": "", "error": str(exc)}, ensure_ascii=False))
        sys.exit(1)
