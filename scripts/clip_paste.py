#!/usr/bin/env python3
"""Fallback Wayland clipboard reader for DropzoneShelfWindow."""
import os
import subprocess
import sys
import time


def main() -> None:
    img_dir = sys.argv[1] if len(sys.argv) > 1 else ""
    types = subprocess.run(
        ["wl-paste", "--list-types"], capture_output=True, text=True
    ).stdout.splitlines()
    if "text/uri-list" in types:
        out = subprocess.run(
            ["wl-paste", "--type", "text/uri-list"], capture_output=True, text=True
        ).stdout
        for line in out.splitlines():
            line = line.strip()
            if line and not line.startswith("#"):
                print("URI:" + line)
    elif "image/png" in types and img_dir:
        os.makedirs(img_dir, exist_ok=True)
        path = os.path.join(img_dir, f"clip_{int(time.time() * 1000)}.png")
        data = subprocess.run(
            ["wl-paste", "--type", "image/png"], capture_output=True
        ).stdout
        if data:
            with open(path, "wb") as f:
                f.write(data)
            print("URI:file://" + path)
    else:
        txt = subprocess.run(
            ["wl-paste", "--no-newline"], capture_output=True, text=True
        ).stdout
        if txt.strip():
            print("TXT:" + txt)


if __name__ == "__main__":
    main()
