#!/usr/bin/env python3
"""Rich single-shot JSON metrics collector for QuickShell SysMon panel (btop-grade)."""

import glob
import json
import os
import pathlib
import shutil
import subprocess
import sys
import time

STATE_FILE = pathlib.Path("/tmp/yee-sysmon-prev.json")


def read_text(path: str, default: str = "") -> str:
    try:
        return pathlib.Path(path).read_text(encoding="utf-8").strip()
    except OSError:
        return default


def read_cpu_stats() -> tuple[tuple[int, int], list[tuple[int, int]]]:
    lines = read_text("/proc/stat").splitlines()
    total_pair = (0, 0)
    cores: list[tuple[int, int]] = []
    for line in lines:
        if not line.startswith("cpu"):
            break
        parts = line.split()
        nums = [int(x) for x in parts[1:]]
        idle = nums[3] + (nums[4] if len(nums) > 4 else 0)
        tot = sum(nums)
        if parts[0] == "cpu":
            total_pair = (idle, tot)
        else:
            cores.append((idle, tot))
    return total_pair, cores


def read_cpu_freq_ghz() -> float:
    freqs = []
    for p in glob.glob("/sys/devices/system/cpu/cpu[0-9]*/cpufreq/scaling_cur_freq"):
        v = read_text(p)
        if v.isdigit():
            freqs.append(int(v))
    if not freqs:
        return 0.0
    return round(max(freqs) / 1_000_000.0, 2)


def read_local_ip() -> str:
    try:
        res = subprocess.run(
            ["ip", "-4", "-o", "addr", "show", "scope", "global"],
            capture_output=True, text=True, timeout=1, check=False,
        )
        for ln in res.stdout.splitlines():
            ps = ln.split()
            if len(ps) >= 4 and not ps[1].startswith(("lo", "docker", "br-", "veth", "virbr", "Meta")):
                return ps[3].split("/")[0]
    except Exception:
        pass
    return ""


def read_disk_io() -> tuple[int, int]:
    """Total sectors read/written across nvme*n* whole disks."""
    r_sec, w_sec = 0, 0
    for line in read_text("/proc/diskstats").splitlines():
        cols = line.split()
        if len(cols) < 10:
            continue
        dev = cols[2]
        if dev.startswith("nvme") and "p" not in dev:
            r_sec += int(cols[5])
            w_sec += int(cols[9])
    return r_sec, w_sec


def load_prev() -> dict:
    try:
        return json.loads(STATE_FILE.read_text(encoding="utf-8"))
    except Exception:
        return {}


def save_prev(d: dict) -> None:
    try:
        STATE_FILE.write_text(json.dumps(d), encoding="utf-8")
    except OSError:
        pass


def read_mem() -> dict:
    info = {}
    for line in read_text("/proc/meminfo").splitlines():
        k, v = line.split(":", 1)
        info[k.strip()] = int(v.strip().split()[0])
    total = info.get("MemTotal", 1)
    avail = info.get("MemAvailable", 0)
    free = info.get("MemFree", 0)
    cached = info.get("Cached", 0) + info.get("Buffers", 0) + info.get("SReclaimable", 0)
    used = max(0, total - avail)
    swap_tot = info.get("SwapTotal", 0)
    swap_used = max(0, swap_tot - info.get("SwapFree", 0))
    return {
        "used_gb": round(used / 1048576, 1),
        "cached_gb": round(cached / 1048576, 1),
        "avail_gb": round(avail / 1048576, 1),
        "free_gb": round(free / 1048576, 1),
        "total_gb": round(total / 1048576, 1),
        "pct": round(used * 100 / total, 1),
        "cached_pct": round(min(cached, max(0, total - used)) * 100 / total, 1),
        "swap_used_gb": round(swap_used / 1048576, 1),
        "swap_total_gb": round(swap_tot / 1048576, 1),
        "swap_pct": round(swap_used * 100 / swap_tot, 1) if swap_tot else 0.0,
    }


def read_temps_and_fans() -> dict:
    cpu_temp = 0.0
    for z in sorted(glob.glob("/sys/class/thermal/thermal_zone*")):
        if read_text(f"{z}/type") in ("x86_pkg_temp", "TCPU"):
            try:
                cpu_temp = int(read_text(f"{z}/temp", "0")) / 1000.0
                break
            except ValueError:
                pass
    fans = []
    for hw in sorted(glob.glob("/sys/class/hwmon/hwmon*")):
        if read_text(f"{hw}/name") == "legion_hwmon":
            for idx in (1, 2):
                v = read_text(f"{hw}/fan{idx}_input")
                if v.isdigit():
                    fans.append(int(v))
            break
    nvmes = []
    for hw in sorted(glob.glob("/sys/class/hwmon/hwmon*")):
        if read_text(f"{hw}/name") == "nvme":
            v = read_text(f"{hw}/temp1_input")
            if v.isdigit():
                nvmes.append(round(int(v) / 1000.0, 1))
    return {"cpu_temp": round(cpu_temp, 1), "fans": fans, "nvmes": nvmes}


def read_gpu() -> dict:
    try:
        res = subprocess.run(
            [
                "nvidia-smi",
                "--query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total,power.draw,clocks.current.graphics",
                "--format=csv,noheader,nounits",
            ],
            capture_output=True, text=True, timeout=1.5, check=False,
        )
        if res.returncode == 0 and res.stdout.strip():
            parts = [x.strip() for x in res.stdout.strip().splitlines()[0].split(",")]
            return {
                "ok": True,
                "util": int(float(parts[0])),
                "temp": int(float(parts[1])),
                "mem_used_mb": int(float(parts[2])),
                "mem_total_mb": int(float(parts[3])),
                "power_w": round(float(parts[4]), 1) if parts[4] not in ("", "[N/A]") else 0.0,
                "clock_mhz": int(float(parts[5])) if len(parts) > 5 and parts[5] not in ("", "[N/A]") else 0,
            }
    except Exception:
        pass
    return {"ok": False, "util": 0, "temp": 0, "mem_used_mb": 0, "mem_total_mb": 0, "power_w": 0.0, "clock_mhz": 0}


def read_disks() -> list[dict]:
    out = []
    for label, mp in [("/", "/"), ("/data", "/data"), ("E盘", "/media/yee/E")]:
        if not os.path.ismount(mp) and mp != "/":
            continue
        try:
            u = shutil.disk_usage(mp)
            out.append(
                {
                    "label": label,
                    "used_gb": round(u.used / (1024**3), 1),
                    "total_gb": round(u.total / (1024**3), 1),
                    "free_gb": round(u.free / (1024**3), 1),
                    "pct": round(u.used * 100 / u.total, 1),
                }
            )
        except OSError:
            pass
    return out


def read_top_procs(sort_by: str = "cpu") -> list[dict]:
    sort_flag = "--sort=-pmem" if sort_by == "mem" else "--sort=-pcpu"
    try:
        res = subprocess.run(
            ["ps", "-eo", "pid,pcpu,pmem,rss,nlwp,comm", sort_flag, "--no-headers"],
            capture_output=True, text=True, timeout=1.5, check=False,
        )
        procs = []
        my_pid = os.getpid()
        for line in res.stdout.splitlines():
            parts = line.split(None, 5)
            if len(parts) < 6:
                continue
            pid_s, cpu_s, mem_s, rss_s, thr_s, comm = parts
            pid = int(pid_s)
            if pid == my_pid or comm in ("ps", "sysmon-data.py"):
                continue
            procs.append(
                {
                    "pid": pid,
                    "cpu": float(cpu_s),
                    "mem": float(mem_s),
                    "rss_mb": round(int(rss_s) / 1024.0, 0),
                    "threads": int(thr_s),
                    "name": comm,
                }
            )
            if len(procs) >= 8:
                break
        return procs
    except Exception:
        return []


def main() -> None:
    sort_by = sys.argv[1] if len(sys.argv) > 1 and sys.argv[1] in ("cpu", "mem") else "cpu"
    now = time.time()
    prev = load_prev()

    (idle, total), cores = read_cpu_stats()
    cpu_pct = 0.0
    if "cpu_total" in prev and total > prev["cpu_total"]:
        d_total = total - prev["cpu_total"]
        d_idle = idle - prev["cpu_idle"]
        cpu_pct = round(max(0.0, min(100.0, (d_total - d_idle) * 100.0 / d_total)), 1)

    core_pcts = []
    prev_cores = prev.get("cores", [])
    for i, (ci, ct) in enumerate(cores):
        if i < len(prev_cores) and ct > prev_cores[i][1]:
            dt_c = ct - prev_cores[i][1]
            di_c = ci - prev_cores[i][0]
            core_pcts.append(round(max(0.0, min(100.0, (dt_c - di_c) * 100.0 / dt_c)), 0))
        else:
            core_pcts.append(0.0)

    r_sec, w_sec = read_disk_io()
    disk_r_mbs, disk_w_mbs = 0.0, 0.0
    dt = now - prev.get("ts", 0)
    if 0.2 <= dt <= 10.0 and "r_sec" in prev:
        disk_r_mbs = round(max(0, r_sec - prev["r_sec"]) * 512.0 / 1048576.0 / dt, 1)
        disk_w_mbs = round(max(0, w_sec - prev["w_sec"]) * 512.0 / 1048576.0 / dt, 1)

    save_prev(
        {
            "ts": now,
            "cpu_idle": idle,
            "cpu_total": total,
            "cores": cores,
            "r_sec": r_sec,
            "w_sec": w_sec,
        }
    )

    up_secs = int(float(read_text("/proc/uptime", "0").split()[0]))
    loadavg = " ".join(read_text("/proc/loadavg", "0 0 0").split()[:3])
    profile = read_text("/sys/firmware/acpi/platform_profile", "balanced")
    ac = read_text("/sys/class/power_supply/ADP0/online", "1") == "1"
    bat = int(read_text("/sys/class/power_supply/BAT0/capacity", "0") or 0)
    tf = read_temps_and_fans()

    payload = {
        "host": read_text("/proc/sys/kernel/hostname", "linux"),
        "ip": read_local_ip(),
        "uptime_h": up_secs // 3600,
        "uptime_m": (up_secs % 3600) // 60,
        "load": loadavg,
        "profile": profile,
        "ac_online": ac,
        "battery_pct": bat,
        "cpu_pct": cpu_pct,
        "cpu_freq_ghz": read_cpu_freq_ghz(),
        "cpu_temp": tf["cpu_temp"],
        "cores": core_pcts,
        "fans": tf["fans"],
        "nvmes": tf["nvmes"],
        "gpu": read_gpu(),
        "mem": read_mem(),
        "disks": read_disks(),
        "disk_io": {"read_mbs": disk_r_mbs, "write_mbs": disk_w_mbs},
        "procs": read_top_procs(sort_by),
    }
    print(json.dumps(payload, ensure_ascii=False))


if __name__ == "__main__":
    main()
