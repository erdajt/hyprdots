#!/usr/bin/python3
"""Shows mullvad's state in waybar, and connects or disconnects with --toggle.

Waybar runs a module once per screen. So each one only prints a file, and a single listener follows mullvad,
keeps the file current and signals waybar to print it again."""
import ctypes
import errno
import json
import os
import select
import shutil
import signal
import socket
import subprocess
import sys
from pathlib import Path

SHIELD = "\U000F0483"
OPEN = "\U000F099E"
STATE = Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp")) / "hyprdots-vpn"
REFRESH = signal.SIGRTMIN + 9
RETRY_SECONDS = 10
LARGEST_STATUS = 65536


def line(status):
    state = status.get("state", "")
    details = status.get("details")
    # while disconnecting the details are a word, what mullvad does next, not an object
    location = (details.get("location") if isinstance(details, dict) else None) or {}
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


def show():
    try:
        print(STATE.read_text(), end="")
    except FileNotFoundError:
        print(json.dumps({"text": ""}))
    if not shutil.which("mullvad"):
        return
    waybar = os.getppid()
    # an abstract socket is the lock: the one listener of this waybar holds it, and it is gone the moment that ends
    lock = socket.socket(socket.AF_UNIX)
    try:
        lock.bind(f"\0hyprdots-vpn-{waybar}")
    except OSError as error:
        if error.errno != errno.EADDRINUSE:
            raise
        return
    # waybar waits for this module's output to close, so the listener must not hold it
    subprocess.Popen([os.path.abspath(__file__), "--follow", str(waybar)], pass_fds=[lock.fileno()],
                     start_new_session=True, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL)


def die_with_parent():
    # the listener ends with waybar; without this the mullvad stream it reads would live on
    ctypes.CDLL(None, use_errno=True).prctl(1, signal.SIGTERM)


def publish(raw, waybar):
    # the stream also carries mullvad's other news. its relay list is most of a megabyte: parsing it grows the listener for good
    if len(raw) > LARGEST_STATUS:
        return
    # nothing restarts the listener, so a status it cannot read must not end it
    try:
        status = json.loads(raw)
        if "state" not in status:
            return
        text = json.dumps(line(status), ensure_ascii=False)
    except (ValueError, AttributeError, TypeError) as error:
        print(f"Could not read the mullvad status {raw.decode(errors='replace').strip()}: {error}", file=sys.stderr)
        return
    scratch = STATE.with_name(STATE.name + ".new")
    scratch.write_text(text + "\n")
    scratch.replace(STATE)
    try:
        signal.pidfd_send_signal(waybar, REFRESH)
    except ProcessLookupError:
        pass


def follow(pid):
    waybar = os.pidfd_open(pid)
    while True:
        stream = subprocess.Popen(["mullvad", "status", "-j", "listen"], stdout=subprocess.PIPE, bufsize=0,
                                  preexec_fn=die_with_parent)
        rest = b""
        while True:
            ready, _, _ = select.select([stream.stdout, waybar], [], [])
            if waybar in ready:
                return
            chunk = stream.stdout.read(65536)
            if not chunk:
                break
            *lines, rest = (rest + chunk).split(b"\n")
            for raw in lines:
                publish(raw, waybar)
        print(f"mullvad stopped reporting (exit {stream.wait()}), asking again in {RETRY_SECONDS} seconds", file=sys.stderr)
        if select.select([waybar], [], [], RETRY_SECONDS)[0]:
            return


if __name__ == "__main__":
    if sys.argv[1:] == ["--toggle"]:
        toggle()
    elif sys.argv[1:2] == ["--follow"]:
        follow(int(sys.argv[2]))
    else:
        show()
