#!/usr/bin/env python3
"""Grouped btop-style system telemetry, open browser websites, and app usage snapshot."""
import glob
import json
import os
import re
import shutil
import subprocess
import sys


def read_file(path):
    try:
        with open(path, "r", encoding="utf-8", errors="ignore") as f:
            return f.read().strip()
    except Exception:
        return ""


def get_gpu_info():
    if shutil.which("nvidia-smi"):
        try:
            out = subprocess.check_output(
                [
                    "nvidia-smi",
                    "--query-gpu=name,utilization.gpu,memory.used,memory.total,temperature.gpu",
                    "--format=csv,noheader,nounits",
                ],
                text=True,
                timeout=1.5,
            ).strip()
            if out:
                parts = [p.strip() for p in out.splitlines()[0].split(",")]
                if len(parts) >= 5:
                    return {
                        "available": True,
                        "name": parts[0],
                        "util": int(float(parts[1] or 0)),
                        "vramUsedMb": int(float(parts[2] or 0)),
                        "vramTotalMb": int(float(parts[3] or 0)),
                        "temp": int(float(parts[4] or 0)),
                    }
        except Exception:
            pass

    for card in sorted(glob.glob("/sys/class/drm/card[0-9]/device")):
        busy = read_file(os.path.join(card, "gpu_busy_percent"))
        if busy != "":
            vram_used = read_file(os.path.join(card, "mem_info_vram_used"))
            vram_total = read_file(os.path.join(card, "mem_info_vram_total"))
            temp_val = 0
            for hw in glob.glob(os.path.join(card, "hwmon/hwmon*/temp1_input")):
                t = read_file(hw)
                if t.isdigit():
                    temp_val = int(int(t) / 1000)
                    break
            return {
                "available": True,
                "name": "GPU",
                "util": int(float(busy)),
                "vramUsedMb": int(int(vram_used) / (1024 * 1024)) if vram_used.isdigit() else 0,
                "vramTotalMb": int(int(vram_total) / (1024 * 1024)) if vram_total.isdigit() else 0,
                "temp": temp_val,
            }

    return {"available": False, "name": "Integrated", "util": 0, "vramUsedMb": 0, "vramTotalMb": 0, "temp": 0}


def get_mem_info():
    info = {}
    for line in read_file("/proc/meminfo").splitlines():
        parts = line.split(":")
        if len(parts) == 2:
            k = parts[0].strip()
            v = parts[1].strip().split()[0]
            if v.isdigit():
                info[k] = int(v)
    total_kb = info.get("MemTotal", 0)
    avail_kb = info.get("MemAvailable", info.get("MemFree", 0))
    used_kb = max(0, total_kb - avail_kb)
    swap_total_kb = info.get("SwapTotal", 0)
    swap_free_kb = info.get("SwapFree", 0)
    swap_used_kb = max(0, swap_total_kb - swap_free_kb)
    return {
        "usedGb": round(used_kb / (1024 * 1024), 2),
        "totalGb": round(total_kb / (1024 * 1024), 2),
        "percent": round((used_kb / total_kb) * 100) if total_kb > 0 else 0,
        "swapUsedGb": round(swap_used_kb / (1024 * 1024), 2),
        "swapTotalGb": round(swap_total_kb / (1024 * 1024), 2),
        "swapPercent": round((swap_used_kb / swap_total_kb) * 100) if swap_total_kb > 0 else 0,
    }


def get_disks():
    disks = []
    seen_devs = set()
    try:
        out = subprocess.check_output(
            ["df", "-B1", "-x", "tmpfs", "-x", "devtmpfs", "-x", "squashfs", "-x", "overlay"],
            text=True,
            timeout=1.5,
        )
        for line in out.splitlines()[1:]:
            parts = line.split()
            if len(parts) < 6:
                continue
            dev, total_b, used_b, _avail, pct_str, mount = parts[0], parts[1], parts[2], parts[3], parts[4], parts[5]
            if not dev.startswith("/dev/") or dev in seen_devs:
                continue
            if mount.startswith("/nix/store") or mount.startswith("/boot"):
                continue
            seen_devs.add(dev)
            total_gb = round(int(total_b) / (1024 ** 3), 1)
            used_gb = round(int(used_b) / (1024 ** 3), 1)
            pct = int(pct_str.rstrip("%")) if pct_str.rstrip("%").isdigit() else 0
            disks.append({"mount": mount, "dev": os.path.basename(dev), "usedGb": used_gb, "totalGb": total_gb, "percent": pct})
    except Exception:
        pass
    return disks[:4]


def get_open_websites():
    websites = []
    seen = set()
    try:
        out = subprocess.check_output(["hyprctl", "clients", "-j"], text=True, timeout=1.5)
        clients = json.loads(out)
        for c in clients:
            cls = (c.get("class") or c.get("initialClass") or "").lower()
            title = (c.get("title") or "").strip()
            if not title:
                continue
            if "brave" in cls:
                clean = re.sub(r"\s*[-–—]\s*Brave(\s+Origin)?\s*$", "", title, flags=re.IGNORECASE).strip()
                if clean and clean not in seen:
                    seen.add(clean)
                    websites.append({"browser": "Brave", "title": clean})
    except Exception:
        pass
    return websites


def normalize_pkg(comm):
    low = comm.lower().strip()
    if low in ("brave", "brave-origin", "chrome_crashpad_handler", "chrome_crashpad") or low.startswith("brave"):
        return ("brave-browser", "Brave")
    if low.startswith("zen"):
        return ("zen", "Zen Browser")
    if low.startswith("firefox"):
        return ("firefox", "Firefox")
    if low.startswith("python"):
        return ("python", "Python")
    if low.startswith("antigravity"):
        return ("antigravity", "Antigravity")
    if low.startswith("quickshell"):
        return ("quickshell", "Quickshell")
    if low in ("kitty", "kitten"):
        return ("kitty", "Kitty")
    if low in ("hyprland", "xdg-desktop-portal-hyprland", "hyprpolkitagent"):
        return ("hyprland", "Hyprland")
    clean = comm.lstrip(".")
    return (low, clean[:1].upper() + clean[1:] if clean else comm)


def get_grouped_packages(sort_by="cpu"):
    groups = {}
    try:
        out = subprocess.check_output(
            ["ps", "-eo", "pid=,comm=,%cpu=,%mem=,rss="],
            text=True,
            timeout=1.5,
        )
        for line in out.splitlines():
            parts = line.split()
            if len(parts) < 5:
                continue
            pid = int(parts[0])
            rss_kb = int(parts[-1])
            mem_pct = float(parts[-2])
            cpu_pct = float(parts[-3])
            comm = " ".join(parts[1:-3])
            if comm == "ps":
                continue
            key, label = normalize_pkg(comm)
            if key not in groups:
                groups[key] = {
                    "key": key,
                    "name": label,
                    "appId": key,
                    "pid": pid,
                    "count": 0,
                    "cpu": 0.0,
                    "memPct": 0.0,
                    "memMb": 0.0,
                    "maxRss": -1,
                }
            g = groups[key]
            g["count"] += 1
            g["cpu"] += cpu_pct
            g["memPct"] += mem_pct
            g["memMb"] += rss_kb / 1024.0
            if rss_kb > g["maxRss"]:
                g["maxRss"] = rss_kb
                g["pid"] = pid
    except Exception:
        pass

    items = []
    for g in groups.values():
        if g["cpu"] < 0.1 and g["memMb"] < 15.0:
            continue
        items.append({
            "pid": g["pid"],
            "appId": g["appId"],
            "name": g["name"],
            "count": g["count"],
            "cpu": round(g["cpu"], 1),
            "memPct": round(g["memPct"], 1),
            "memMb": round(g["memMb"], 1),
        })

    if sort_by == "mem":
        items.sort(key=lambda x: x["memMb"], reverse=True)
    else:
        items.sort(key=lambda x: x["cpu"], reverse=True)
    return items[:25]


def main():
    sort_by = sys.argv[1] if len(sys.argv) > 1 else "cpu"
    data = {
        "gpu": get_gpu_info(),
        "mem": get_mem_info(),
        "disks": get_disks(),
        "websites": get_open_websites(),
        "processes": get_grouped_packages(sort_by),
    }
    print(json.dumps(data))


if __name__ == "__main__":
    main()
