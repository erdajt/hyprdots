"""The waybar switches show and flip the same focus and keep on state as the dashboard, and the vpn module reads mullvad."""
import importlib.util
import json
import os
import signal
import time
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "hypr/scripts/waybar-status.sh"
spec = importlib.util.spec_from_file_location("waybar_vpn", ROOT / "hypr/scripts/waybar-vpn.py")
waybar_vpn = importlib.util.module_from_spec(spec)
spec.loader.exec_module(waybar_vpn)


class SwitchTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="hyprdots-test-")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        bin_dir = self.root / "bin"
        bin_dir.mkdir()
        self.paused = self.root / "paused"
        self.log = self.root / "log"
        (bin_dir / "dunstctl").write_text(f'''#!/bin/sh
echo "$*" >> "{self.log}"
case "$1" in
    is-paused) [ -e "{self.paused}" ] && echo true || echo false ;;
    set-paused) [ "$2" = true ] && touch "{self.paused}" || rm -f "{self.paused}" ;;
esac
''')
        (bin_dir / "pkill").write_text("#!/bin/sh\n")
        for name in ("dunstctl", "pkill"):
            (bin_dir / name).chmod(0o755)
        self.env = {**os.environ, "PATH": f"{bin_dir}:/usr/bin:/bin", "XDG_RUNTIME_DIR": str(self.root)}

    def run_script(self, command):
        result = subprocess.run([SCRIPT, command], env=self.env, capture_output=True, text=True, check=True)
        return json.loads(result.stdout)["class"] if result.stdout else None

    def test_focus_flips(self):
        self.assertEqual(self.run_script("focus"), "off")
        self.run_script("toggle-focus")
        self.assertEqual(self.run_script("focus"), "on")

    def test_ending_focus_clears_what_waited(self):
        self.paused.touch()
        self.run_script("toggle-focus")
        self.assertEqual(self.run_script("focus"), "off")
        self.assertIn("close-all", self.log.read_text())

    def test_keep_on_flips_the_flag_the_idle_lock_reads(self):
        self.assertEqual(self.run_script("keep-on"), "off")
        self.run_script("toggle-keep-on")
        self.assertTrue((self.root / "hyprdots-keep-on").exists())
        self.assertEqual(self.run_script("keep-on"), "on")

    def test_rejects_unknown_commands(self):
        result = subprocess.run([SCRIPT, "nope"], env=self.env, capture_output=True)
        self.assertEqual(result.returncode, 2)


class VpnTests(unittest.TestCase):
    def test_connected_shows_the_city(self):
        line = waybar_vpn.line({"state": "connected", "details": {"location": {"city": "Tokyo", "country": "Japan"}}})
        self.assertEqual(line["class"], "connected")
        self.assertTrue(line["text"].endswith("tokyo"))

    def test_disconnected_is_exposed(self):
        self.assertEqual(waybar_vpn.line({"state": "disconnected"})["class"], "disconnected")

    def test_connecting(self):
        self.assertEqual(waybar_vpn.line({"state": "connecting", "details": None})["class"], "connecting")


class StreamTests(unittest.TestCase):
    def test_mullvad_stream_ends_with_the_script(self):
        with tempfile.TemporaryDirectory(prefix="hyprdots-test-") as temp:
            root = Path(temp)
            pid_file = root / "pid"
            (root / "mullvad").write_text(f'#!/bin/sh\necho $$ > "{pid_file}"\necho \'{{"state":"disconnected"}}\'\nexec sleep 60\n')
            (root / "mullvad").chmod(0o755)
            env = {**os.environ, "PATH": f"{root}:/usr/bin:/bin"}
            script = subprocess.Popen([ROOT / "hypr/scripts/waybar-vpn.py"], env=env, stdout=subprocess.PIPE, text=True)
            self.assertIn("exposed", script.stdout.readline())
            stream = int(pid_file.read_text())
            script.send_signal(signal.SIGTERM)
            script.wait()
            for _ in range(50):
                if not Path(f"/proc/{stream}").exists():
                    break
                time.sleep(0.05)
            self.assertFalse(Path(f"/proc/{stream}").exists())


if __name__ == "__main__":
    unittest.main()
