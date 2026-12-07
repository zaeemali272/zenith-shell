#!/usr/bin/env python3
"""Scan and watch XDG .desktop application entries for real-time launcher updates."""

import configparser
import ctypes
import json
import os
import select
import signal
import struct
import sys
import time


def app_dirs():
    home = os.path.expanduser("~")
    user = os.environ.get("USER") or os.path.basename(home)
    xdg_home = os.environ.get("XDG_DATA_HOME", os.path.join(home, ".local", "share"))
    xdg_dirs = os.environ.get(
        "XDG_DATA_DIRS",
        "/usr/local/share:/usr/share",
    ).split(":")

    candidates = [
        os.path.join(xdg_home, "applications"),
        os.path.join(home, ".local", "share", "flatpak", "exports", "share", "applications"),
        "/var/lib/flatpak/exports/share/applications",
        os.path.join(home, ".nix-profile", "share", "applications"),
        f"/etc/profiles/per-user/{user}/share/applications",
        "/run/current-system/sw/share/applications",
    ]
    for d in xdg_dirs:
        if d:
            candidates.append(os.path.join(d, "applications"))

    seen = set()
    ordered = []
    for d in candidates:
        norm = os.path.abspath(d)
        if norm not in seen:
            seen.add(norm)
            ordered.append(norm)
    return ordered


def scan_entries():
    entries = {}
    for base_dir in app_dirs():
        if not os.path.isdir(base_dir):
            continue
        for root, _, files in os.walk(base_dir, followlinks=True):
            for fname in files:
                if not fname.endswith(".desktop"):
                    continue
                full_path = os.path.join(root, fname)
                rel = os.path.relpath(full_path, base_dir)
                desktop_id = rel.replace(os.sep, "-")
                app_id = desktop_id[:-8] if desktop_id.endswith(".desktop") else desktop_id
                if desktop_id in entries:
                    continue

                cp = configparser.RawConfigParser(interpolation=None)
                try:
                    cp.read(full_path, encoding="utf-8")
                except Exception:
                    continue

                if not cp.has_section("Desktop Entry"):
                    continue
                sec = cp["Desktop Entry"]
                if sec.get("Type", "").strip() != "Application":
                    continue

                hidden = sec.get("Hidden", "false").strip().lower() == "true"
                no_display = sec.get("NoDisplay", "false").strip().lower() == "true"
                entries[desktop_id] = None if (hidden or no_display) else {
                    "id": app_id,
                    "desktopId": desktop_id,
                    "name": sec.get("Name", "").strip(),
                    "icon": sec.get("Icon", "").strip(),
                    "genericName": sec.get("GenericName", "").strip(),
                    "comment": sec.get("Comment", "").strip(),
                    "categories": sec.get("Categories", "").strip(),
                    "exec": sec.get("Exec", "").strip(),
                }

    out = [v for v in entries.values() if v and v.get("name")]
    out.sort(key=lambda item: item["name"].lower())
    return out


def watch_loop():
    IN_MODIFY = 0x00000002
    IN_MOVED_FROM = 0x00000040
    IN_MOVED_TO = 0x00000080
    IN_CREATE = 0x00000100
    IN_DELETE = 0x00000200
    IN_DELETE_SELF = 0x00000400
    IN_MOVE_SELF = 0x00000800
    MASK = IN_MODIFY | IN_MOVED_FROM | IN_MOVED_TO | IN_CREATE | IN_DELETE | IN_DELETE_SELF | IN_MOVE_SELF

    libc = ctypes.CDLL("libc.so.6", use_errno=True)
    # Die automatically if parent Quickshell process exits
    try:
        libc.prctl(1, signal.SIGTERM)
    except Exception:
        pass
    start_ppid = os.getppid()
    if start_ppid == 1:
        return
    fd = libc.inotify_init1(0o2000000)  # IN_NONBLOCK | IN_CLOEXEC
    if fd < 0:
        fd = libc.inotify_init()
    if fd < 0:
        # Fallback mtime poll if inotify unavailable
        last_sig = None
        while True:
            sig = tuple((d, os.path.getmtime(d)) for d in app_dirs() if os.path.exists(d))
            if last_sig is not None and sig != last_sig:
                print("changed", flush=True)
            last_sig = sig
            time.sleep(5)

    def add_watches():
        wds = []
        watch_targets = set()
        for d in app_dirs():
            if os.path.isdir(d):
                watch_targets.add(os.path.realpath(d))
                watch_targets.add(d)
            parent = os.path.dirname(d)
            if os.path.isdir(parent):
                watch_targets.add(parent)
        for target in watch_targets:
            wd = libc.inotify_add_watch(fd, target.encode("utf-8"), MASK)
            if wd >= 0:
                wds.append(wd)
        return wds

    add_watches()
    header_size = struct.calcsize("iIII")
    pending_since = None

    while True:
        if os.getppid() != start_ppid:
            return
        timeout = 0.25 if pending_since is not None else 5.0
        r, _, _ = select.select([fd], [], [], timeout)
        if r:
            try:
                data = os.read(fd, 65536)
            except BlockingIOError:
                data = b""
            idx = 0
            saw_relevant = False
            while idx + header_size <= len(data):
                _, mask, _, name_len = struct.unpack_from("iIII", data, idx)
                idx += header_size
                raw_name = data[idx:idx + name_len].split(b"\x00", 1)[0].decode("utf-8", errors="ignore")
                idx += name_len
                if raw_name == "" or raw_name.endswith(".desktop") or raw_name == "applications" or (mask & (IN_DELETE_SELF | IN_MOVE_SELF)):
                    saw_relevant = True
            if saw_relevant and pending_since is None:
                pending_since = time.monotonic()

        if pending_since is not None and (time.monotonic() - pending_since >= 0.25):
            pending_since = None
            add_watches()
            print("changed", flush=True)


def main():
    if "--watch" in sys.argv:
        watch_loop()
    else:
        print(json.dumps(scan_entries(), ensure_ascii=False))


if __name__ == "__main__":
    main()
