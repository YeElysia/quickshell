#!/usr/bin/env python3
import json
import urllib.request
import urllib.error

USERNAME = "yeelysia"


def get_json(url):
    request = urllib.request.Request(url, headers={"User-Agent": "yee-desktop-cards"})
    with urllib.request.urlopen(request, timeout=6) as response:
        return json.load(response)


try:
    profile = get_json(f"https://api.github.com/users/{USERNAME}")
    repos = get_json(f"https://api.github.com/users/{USERNAME}/repos?per_page=100&sort=updated")
    print(json.dumps({
        "available": True,
        "login": profile.get("login", USERNAME),
        "name": profile.get("name") or USERNAME,
        "publicRepos": profile.get("public_repos", 0),
        "followers": profile.get("followers", 0),
        "following": profile.get("following", 0),
        "stars": sum(int(repo.get("stargazers_count", 0) or 0) for repo in repos),
    }, ensure_ascii=False))
except (OSError, ValueError, urllib.error.URLError):
    print(json.dumps({"available": False, "login": USERNAME}, ensure_ascii=False))
