#!/usr/bin/env python3
"""Google Translate backend for QuickShell Raycast-style Translate panel."""

import json
import re
import sys
import urllib.parse
import urllib.request

UA = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/130.0.0.0 Safari/537.36"

LANG_NAMES = {
    "auto": "自动检测",
    "zh-CN": "简体中文",
    "zh-TW": "繁體中文",
    "en": "English",
    "ja": "日本語",
    "ko": "한국어",
    "fr": "Français",
    "de": "Deutsch",
}


def has_cjk(text: str) -> bool:
    return bool(re.search(r"[\u4e00-\u9fff]", text))


def fetch_google_single(text: str, sl: str, tl: str) -> dict | None:
    params = urllib.parse.urlencode(
        [
            ("client", "dict-chrome-ex"),
            ("sl", sl),
            ("tl", tl),
            ("dt", "t"),
            ("dt", "bd"),
            ("dt", "rm"),
            ("q", text),
        ]
    )
    url = f"https://translate.google.com/translate_a/single?{params}"
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=6) as resp:
        data = json.loads(resp.read().decode("utf-8", errors="replace"))

    translated_parts = []
    phonetic = ""
    if isinstance(data, list) and data and isinstance(data[0], list):
        for seg in data[0]:
            if isinstance(seg, list):
                if seg[0]:
                    translated_parts.append(str(seg[0]))
                if len(seg) >= 4 and seg[2] and not seg[0]:
                    phonetic = str(seg[2])
                elif len(seg) >= 4 and seg[3] and not seg[0]:
                    phonetic = str(seg[3])

    detected = str(data[2]) if isinstance(data, list) and len(data) > 2 and data[2] else sl
    dict_entries = []
    if isinstance(data, list) and len(data) > 1 and isinstance(data[1], list):
        for grp in data[1]:
            if isinstance(grp, list) and len(grp) >= 2:
                pos = str(grp[0])
                terms = [str(t) for t in (grp[1] or [])[:6]]
                if terms:
                    dict_entries.append({"pos": pos, "terms": "、".join(terms)})

    return {
        "ok": True,
        "engine": "Google",
        "detected": detected,
        "detected_label": LANG_NAMES.get(detected, detected),
        "target": tl,
        "target_label": LANG_NAMES.get(tl, tl),
        "translation": "".join(translated_parts).strip(),
        "phonetic": phonetic,
        "dict": dict_entries,
    }


def fetch_google_clients5(text: str, sl: str, tl: str) -> dict | None:
    params = urllib.parse.urlencode(
        {"client": "dict-chrome-ex", "sl": sl, "tl": tl, "q": text}
    )
    url = f"https://clients5.google.com/translate_a/t?{params}"
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=6) as resp:
        data = json.loads(resp.read().decode("utf-8", errors="replace"))
    if isinstance(data, list) and data:
        first = data[0]
        if isinstance(first, list):
            tr = str(first[0])
            det = str(first[1]) if len(first) > 1 else sl
        else:
            tr = str(first)
            det = sl
        return {
            "ok": True,
            "engine": "Google",
            "detected": det,
            "detected_label": LANG_NAMES.get(det, det),
            "target": tl,
            "target_label": LANG_NAMES.get(tl, tl),
            "translation": tr.strip(),
            "phonetic": "",
            "dict": [],
        }
    return None


def main() -> None:
    sl = sys.argv[1] if len(sys.argv) > 1 else "auto"
    tl = sys.argv[2] if len(sys.argv) > 2 else "smart"
    text = sys.stdin.read().strip() if len(sys.argv) <= 3 else sys.argv[3].strip()

    if not text:
        print(json.dumps({"ok": True, "translation": "", "detected_label": "", "target_label": "", "phonetic": "", "dict": []}))
        return

    if tl == "smart":
        tl = "en" if has_cjk(text) else "zh-CN"

    last_err = ""
    for fn in (fetch_google_single, fetch_google_clients5):
        try:
            res = fn(text, sl, tl)
            if res and res.get("translation"):
                print(json.dumps(res, ensure_ascii=False))
                return
        except Exception as exc:  # noqa: BLE001
            last_err = str(exc)

    print(json.dumps({"ok": False, "error": last_err or "翻译请求失败", "translation": ""}, ensure_ascii=False))


if __name__ == "__main__":
    main()
