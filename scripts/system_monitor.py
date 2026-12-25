#!/usr/bin/env python3
"""Dynamic btop-style system telemetry, hardware/OS details, open browser websites, and grouped packages."""
import glob
import json
import os
import platform
import re
import shutil
import socket
import subprocess
import sys


def read_file(path):
    try:
        with open(path, "r", encoding="utf-8", errors="ignore") as f:
            return f.read().strip()
    except Exception:
        return ""


def get_system_info():
    # OS pretty name from /etc/os-release
    os_name = platform.system()
    for line in read_file("/etc/os-release").splitlines():
        if line.startswith("PRETTY_NAME="):
            os_name = line.split("=", 1)[1].strip().strip('"').strip("'")
            break

    # Hardware vendor & product model from DMI
    vendor = read_file("/sys/devices/virtual/dmi/id/sys_vendor")
    product = read_file("/sys/devices/virtual/dmi/id/product_name")
    ignore_vals = {"to be filled by o.e.m.", "default string", "system product name", "system manufacturer", "not specified", "none", ""}
    parts = []
    if vendor.lower() not in ignore_vals:
        parts.append(vendor)
    if product.lower() not in ignore_vals and product.lower() != vendor.lower():
        parts.append(product)
    device_model = " ".join(parts) if parts else "Linux Workstation"

    # CPU model & threads
    cpu_model = ""
    threads = os.cpu_count() or 1
    for line in read_file("/proc/cpuinfo").splitlines():
        if line.startswith("model name") or line.startswith("Model"):
            cpu_model = line.split(":", 1)[1].strip()
            break
    cpu_model = re.sub(r"\s+", " ", cpu_model)

    # Uptime
    uptime_sec = 0
    up_raw = read_file("/proc/uptime").split()
    if up_raw:
        try:
            uptime_sec = int(float(up_raw[0]))
        except Exception:
            pass
    h, m = uptime_sec // 3600, (uptime_sec % 3600) // 60
    uptime_str = f"{h}h {m}m" if h > 0 else f"{m}m"

    # Desktop / Compositor
    desktop = os.environ.get("XDG_CURRENT_DESKTOP") or os.environ.get("DESKTOP_SESSION") or "Wayland"
    session_type = os.environ.get("XDG_SESSION_TYPE") or ("Wayland" if os.environ.get("WAYLAND_DISPLAY") else "X11")

    # Battery (if present)
    battery = None
    for bat_dir in sorted(glob.glob("/sys/class/power_supply/BAT*")):
        cap = read_file(os.path.join(bat_dir, "capacity"))
        status = read_file(os.path.join(bat_dir, "status"))
        if cap.isdigit():
            p_now = read_file(os.path.join(bat_dir, "power_now"))
            c_now = read_file(os.path.join(bat_dir, "current_now"))
            v_now = read_file(os.path.join(bat_dir, "voltage_now"))
            watts = 0.0
            if p_now.isdigit():
                watts = round(int(p_now) / 1e6, 1)
            elif c_now.isdigit() and v_now.isdigit():
                watts = round((int(c_now) * int(v_now)) / 1e12, 1)
            e_full = read_file(os.path.join(bat_dir, "energy_full")) or read_file(os.path.join(bat_dir, "charge_full"))
            e_design = read_file(os.path.join(bat_dir, "energy_full_design")) or read_file(os.path.join(bat_dir, "charge_full_design"))
            health_pct = 0
            if e_full.isdigit() and e_design.isdigit() and int(e_design) > 0:
                health_pct = min(100, round((int(e_full) / int(e_design)) * 100))
            battery = {
                "percent": int(cap),
                "status": status or "Unknown",
                "watts": watts,
                "health": health_pct,
            }
            break

    return {
        "user": os.environ.get("USER") or "user",
        "hostname": socket.gethostname() or "localhost",
        "os": os_name,
        "kernel": platform.release(),
        "arch": platform.machine(),
        "device": device_model,
        "cpuModel": cpu_model,
        "threads": threads,
        "desktop": f"{desktop} ({session_type.capitalize()})",
        "uptime": uptime_str,
        "battery": battery,
    }


def _detect_gpu_name():
    if shutil.which("lspci"):
        try:
            out = subprocess.check_output(["lspci"], text=True, timeout=1.5)
            for line in out.splitlines():
                if any(k in line for k in ("VGA compatible controller", "3D controller", "Display controller")):
                    name = line.split(":", 2)[-1].strip()
                    name = re.sub(r"\s*\(rev [^)]+\)\s*$", "", name)
                    if len(name) > 42:
                        name = name[:40] + "…"
                    return name
        except Exception:
            pass
    return "GPU"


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

    gpu_label = _detect_gpu_name()
    for card in sorted(glob.glob("/sys/class/drm/card*/device")):
        if "-" in os.path.basename(os.path.dirname(card)):
            continue
        busy = read_file(os.path.join(card, "gpu_busy_percent"))
        if busy != "":
            vram_used = read_file(os.path.join(card, "mem_info_vram_used"))
            vram_total = read_file(os.path.join(card, "mem_info_vram_total"))
            vram_u_mb = int(int(vram_used) / (1024 * 1024)) if vram_used.isdigit() else 0
            vram_t_mb = int(int(vram_total) / (1024 * 1024)) if vram_total.isdigit() else 0
            vram_pct = round((vram_u_mb / vram_t_mb) * 100) if vram_t_mb > 0 else 0
            temp_val = 0
            for hw in glob.glob(os.path.join(card, "hwmon/hwmon*/temp1_input")):
                t = read_file(hw)
                if t.isdigit():
                    temp_val = int(int(t) / 1000)
                    break
            gpu_freq = ""
            for line in read_file(os.path.join(card, "pp_dpm_sclk")).splitlines():
                if "*" in line:
                    m = re.search(r"(\d+\s*M[Hh]z)", line)
                    if m:
                        gpu_freq = m.group(1)
                    break
            return {
                "available": True,
                "name": gpu_label,
                "util": int(float(busy)),
                "vramUsedMb": vram_u_mb,
                "vramTotalMb": vram_t_mb,
                "vramPercent": vram_pct,
                "freq": gpu_freq,
                "temp": temp_val,
            }

    return {"available": False, "name": gpu_label, "util": 0, "vramUsedMb": 0, "vramTotalMb": 0, "vramPercent": 0, "freq": "", "temp": 0}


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
    if not shutil.which("hyprctl"):
        return websites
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
                    websites.append({
                        "browser": "Brave",
                        "title": clean,
                        "address": c.get("address", ""),
                    })
    except Exception:
        pass
    return websites


def normalize_pkg(comm):
    clean = comm.lstrip(".").strip()
    low = re.sub(r"-wrapp(ed)?$|-wra$", "", clean.lower()).strip()

    if low.startswith(("kworker", "ksoftirqd", "kswapd", "rcu", "migration", "watchdog", "irq/")):
        return ("linux-kernel", "Linux Kernel", "system-run")
    if low in ("brave", "brave-origin", "chrome_crashpad_handler", "chrome_crashpad") or low.startswith("brave"):
        return ("brave-browser", "Brave", "brave-browser")
    if low.startswith("zen"):
        return ("zen", "Zen Browser", "zen")
    if low.startswith("firefox"):
        return ("firefox", "Firefox", "firefox")
    if low.startswith("python"):
        return ("python", "Python", "python")
    if low in ("agy", "antigravity") or low.startswith("antigravity"):
        return ("antigravity", "Antigravity", "antigravity")
    if low.startswith("quickshell") or low == "qs":
        return ("quickshell", "Quickshell", "utilities-terminal")
    if low in ("kitty", "kitten"):
        return ("kitty", "Kitty", "kitty")
    if low in ("hyprland", "xdg-desktop-portal-hyprland", "hyprpolkitagent", "hyprsunset", "awww-daemon"):
        return ("hyprland", "Hyprland", "preferences-desktop-display")
    if low in ("pipewire", "wireplumber", "pipewire-pulse"):
        return ("pipewire", "PipeWire Audio", "audio-card")
    if low.startswith("systemd") or low in ("dbus-daemon", "dbus-broker"):
        return ("systemd", "Systemd", "preferences-system")
    return (low, clean[:1].upper() + clean[1:] if clean else comm, low)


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
            key, label, icon_name = normalize_pkg(comm)
            if key not in groups:
                groups[key] = {
                    "key": key,
                    "name": label,
                    "appId": key,
                    "iconName": icon_name,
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
            "iconName": g["iconName"],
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
        "system": get_system_info(),
        "gpu": get_gpu_info(),
        "mem": get_mem_info(),
        "disks": get_disks(),
        "websites": get_open_websites(),
        "processes": get_grouped_packages(sort_by),
    }
    print(json.dumps(data))


if __name__ == "__main__":
    main()
