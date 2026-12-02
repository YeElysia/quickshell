#!/usr/bin/env python3
"""Codex 用量读取：优先问 app-server，失败时回退到本地会话记录。"""
import json
import pathlib
import select
import subprocess
import time

APP_SERVER_TIMEOUT = 10.0


def read_via_app_server():
    """通过 codex app-server 的 account/rateLimits/read 拿实时额度。"""
    try:
        proc = subprocess.Popen(
            ["codex", "app-server", "--listen", "stdio://"],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            text=True,
            bufsize=1,
        )
    except OSError:
        return None

    try:
        def send(message):
            proc.stdin.write(json.dumps(message) + "\n")
            proc.stdin.flush()

        send({
            "jsonrpc": "2.0",
            "id": 1,
            "method": "initialize",
            "params": {"clientInfo": {"name": "desktop-cards", "version": "1.0.0"}},
        })

        deadline = time.monotonic() + APP_SERVER_TIMEOUT
        asked = False
        while time.monotonic() < deadline:
            ready, _, _ = select.select([proc.stdout], [], [], max(0.0, deadline - time.monotonic()))
            if not ready:
                break
            line = proc.stdout.readline()
            if not line:
                break
            try:
                message = json.loads(line)
            except json.JSONDecodeError:
                continue

            if message.get("id") == 1 and not asked:
                asked = True
                send({"jsonrpc": "2.0", "id": 2, "method": "account/rateLimits/read", "params": None})
            elif message.get("id") == 2:
                return message.get("result")
        return None
    except OSError:
        return None
    finally:
        proc.kill()
        try:
            proc.wait(timeout=2)
        except subprocess.TimeoutExpired:
            pass


def newest_codex_limits():
    """回退：从本地会话里找最近一条有实际数值的 rate_limits。"""
    root = pathlib.Path.home() / ".codex" / "sessions"
    if not root.exists():
        return None

    newest = None
    newest_mtime = -1.0
    for path in root.rglob("*.jsonl"):
        try:
            mtime = path.stat().st_mtime
        except OSError:
            continue
        if mtime < newest_mtime:
            continue
        try:
            with path.open("r", encoding="utf-8", errors="ignore") as handle:
                for line in handle:
                    try:
                        item = json.loads(line)
                    except json.JSONDecodeError:
                        continue
                    payload = item.get("payload", item)
                    limits = payload.get("rate_limits") if isinstance(payload, dict) else None
                    # 新版 Codex 会写入 primary/secondary 都为 null 的占位记录，跳过它们
                    if limits and (limits.get("primary") or limits.get("secondary")):
                        newest = limits
                        newest_mtime = mtime
        except OSError:
            continue
    return newest


def normalise_limit(value):
    if not isinstance(value, dict):
        return {"used": 0, "window": 0, "reset": 0}
    used = value.get("used_percent")
    if used is None:
        used = value.get("usedPercent")
    reset = value.get("resets_at")
    if reset is None:
        reset = value.get("resetsAt")
    window = value.get("window_minutes")
    if window is None:
        window = value.get("windowDurationMins")
    return {
        "used": float(used or 0),
        "window": int(window or 0),
        "reset": int(reset or 0),
    }


def main():
    result = None
    source = None

    live = read_via_app_server()
    if isinstance(live, dict):
        by_id = live.get("rateLimitsByLimitId") or {}
        limits = by_id.get("codex") or live.get("rateLimits")
        if isinstance(limits, dict) and (limits.get("primary") or limits.get("secondary")):
            result = limits
            source = "app-server"

    if result is None:
        limits = newest_codex_limits()
        if limits:
            # 本地记录可能是旧的：reset 时间都过了就不再当作有效数据
            resets = [
                int(window.get("resets_at") or window.get("resetsAt") or 0)
                for window in (limits.get("primary"), limits.get("secondary"))
                if isinstance(window, dict)
            ]
            if not resets or any(reset == 0 or reset > time.time() for reset in resets):
                result = limits
                source = "sessions"

    limits = result or {}
    print(json.dumps({
        "codex": {
            "primary": normalise_limit(limits.get("primary")),
            "secondary": normalise_limit(limits.get("secondary")),
            "plan": limits.get("plan_type") or limits.get("planType") or "—",
            "available": bool(limits),
            "source": source,
        },
        "claude": {"available": False, "label": "未配置额度源"},
    }, ensure_ascii=False))


if __name__ == "__main__":
    main()
