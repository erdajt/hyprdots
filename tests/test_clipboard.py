"""Run clipboard.sh with cliphist, wl-copy and hyprctl faked."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


class PasteTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="hyprdots-test-")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.log = self.root / "log"
        bin_dir = self.root / "bin"
        bin_dir.mkdir()
        fakes = {
            "cliphist": 'echo "cliphist $*" >> "$LOG"; echo "entry $2"',
            "wl-copy": 'echo "wl-copy $(cat)" >> "$LOG"',
            "hyprctl": 'if [ "$1" = activewindow ]; then printf "Window 1 -> x:\\n\\tclass: %s\\n" "$CLASS";'
                       ' else echo "hyprctl $*" >> "$LOG"; fi',
            "sleep": "true",
        }
        for name, body in fakes.items():
            (bin_dir / name).write_text(f"#!/bin/sh\n{body}\n")
            (bin_dir / name).chmod(0o755)
        self.env = {**os.environ, "PATH": f"{bin_dir}:/usr/bin:/bin", "LOG": str(self.log)}

    def paste(self, *args, window="firefox"):
        return subprocess.run([ROOT / "hypr/scripts/clipboard.sh", *args], env={**self.env, "CLASS": window},
                              capture_output=True, text=True)

    def test_paste_copies_the_entry_and_presses_ctrl_v(self):
        self.assertEqual(self.paste("paste", "12").returncode, 0)
        log = self.log.read_text().splitlines()
        self.assertEqual(log[:2], ["cliphist decode 12", "wl-copy entry 12"])
        self.assertIn('mods = "CTRL", key = "V"', log[2])

    def test_terminals_get_ctrl_shift_v(self):
        self.paste("paste", "3", window="com.mitchellh.ghostty")
        self.assertIn('mods = "CTRL SHIFT", key = "V"', self.log.read_text())

    def test_rejects_anything_but_an_id(self):
        for args in ((), ("paste",), ("paste", "1; reboot"), ("copy", "1")):
            with self.subTest(args=args):
                self.assertEqual(self.paste(*args).returncode, 2)
        self.assertFalse(self.log.exists())


if __name__ == "__main__":
    unittest.main()
