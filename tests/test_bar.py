"""The bar key shows and hides waybar, and the state file says which so the shell can follow."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


class BarTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="hyprdots-test-")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        (self.root / ".config/hypr").mkdir(parents=True)
        bin_dir = self.root / "bin"
        bin_dir.mkdir()
        self.log = self.root / "log"
        for name in ("pkill", "setsid"):
            (bin_dir / name).write_text(f'#!/bin/sh\necho "{name} $*" >> "{self.log}"\n')
            (bin_dir / name).chmod(0o755)
        for tool in ("bash", "cat"):
            (bin_dir / tool).symlink_to(shutil.which(tool))
        self.env = {**os.environ, "HOME": str(self.root), "PATH": str(bin_dir)}

    def bar(self, *args):
        self.log.unlink(missing_ok=True)
        subprocess.run([ROOT / "hypr/scripts/bar.sh", *args], env=self.env, check=True)
        state = (self.root / ".config/hypr/.bar-state").read_text().strip()
        return state, "setsid -f waybar" in (self.log.read_text() if self.log.exists() else "")

    def test_starts_shown(self):
        self.assertEqual(self.bar(), ("on", True))

    def test_toggle_hides_and_shows(self):
        self.bar()
        self.assertEqual(self.bar("toggle"), ("off", False))
        self.assertEqual(self.bar("toggle"), ("on", True))

    def test_login_shows_it_again(self):
        self.bar("toggle")
        self.assertEqual(self.bar("start"), ("on", True))

    def test_rejects_unknown_commands(self):
        result = subprocess.run([ROOT / "hypr/scripts/bar.sh", "polybar"], env=self.env, capture_output=True)
        self.assertEqual(result.returncode, 2)


if __name__ == "__main__":
    unittest.main()
