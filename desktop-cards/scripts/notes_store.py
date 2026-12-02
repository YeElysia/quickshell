#!/usr/bin/env python3
import argparse
import json
from pathlib import Path

PATH = Path(__file__).with_name("notes.json")


def load():
    try:
        data = json.loads(PATH.read_text(encoding="utf-8"))
        return data if isinstance(data, list) else data.get("items", [])
    except (OSError, ValueError):
        return []


def save(items):
    PATH.write_text(json.dumps({"items": items}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


parser = argparse.ArgumentParser()
parser.add_argument("--read", action="store_true")
parser.add_argument("--add")
parser.add_argument("--toggle", type=int)
parser.add_argument("--set", nargs=2, metavar=("INDEX", "TEXT"))
parser.add_argument("--delete", type=int)
parser.add_argument("--clear-done", action="store_true")
args = parser.parse_args()
items = load()
if args.add is not None and args.add.strip():
    items.append({"text": args.add.strip(), "done": False})
    save(items)
elif args.toggle is not None and 0 <= args.toggle < len(items):
    items[args.toggle]["done"] = not bool(items[args.toggle].get("done"))
    save(items)
elif args.delete is not None and 0 <= args.delete < len(items):
    items.pop(args.delete)
    save(items)
elif args.clear_done:
    items = [item for item in items if not item.get("done")]
    save(items)
elif args.set is not None:
    index, text = int(args.set[0]), args.set[1].strip()
    if 0 <= index < len(items) and text:
        items[index]["text"] = text
        save(items)
print(json.dumps({"items": items}, ensure_ascii=False))
