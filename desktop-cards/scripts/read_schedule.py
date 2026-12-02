#!/usr/bin/env python3
"""Read the editable weekly timetable without letting malformed entries break QML."""
import json
from pathlib import Path

path = Path(__file__).resolve().parents[1] / "schedule.json"
try:
    source = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(source, dict):
        raise ValueError("schedule.json must contain an object")
    courses = source.get("courses", [])
    if not isinstance(courses, list):
        raise ValueError("courses must be a list")
    clean = []
    for course in courses:
        if not isinstance(course, dict):
            continue
        day = course.get("day")
        start = course.get("start")
        end = course.get("end")
        if not all(type(value) is int for value in (day, start, end)):
            continue
        if not (1 <= day <= 7 and 1 <= start <= end <= 11):
            continue
        clean.append({
            "day": day,
            "start": start,
            "end": end,
            "time": str(course.get("time", "")),
            "name": str(course.get("name", "")),
            "location": str(course.get("location", "")),
        })
    clean.sort(key=lambda course: (course["day"], course["start"]))
    print(json.dumps({
        "term": str(source.get("term", "课程表")),
        "winterWeek1Monday": str(source.get("winterWeek1Monday", "")),
        "courses": clean,
    }, ensure_ascii=False))
except (OSError, ValueError) as error:
    print(json.dumps({"term": "课程表", "courses": [], "error": str(error)}, ensure_ascii=False))
