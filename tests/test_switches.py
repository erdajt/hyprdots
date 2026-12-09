"""The switches show and set focus, keep on and game for waybar and the dashboard and tell both, and the vpn module reads mullvad."""
import importlib.util
import json
import os
import time
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "hypr/scripts/switches.sh"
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
        self.signals = self.root / "signals"
        (bin_dir / "pkill").write_text(f'#!/bin/sh\necho "$*" >> "{self.signals}"\n')
        self.reloads = self.root / "reloads"
        (bin_dir / "hyprctl").write_text(f'#!/bin/sh\necho "$*" >> "{self.reloads}"\n')
        for name in ("dunstctl", "pkill", "hyprctl"):
            (bin_dir / name).chmod(0o755)
        self.env = {**os.environ, "PATH": f"{bin_dir}:/usr/bin:/bin", "XDG_RUNTIME_DIR": str(self.root), "HOME": str(self.root)}

    def run_script(self, *command):
        result = subprocess.run([SCRIPT, *command], env=self.env, capture_output=True, text=True, check=True)
        return json.loads(result.stdout)["class"] if result.stdout else None

    def test_focus_flips(self):
        self.assertEqual(self.run_script("focus"), "off")
        self.run_script("focus", "toggle")
        self.assertEqual(self.run_script("focus"), "on")

    def test_ending_focus_clears_what_waited(self):
        self.paused.touch()
        self.run_script("focus", "toggle")
        self.assertEqual(self.run_script("focus"), "off")
        self.assertIn("close-all", self.log.read_text())

    def test_keep_on_flips_the_flag_the_idle_lock_reads(self):
        self.assertEqual(self.run_script("keep-on"), "off")
        self.run_script("keep-on", "toggle")
        self.assertTrue((self.root / "hyprdots-keep-on").exists())
        self.assertEqual(self.run_script("keep-on"), "on")

    def test_game_flips_the_flag_hyprland_reads_and_reloads_it(self):
        self.assertEqual(self.run_script("game"), "off")
        self.run_script("game", "toggle")
        self.assertTrue((self.root / "hyprdots-game").exists())
        self.assertEqual(self.run_script("game"), "on")
        self.run_script("game", "off")
        self.assertFalse((self.root / "hyprdots-game").exists())
        self.assertEqual(self.reloads.read_text().splitlines(), ["reload", "reload"])

    def test_setting_is_idempotent(self):
        self.run_script("focus", "on")
        self.run_script("focus", "on")
        self.assertEqual(self.run_script("focus"), "on")
        self.run_script("keep-on", "off")
        self.assertEqual(self.run_script("keep-on"), "off")

    def test_setting_tells_waybar_and_the_dashboard(self):
        self.run_script("keep-on", "on")
        self.assertIn("-RTMIN+8 -x waybar", self.signals.read_text())
        self.assertEqual((self.root / "hyprdots-switches").read_text(), "off on off\n")
        self.run_script("focus", "on")
        self.run_script("keep-on", "off")
        self.assertEqual((self.root / "hyprdots-switches").read_text(), "on off off\n")

    def test_sync_writes_the_state_without_a_signal(self):
        (self.root / "hyprdots-game").touch()
        self.run_script("sync")
        self.assertEqual((self.root / "hyprdots-switches").read_text(), "off off on\n")
        self.assertFalse(self.signals.exists())

    def test_showing_changes_nothing(self):
        self.run_script("focus")
        self.assertFalse(self.signals.exists())
        self.assertFalse((self.root / "hyprdots-switches").exists())

    def test_rejects_unknown_commands(self):
        for command in (["nope"], ["focus", "maybe"], ["focus", "on", "now"], ["game", "maybe"], ["sync", "on"]):
            result = subprocess.run([SCRIPT, *command], env=self.env, capture_output=True)
            self.assertEqual(result.returncode, 2, command)


class VpnTests(unittest.TestCase):
    def test_connected_shows_the_city(self):
        line = waybar_vpn.line({"state": "connected", "details": {"location": {"city": "Tokyo", "country": "Japan"}}})
        self.assertEqual(line["class"], "connected")
        self.assertTrue(line["text"].endswith("tokyo"))

    def test_disconnected_is_exposed(self):
        self.assertEqual(waybar_vpn.line({"state": "disconnected"})["class"], "disconnected")

    def test_connecting(self):
        self.assertEqual(waybar_vpn.line({"state": "connecting", "details": None})["class"], "connecting")

    def test_disconnecting_carries_a_word_for_details(self):
        self.assertEqual(waybar_vpn.line({"state": "disconnecting", "details": "nothing"})["class"], "connecting")


class StreamTests(unittest.TestCase):
    def test_other_news_on_the_stream_is_not_a_status(self):
        with tempfile.TemporaryDirectory(prefix="hyprdots-test-") as temp, \
                patch.object(waybar_vpn, "STATE", Path(temp) / "vpn"), patch.object(waybar_vpn.signal, "pidfd_send_signal") as told:
            waybar_vpn.publish(b'{"state":"connected","details":{"location":{"city":"Oslo"}}}', 0)
            for news in (b'{"countries":[],"wireguard":{}}', b'{"countries":[' + b'{},' * 40000 + b'{}]}', b'["a list"]', b'7'):
                waybar_vpn.publish(news, 0)
            self.assertIn("oslo", (Path(temp) / "vpn").read_text())
            self.assertEqual(told.call_count, 1)

    def test_two_modules_share_one_listener_that_ends_with_the_bar(self):
        with tempfile.TemporaryDirectory(prefix="hyprdots-test-") as temp:
            root = Path(temp)
            pids = root / "pids"
            # the first two lines are ones the listener cannot read; it has to get past them
            (root / "mullvad").write_text(f'#!/bin/sh\necho $$ >> "{pids}"\necho nonsense\necho \'["a list"]\'\n'
                                          'echo \'{"state":"disconnected"}\'\nexec sleep 60\n')
            # stands in for waybar: runs the module for two screens, and again when the listener signals
            (root / "bar").write_text(f"""#!/bin/bash
trap 'told=1' RTMIN+9
"{ROOT}/hypr/scripts/waybar-vpn.py"
"{ROOT}/hypr/scripts/waybar-vpn.py"
until [[ -n "$told" ]]; do sleep 0.05; done
"{ROOT}/hypr/scripts/waybar-vpn.py"
read
""")
            for name in ("mullvad", "bar"):
                (root / name).chmod(0o755)
            env = {**os.environ, "PATH": f"{root}:/usr/bin:/bin", "XDG_RUNTIME_DIR": str(root)}
            bar = subprocess.Popen([root / "bar"], env=env, stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
            self.addCleanup(bar.stdout.close)
            self.addCleanup(bar.kill)
            self.assertEqual(json.loads(bar.stdout.readline())["text"], "")
            # the second screen's module shows nothing or the state, depending on how fast the listener was
            bar.stdout.readline()
            self.assertIn("exposed", bar.stdout.readline())
            streams = pids.read_text().split()
            self.assertEqual(len(streams), 1)
            bar.stdin.close()
            bar.wait()
            for _ in range(50):
                if not Path(f"/proc/{streams[0]}").exists():
                    break
                time.sleep(0.05)
            self.assertFalse(Path(f"/proc/{streams[0]}").exists())


if __name__ == "__main__":
    unittest.main()
