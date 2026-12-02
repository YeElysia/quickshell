#!/usr/bin/env python3
"""Read attendance state and control the dedicated user monitor service."""

import json
import subprocess
import sys
from pathlib import Path


STATE_PATH = Path("/data/Apps/ZJU-live-better/state/attendance.json")
SERVICE = "zju-attendance-monitor.service"


def service_active():
    result = subprocess.run(
        ["systemctl", "--user", "is-active", SERVICE],
        capture_output=True,
        text=True,
        timeout=5,
        check=False,
    )
    return result.stdout.strip() == "active"


def read_state():
    try:
        return json.loads(STATE_PATH.read_text(encoding="utf-8"))
    except (FileNotFoundError, json.JSONDecodeError, OSError):
        return {}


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

    state = read_state()
    status = state.get("status") or {}
    events = state.get("events") or {}
    ordered = sorted(
        events.values(), key=lambda event: event.get("at", ""), reverse=True
    )
    latest = ordered[0] if ordered else {}
    last_message = latest.get("message") or ""
    print(
        json.dumps(
            {
                "active": service_active(),
                "mode": status.get("mode") or "starting",
                "nextStart": status.get("nextStart") or "",
                "pending": sum(
                    1 for event in events.values() if not event.get("notified")
                ),
                "lastEvent": last_message.splitlines()[0]
                if last_message.splitlines()
                else "",
                "lastAt": latest.get("at") or "",
                "error": error,
            },
            ensure_ascii=False,
        )
    )


if __name__ == "__main__":
    try:
        main()
    except (OSError, subprocess.TimeoutExpired, ValueError) as exc:
        print(
            json.dumps(
                {
                    "active": False,
                    "mode": "stopped",
                    "nextStart": "",
                    "pending": 0,
                    "lastEvent": "",
                    "lastAt": "",
                    "error": str(exc),
                },
                ensure_ascii=False,
            )
        )
        sys.exit(1)
