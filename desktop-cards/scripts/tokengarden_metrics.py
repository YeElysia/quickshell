#!/usr/bin/env python3
"""Read a small, local-only TokenGarden usage summary for the desktop card."""

import json
import os
import sqlite3
import time
from pathlib import Path
from datetime import datetime
from datetime import timedelta


def main():
    config = {}
    try:
        config = json.loads((Path(__file__).resolve().parents[1] / "config.json").read_text(encoding="utf-8"))
    except (OSError, ValueError):
        pass
    token_config = config.get("tokenGarden", {})
    path = os.environ.get(
        "TOKEN_GARDEN_DB", token_config.get("database", "/home/yee/.antigravity_tools/token_stats.db")
    )
    now = time.time()
    result = {
        "available": False,
        "total": 0,
        "requests": 0,
        "lastHour": 0,
        "lastHourRequests": 0,
        "hourlyAvailable": False,
        "lastAt": "—",
        "days": [],
    }
    try:
        cache = token_config.get("cache", "/home/yee/.cache/tokengarden/remote-stats.json")
        with open(cache, encoding="utf-8") as remote_file:
            remote = json.load(remote_file)
        rows = remote.get("rows")
        if not isinstance(rows, list):
            raise ValueError("invalid remote cache")
        today = datetime.now().date()
        daily = {}
        daily_requests = {}
        for row in rows:
            day = row.get("date")
            if not day:
                continue
            daily[day] = daily.get(day, 0) + int(row.get("input", 0)) + int(row.get("output", 0))
            requests = row.get("requests")
            if requests is not None:
                daily_requests[day] = daily_requests.get(day, 0) + int(requests)
        start = today - timedelta(days=29)
        grid_start = start - timedelta(days=start.weekday())
        grid_end = today + timedelta(days=6 - today.weekday())
        days = [
            {
                "date": (grid_start + timedelta(days=offset)).isoformat(),
                "total": daily.get((grid_start + timedelta(days=offset)).isoformat(), 0),
            }
            for offset in range((grid_end - grid_start).days + 1)
        ]
        recent_days = {today.isoformat()}
        pulled = remote.get("pulledAt")
        result.update(
            {
                "available": True,
                "total": sum(daily.get(day, 0) for day in recent_days),
                "requests": sum(daily_requests.get(day, 0) for day in recent_days),
                "lastHour": 0,
                "lastHourRequests": 0,
                "hourlyAvailable": False,
                "lastAt": datetime.fromisoformat(pulled.replace("Z", "+00:00")).astimezone().strftime("%H:%M") if pulled else "—",
                "days": days,
            }
        )
        print(json.dumps(result, ensure_ascii=False))
        return
    except (OSError, ValueError, TypeError, json.JSONDecodeError):
        pass

    try:
        db = sqlite3.connect(f"file:{path}?immutable=1", uri=True, timeout=1)
        try:
            total, requests = db.execute(
                """
                SELECT COALESCE(SUM(total_tokens), 0), COUNT(*)
                FROM token_usage
                WHERE date(timestamp, 'unixepoch', 'localtime') = date('now', 'localtime')
                """,
                (),
            ).fetchone()
            last_hour, last_hour_requests = db.execute(
                """
                SELECT COALESCE(SUM(total_tokens), 0), COUNT(*)
                FROM token_usage
                WHERE timestamp >= ?
                """,
                (now - 60 * 60,),
            ).fetchone()
            last = db.execute(
                "SELECT MAX(timestamp) FROM token_usage WHERE timestamp >= ?",
                (now - 24 * 60 * 60,),
            ).fetchone()[0]
            daily_rows = db.execute(
                """
                SELECT date(timestamp, 'unixepoch', 'localtime') AS day,
                       COALESCE(SUM(total_tokens), 0)
                FROM token_usage
                WHERE timestamp >= ?
                GROUP BY day
                ORDER BY day
                """,
                (now - 30 * 24 * 60 * 60,),
            ).fetchall()
            daily = {day: int(total or 0) for day, total in daily_rows}
            today = datetime.now().date()
            start = today - timedelta(days=29)
            grid_start = start - timedelta(days=start.weekday())
            grid_end = today + timedelta(days=6 - today.weekday())
            days = [
                {
                    "date": (grid_start + timedelta(days=offset)).isoformat(),
                    "total": daily.get((grid_start + timedelta(days=offset)).isoformat(), 0),
                }
                for offset in range((grid_end - grid_start).days + 1)
            ]
        finally:
            db.close()
        result.update(
            {
                "available": True,
                "total": int(total or 0),
                "requests": int(requests or 0),
                "lastHour": int(last_hour or 0),
                "lastHourRequests": int(last_hour_requests or 0),
                "hourlyAvailable": True,
                "lastAt": datetime.fromtimestamp(last).strftime("%H:%M")
                if last
                else "—",
                "days": days,
            }
        )
    except (OSError, sqlite3.Error, TypeError, ValueError):
        pass
    print(json.dumps(result, ensure_ascii=False))


if __name__ == "__main__":
    main()
