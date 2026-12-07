#!/usr/bin/python3
"""Turns mullvad's status stream into waybar lines, and connects or disconnects with --toggle."""
import ctypes
import json
import shutil
import signal
import subprocess
import sys

SHIELD = "\U000F0483"
OPEN = "\U000F099E"


def line(status):
    state = status.get("state", "")
    location = (status.get("details") or {}).get("location") or {}
    if state == "connected":
        place = location.get("city") or location.get("country") or "on"
        return {"text": f"{SHIELD} {place.lower()}", "class": "connected",
                "tooltip": f"wired through {place}. click to disconnect, right click for the globe"}
    if state in ("connecting", "disconnecting"):
        return {"text": f"{SHIELD} …", "class": "connecting", "tooltip": state}
    return {"text": f"{OPEN} exposed", "class": "disconnected",
            "tooltip": "the vpn is off. click to connect, right click for the globe"}


def toggle():
    status = json.loads(subprocess.run(["mullvad", "status", "-j"], capture_output=True, text=True, check=True).stdout)
    command = "disconnect" if status.get("state") in ("connected", "connecting") else "connect"
    subprocess.run(["mullvad", command], check=True)


def die_with_parent():
    # waybar ends this script on a restart; without this the mullvad stream it reads would live on
    ctypes.CDLL(None, use_errno=True).prctl(1, signal.SIGTERM)


def follow():
    if not shutil.which("mullvad"):
        print(json.dumps({"text": ""}), flush=True)
        signal.pause()
    stream = subprocess.Popen(["mullvad", "status", "-j", "listen"], stdout=subprocess.PIPE, text=True,
                              preexec_fn=die_with_parent)
    for raw in stream.stdout:
        try:
            print(json.dumps(line(json.loads(raw)), ensure_ascii=False), flush=True)
        except json.JSONDecodeError:
            print(f"Could not read the mullvad status: {raw.strip()}", file=sys.stderr)
    sys.exit(stream.wait())


if __name__ == "__main__":
    toggle() if sys.argv[1:] == ["--toggle"] else follow()
