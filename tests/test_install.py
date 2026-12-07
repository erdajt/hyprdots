"""Run install.sh against a throwaway home with sudo, pacman and friends faked."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
FAKES = ("sudo", "pacman", "systemctl", "chsh", "git")


class InstallTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="hyprdots-test-")
        self.addCleanup(self.temp.cleanup)
        self.home = Path(self.temp.name)
        bin_dir = self.home / "bin"
        bin_dir.mkdir()
        self.log = self.home / "commands.log"
        for name in FAKES:
            (bin_dir / name).write_text(f'#!/bin/sh\necho "{name} $*" >> "{self.log}"\n')
            (bin_dir / name).chmod(0o755)
        self.env = {**os.environ, "HOME": str(self.home), "PATH": f"{bin_dir}:/usr/bin:/bin"}
        for name in ("XDG_CONFIG_HOME", "XDG_STATE_HOME"):
            self.env.pop(name, None)

    def install(self, *args, check=True):
        return subprocess.run([ROOT / "install.sh", *args], env=self.env, check=check, capture_output=True, text=True)

    def test_defaults_leave_out_hardware_specific_steps_and_dry_run_changes_nothing(self):
        output = self.install("--dry-run").stdout
        chosen = output.splitlines()[0].split()[1:]
        self.assertNotIn("luks", chosen)
        self.assertNotIn("dual-boot", chosen)
        self.assertNotIn("network", chosen)
        self.assertIn("vpn", chosen)
        self.assertIn("+ sudo pacman -Syu --needed", output)
        for package in ("mullvad-vpn", "hyprland", "ttf-cascadia-code-nerd", "quickshell"):
            self.assertIn(f" {package}", output)
        self.assertEqual(sorted(path.name for path in self.home.iterdir() if path != self.log), ["bin"])
        calls = self.log.read_text().splitlines() if self.log.exists() else []
        self.assertTrue(all(call.startswith("systemctl is-enabled") for call in calls), calls)

    def test_widgets_left_out_are_not_installed_and_state_and_first_backup_are_kept(self):
        hypr = self.home / ".config/hypr"
        hypr.mkdir(parents=True)
        (hypr / ".theme-state").write_text("nord\n")
        (hypr / "monitors.lua").write_text("-- mine\n")
        options = ("--without", "packages,grub,ly,nvim,zsh,vpn,github,switches")
        self.install(*options)
        self.install(*options)
        widgets = sorted(path.name for path in (self.home / ".config/quickshell/widgets").iterdir())
        self.assertEqual(widgets, ["main-1-clock.qml", "main-3-notifications.qml", "side-2-apps.qml"])
        self.assertEqual((hypr / ".theme-state").read_text(), "nord\n")
        backup = self.home / ".local/state/hyprdots/backup/.config/hypr/monitors.lua"
        self.assertEqual(backup.read_text(), "-- mine\n")
        self.assertTrue((self.home / ".cache/hyprdots/lock.pango").exists())
        self.assertFalse((self.home / ".config/quickshell.new").exists())

    def test_unknown_component_fails(self):
        failed = self.install("--only", "hypr,emacs", "--dry-run", check=False)
        self.assertNotEqual(failed.returncode, 0)
        self.assertIn("Unknown component: emacs", failed.stderr)


if __name__ == "__main__":
    unittest.main()
