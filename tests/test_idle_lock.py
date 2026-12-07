"""The idle lock locks once, and not at all while keep on is switched on."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


class IdleLockTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="hyprdots-test-")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        bin_dir = self.root / "bin"
        bin_dir.mkdir()
        self.log = self.root / "locked"
        (bin_dir / "hyprlock").write_text(f'#!/bin/sh\necho locked >> "{self.log}"\n')
        self.running = self.root / "running"
        (bin_dir / "pidof").write_text(f'#!/bin/sh\n[ -e "{self.running}" ]\n')
        for name in ("hyprlock", "pidof"):
            (bin_dir / name).chmod(0o755)
        self.env = {**os.environ, "PATH": f"{bin_dir}:/usr/bin:/bin", "XDG_RUNTIME_DIR": str(self.root)}

    def idle(self):
        subprocess.run([ROOT / "hypr/scripts/idle-lock.sh"], env=self.env, check=True)
        return self.log.read_text().count("locked") if self.log.exists() else 0

    def test_locks_when_idle(self):
        self.assertEqual(self.idle(), 1)

    def test_keep_on_stops_the_lock(self):
        (self.root / "hyprdots-keep-on").touch()
        self.assertEqual(self.idle(), 0)

    def test_does_not_lock_twice(self):
        self.running.touch()
        self.assertEqual(self.idle(), 0)


if __name__ == "__main__":
    unittest.main()
