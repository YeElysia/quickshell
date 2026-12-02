#!/usr/bin/env python3
"""Small, dependency-free data source for the Quickshell desktop cards."""

import json
import os
import glob
import subprocess
import time

# 网速需要和上一次采样做差，脚本每次都是新进程，所以把上次的计数存在这里
NET_STATE = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "desktop-cards-net.json")


def read_cpu_sample():
    with open("/proc/stat", encoding="ascii") as stat:
        fields = [int(value) for value in stat.readline().split()[1:]]
    idle = fields[3] + (fields[4] if len(fields) > 4 else 0)
    return sum(fields), idle


def cpu_usage():
    before_total, before_idle = read_cpu_sample()
    time.sleep(0.12)
    after_total, after_idle = read_cpu_sample()
    total_delta = after_total - before_total
    if total_delta <= 0:
        return 0
    return round(100 * (1 - (after_idle - before_idle) / total_delta), 1)


def memory_usage():
    values = {}
    with open("/proc/meminfo", encoding="ascii") as meminfo:
        for line in meminfo:
            key, value = line.split(":", 1)
            if key in ("MemTotal", "MemAvailable"):
                values[key] = int(value.split()[0])
    total = values.get("MemTotal", 0)
    available = values.get("MemAvailable", 0)
    return round(100 * (total - available) / total, 1) if total else 0


def battery_level():
    for path in glob.glob("/sys/class/power_supply/*"):
        try:
            with open(os.path.join(path, "type"), encoding="ascii") as battery_type:
                if battery_type.read().strip() != "Battery":
                    continue
            with open(os.path.join(path, "capacity"), encoding="ascii") as capacity:
                return int(capacity.read().strip())
        except (OSError, ValueError):
            continue
    return None


def default_interface():
    # 只统计默认路由的网卡；Clash TUN 等虚拟网卡会把同一份流量再算一遍
    try:
        with open("/proc/net/route", encoding="ascii") as route:
            next(route)
            for line in route:
                fields = line.split()
                if len(fields) > 2 and fields[1] == "00000000":
                    return fields[0]
    except (OSError, StopIteration):
        pass
    return None


def network_speed():
    iface = default_interface()
    if not iface:
        return None
    try:
        with open("/proc/net/dev", encoding="ascii") as dev:
            for line in dev:
                name, _, data = line.partition(":")
                if name.strip() == iface:
                    fields = data.split()
                    rx, tx = int(fields[0]), int(fields[8])
                    break
            else:
                return None
    except (OSError, ValueError, IndexError):
        return None
    now = time.time()
    previous = None
    try:
        with open(NET_STATE, encoding="utf-8") as state:
            previous = json.load(state)
    except (OSError, ValueError):
        pass
    try:
        with open(NET_STATE, "w", encoding="utf-8") as state:
            json.dump({"iface": iface, "rx": rx, "tx": tx, "time": now}, state)
    except OSError:
        pass
    if not previous or previous.get("iface") != iface:
        return {"iface": iface, "down": 0, "up": 0}
    elapsed = now - previous.get("time", now)
    if elapsed <= 0:
        return {"iface": iface, "down": 0, "up": 0}
    return {
        "iface": iface,
        "down": max(0, (rx - previous.get("rx", rx)) / elapsed),
        "up": max(0, (tx - previous.get("tx", tx)) / elapsed),
    }


def gpu_status():
    try:
        result = subprocess.run(
            ["nvidia-smi", "--query-gpu=utilization.gpu,temperature.gpu", "--format=csv,noheader,nounits"],
            check=False,
            capture_output=True,
            text=True,
            timeout=2,
        )
        if result.returncode == 0:
            usage, temp = [value.strip() for value in result.stdout.splitlines()[0].split(",")]
            return {"usage": float(usage), "temp": float(temp)}
    except (OSError, subprocess.TimeoutExpired, ValueError, IndexError):
        pass
    return None


def disk_free(path="/"):
    try:
        stat = os.statvfs(path)
        return {"free": stat.f_bavail * stat.f_frsize, "total": stat.f_blocks * stat.f_frsize}
    except OSError:
        return None


def main():
    print(json.dumps({
        "cpu": cpu_usage(),
        "memory": memory_usage(),
        "battery": battery_level(),
        "net": network_speed(),
        "gpu": gpu_status(),
        "disk": disk_free(),
    }))


if __name__ == "__main__":
    main()
