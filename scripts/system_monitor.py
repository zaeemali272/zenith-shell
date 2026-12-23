#!/usr/bin/env python3
"""Lightweight btop-style system & process telemetry snapshot for Zenith SystemMonitorWindow."""
import glob
import json
import os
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
    # 1. Try NVIDIA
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

    # 2. Try AMD / sysfs drm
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

    return {"available": False, "name": "Integrated / Idle", "util": 0, "vramUsedMb": 0, "vramTotalMb": 0, "temp": 0}


def get_mem_info():
    info = {}
    for line in read_file("/proc/meminfo").splitlines():
        parts = line.split(":")
        if len(parts) == 2:
            k = parts[0].strip()
            v = parts[1].strip().split()[0]
            if v.isdigit():
                info[k] = int(v)  # kB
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
        out = subprocess.check_output(["df", "-B1", "-x", "tmpfs", "-x", "devtmpfs", "-x", "squashfs", "-x", "overlay"], text=True, timeout=1.5)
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


def get_processes(sort_by="cpu"):
    sort_flag = "-%mem" if sort_by == "mem" else "-%cpu"
    procs = []
    try:
        out = subprocess.check_output(
            ["ps", "-eo", "pid=,comm=,%cpu=,%mem=,rss=", f"--sort={sort_flag}"],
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
            name = " ".join(parts[1:-3])
            if name == "ps":
                continue
            procs.append({
                "pid": pid,
                "name": name,
                "cpu": round(cpu_pct, 1),
                "memPct": round(mem_pct, 1),
                "memMb": round(rss_kb / 1024, 1),
            })
            if len(procs) >= 30:
                break
    except Exception:
        pass
    return procs


def main():
    sort_by = sys.argv[1] if len(sys.argv) > 1 else "cpu"
    data = {
        "gpu": get_gpu_info(),
        "mem": get_mem_info(),
        "disks": get_disks(),
        "processes": get_processes(sort_by),
    }
    print(json.dumps(data))


if __name__ == "__main__":
    main()
