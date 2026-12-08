"""Exercise terminal selection without touching the running desktop."""
import importlib.util
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
THEMES = ("everforest", "tokyo-night", "tokyo-dracula", "dracula", "nord", "catppuccin-mocha", "rose-pine")


class TerminalTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="hyprdots-test-")
        self.addCleanup(self.temp.cleanup)
        self.home = Path(self.temp.name) / "home with spaces"
        self.config = self.home / ".config"
        for directory in ("hypr", "ghostty", "alacritty", "waybar", "dunst"):
            shutil.copytree(ROOT / directory, self.config / directory)
        self.bin = self.home / "bin"
        self.bin.mkdir()
        self.log = self.home / "commands.jsonl"
        self.env = dict(os.environ, HOME=str(self.home), XDG_CONFIG_HOME=str(self.config),
                        PATH=f"{self.bin}:/usr/bin:/bin", TEST_LOG=str(self.log))
        for key in ("TERMINAL", "TERMINAL_CONFIG", "TERMINAL_THEMES", "TERMINAL_ACTIVE"):
            self.env.pop(key, None)
        fake = '''#!/usr/bin/python3
import json, os, sys
from pathlib import Path
name = Path(sys.argv[0]).name
with open(os.environ["TEST_LOG"], "a") as stream:
    stream.write(json.dumps([name, *sys.argv[1:]]) + "\\n")
sys.exit(1 if name == "pgrep" else 0)
'''
        for name in ("ghostty", "alacritty", "hyprctl", "pkill", "pgrep", "dunst", "notify-send", "python3"):
            path = self.bin / name
            path.write_text(fake)
            path.chmod(0o755)

    def select(self, terminal, custom=False):
        contents = f"TERMINAL={terminal}\n"
        extension = "conf" if terminal == "ghostty" else "toml"
        if custom:
            directory = self.home / "custom terminal"
            shutil.copytree(self.config / terminal, directory, dirs_exist_ok=True)
            config = directory / ("config.ghostty" if terminal == "ghostty" else "alacritty.toml")
            # Explicitly exercise both user overrides.
            contents += f'TERMINAL_CONFIG="{config}"\nTERMINAL_THEMES="{directory}/themes"\n'
        else:
            directory = self.config / terminal
        (self.config / "hypr/terminal.conf").write_text(contents)
        return directory, extension

    def run_script(self, name, *args, check=True):
        return subprocess.run(["bash", str(self.config / "hypr/scripts" / name), *args],
                              env=self.env, text=True, capture_output=True, check=check)

    def test_all_themes_for_both_terminals_and_custom_paths(self):
        for terminal in ("ghostty", "alacritty"):
            for custom in (False, True):
                directory, extension = self.select(terminal, custom)
                other = "alacritty" if terminal == "ghostty" else "ghostty"
                other_extension = "toml" if other == "alacritty" else "conf"
                other_active = self.config / other / "themes" / f"active.{other_extension}"
                unchanged = other_active.read_bytes()
                for theme in THEMES:
                    with self.subTest(terminal=terminal, custom=custom, theme=theme):
                        self.run_script("theme-toggle.sh", "--theme", theme, "--no-menu")
                        self.assertEqual((directory / "themes" / f"active.{extension}").read_bytes(),
                                         (directory / "themes" / f"{theme}.{extension}").read_bytes())
                        self.assertEqual(other_active.read_bytes(), unchanged)
                        self.assertEqual((self.config / "hypr/.theme-state").read_text().strip(), theme)
                        hypr_theme = "tokyo-night" if theme == "tokyo-dracula" else theme
                        self.assertEqual((self.config / "hypr/themes/active.lua").read_bytes(),
                                         (self.config / "hypr/themes" / f"{hypr_theme}.lua").read_bytes())

    def test_launch_uses_selected_terminal_custom_config_and_current_theme(self):
        for terminal in ("ghostty", "alacritty"):
            directory, extension = self.select(terminal, custom=True)
            (self.config / "hypr/.theme-state").write_text("nord\n")
            self.run_script("terminal.sh")
            calls = [json.loads(line) for line in self.log.read_text().splitlines()]
            expected = (["ghostty", "--gtk-single-instance=true", "--config-default-files=false", f"--config-file={directory}/config.ghostty"]
                        if terminal == "ghostty"
                        else ["alacritty", "--config-file", f"{directory}/alacritty.toml"])
            self.assertIn(expected, calls)
            self.assertEqual((directory / "themes" / f"active.{extension}").read_bytes(),
                             (directory / "themes" / f"nord.{extension}").read_bytes())

    def test_launch_reloads_nothing_when_the_theme_is_already_active(self):
        directory, _ = self.select("ghostty")
        (self.config / "hypr/.theme-state").write_text("nord\n")
        self.run_script("terminal.sh")
        self.log.write_text("")
        self.run_script("terminal.sh")
        calls = [json.loads(line) for line in self.log.read_text().splitlines()]
        self.assertEqual([call[0] for call in calls], ["ghostty"])
        (self.config / "hypr/.theme-state").write_text("dracula\n")
        self.run_script("terminal.sh")
        self.assertEqual((directory / "themes/active.conf").read_bytes(), (directory / "themes/dracula.conf").read_bytes())

    def test_invalid_selection_does_not_modify_active_theme(self):
        self.select("ghostty")
        active = self.config / "ghostty/themes/active.conf"
        before = active.read_bytes()
        result = self.run_script("theme-toggle.sh", "--theme", "not-a-theme", check=False)
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(active.read_bytes(), before)
        self.select("invalid-terminal")
        self.assertNotEqual(self.run_script("terminal.sh", check=False).returncode, 0)

    def test_opacity_custom_config(self):
        spec = importlib.util.spec_from_file_location("manage", ROOT / "ghostty/manage.py")
        manage = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(manage)
        target = self.home / "custom config.ghostty"
        target.write_text("font-size = 24\nbackground-opacity = 0.90\n")
        with patch.object(manage, "reload_ghostty"):
            manage.adjust_opacity("-", False, target)
        self.assertEqual(target.read_text(), "font-size = 24\nbackground-opacity = 0.85\n")
        alacritty = self.home / "custom alacritty.toml"
        alacritty.write_text("[window]\nopacity = 0.90\n")
        # Use the real interpreter for the opacity script, with the temporary config.
        env = dict(self.env, PATH="/usr/bin:/bin", TERMINAL_CONFIG=str(alacritty))
        subprocess.run(["bash", str(ROOT / "alacritty/opacity.sh"), "-"], env=env, check=True)
        self.assertIn("opacity = 0.85", alacritty.read_text())

    def test_opacity_shortcut_passes_selected_config(self):
        for terminal in ("ghostty", "alacritty"):
            directory, _ = self.select(terminal, custom=True)
            self.run_script("terminal.sh", "opacity", "-")
            calls = [json.loads(line) for line in self.log.read_text().splitlines()]
            flag = "--config" if terminal == "ghostty" else "--alacritty-config"
            filename = "config.ghostty" if terminal == "ghostty" else "alacritty.toml"
            self.assertIn(["python3", str(self.config / "ghostty/manage.py"), "opacity",
                           "--focused", flag, str(directory / filename), "-"], calls)


if __name__ == "__main__":
    unittest.main()
