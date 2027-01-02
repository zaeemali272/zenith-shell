#!/usr/bin/env python3
"""Fallback BlueZ status probe for BluetoothService."""
import json
import re
import subprocess
import sys


def run_cmd(cmd: list[str]) -> str:
    try:
        return subprocess.check_output(cmd, text=True, timeout=2).strip()
    except Exception:
        return ""


def main() -> None:
    do_full = "--full" in sys.argv[1:]
    result = None

    try:
        raw = subprocess.check_output(
            [
                "busctl",
                "--system",
                "call",
                "org.bluez",
                "/",
                "org.freedesktop.DBus.ObjectManager",
                "GetManagedObjects",
                "--json=short",
            ],
            text=True,
            timeout=1.2,
        )
        obj_data = json.loads(raw)["data"][0]

        is_powered = False
        is_scanning = False
        devices = []
        connected_addrs = set()
        conn_name = ""
        conn_addr = ""
        conn_battery = -1
        conn_icon = "bluetooth"

        for _path, ifaces in obj_data.items():
            if "org.bluez.Adapter1" in ifaces:
                ad = ifaces["org.bluez.Adapter1"]
                if ad.get("Powered", {}).get("data"):
                    is_powered = True
                if ad.get("Discovering", {}).get("data"):
                    is_scanning = True

        for _path, ifaces in obj_data.items():
            if "org.bluez.Device1" in ifaces:
                dev = ifaces["org.bluez.Device1"]
                addr = dev.get("Address", {}).get("data", "")
                name = dev.get("Alias", {}).get("data") or dev.get("Name", {}).get("data", "") or addr
                paired = bool(dev.get("Paired", {}).get("data", False))
                trusted = bool(dev.get("Trusted", {}).get("data", False))
                connected = bool(dev.get("Connected", {}).get("data", False))
                icon = dev.get("Icon", {}).get("data", "bluetooth")
                batt = ifaces.get("org.bluez.Battery1", {}).get("Percentage", {}).get("data", -1)
                is_addr_fmt = bool(re.match(r"^[0-9A-Fa-f]{2}([:-][0-9A-Fa-f]{2}){5}$", name))
                has_real_name = bool(name and not is_addr_fmt)

                if connected:
                    connected_addrs.add(addr)
                    if not conn_addr:
                        conn_addr = addr
                        conn_name = name
                        conn_battery = batt
                        conn_icon = icon

                if do_full or connected:
                    devices.append({
                        "address": addr,
                        "name": name,
                        "hasName": has_real_name,
                        "paired": paired,
                        "trusted": trusted,
                        "isKnown": paired or trusted,
                        "connected": connected,
                        "icon": icon,
                        "battery": batt,
                    })

        result = {
            "powered": is_powered,
            "scanning": is_scanning,
            "connected": len(connected_addrs) > 0,
            "connectedName": conn_name,
            "connectedAddress": conn_addr,
            "connectedBattery": conn_battery,
            "connectedIcon": conn_icon,
            "serviceActive": True,
            "isServiceEnabled": True,
            "devices": devices if do_full else None,
        }
    except Exception:
        pass

    if result is None:
        show = run_cmd(["bluetoothctl", "show"])
        is_powered = "Powered: yes" in show
        is_scanning = "Discovering: yes" in show
        all_devs_raw = run_cmd(["bluetoothctl", "devices"]) if do_full else ""
        paired_devs_raw = (run_cmd(["bluetoothctl", "devices", "Paired"]) or run_cmd(["bluetoothctl", "paired-devices"])) if do_full else ""
        trusted_devs_raw = run_cmd(["bluetoothctl", "devices", "Trusted"]) if do_full else ""
        connected_devs_raw = run_cmd(["bluetoothctl", "devices", "Connected"])

        parse_addrs = lambda raw: {l.split()[1] for l in raw.splitlines() if len(l.split()) >= 2 and l.startswith("Device ")}
        paired_addrs = parse_addrs(paired_devs_raw) if do_full else set()
        trusted_addrs = parse_addrs(trusted_devs_raw) if do_full else set()
        connected_addrs = parse_addrs(connected_devs_raw)

        devices = []
        if do_full:
            seen = set()
            for line in all_devs_raw.splitlines() + paired_devs_raw.splitlines() + trusted_devs_raw.splitlines() + connected_devs_raw.splitlines():
                p = line.split()
                if len(p) >= 2 and p[0] == "Device":
                    addr = p[1]
                    if addr in seen:
                        continue
                    seen.add(addr)
                    raw_name = " ".join(p[2:]) if len(p) > 2 else addr
                    is_addr_fmt = bool(re.match(r"^[0-9A-Fa-f]{2}([:-][0-9A-Fa-f]{2}){5}$", raw_name))
                    has_real_name = len(p) > 2 and not is_addr_fmt
                    is_p = addr in paired_addrs
                    is_t = addr in trusted_addrs
                    is_c = addr in connected_addrs
                    devices.append({
                        "address": addr,
                        "name": raw_name,
                        "hasName": has_real_name,
                        "paired": is_p,
                        "trusted": is_t,
                        "isKnown": is_p or is_t,
                        "connected": is_c,
                        "icon": "bluetooth",
                        "battery": -1,
                    })

        conn_addr = next(iter(connected_addrs), "")
        service_active = run_cmd(["systemctl", "is-active", "bluetooth.service"]) == "active"
        is_enabled = run_cmd(["systemctl", "is-enabled", "bluetooth.service"]) == "enabled" if do_full else True

        result = {
            "powered": is_powered,
            "scanning": is_scanning,
            "connected": len(connected_addrs) > 0,
            "connectedName": "",
            "connectedAddress": conn_addr,
            "connectedBattery": -1,
            "connectedIcon": "bluetooth",
            "serviceActive": service_active,
            "isServiceEnabled": is_enabled,
            "devices": devices if do_full else None,
        }

    print(json.dumps(result))


if __name__ == "__main__":
    main()
