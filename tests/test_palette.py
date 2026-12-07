"""Check the shared palette and the lock screen recoloring."""
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
THEMES = ("everforest", "tokyo-night", "tokyo-dracula", "dracula", "nord", "catppuccin-mocha", "rose-pine")
sys.path.insert(0, str(ROOT / "art"))
import console_art  # noqa: E402


class PaletteTests(unittest.TestCase):
    def setUp(self):
        self.data = json.loads((ROOT / "hypr/themes/palettes.json").read_text())

    def test_every_theme_has_sixteen_colors(self):
        self.assertEqual(set(self.data["themes"]), set(THEMES))
        self.assertEqual(len(self.data["roles"]), 16)
        for theme, colors in self.data["themes"].items():
            with self.subTest(theme=theme):
                self.assertEqual(len(colors), 16)
                self.assertTrue(all(re.fullmatch("[0-9a-f]{6}", color) for color in colors))

    def test_rose_pine_is_the_console_palette(self):
        self.assertEqual(next(iter(self.data["themes"])), "rose-pine")
        self.assertEqual(tuple(self.data["themes"]["rose-pine"]), console_art.PLAIN.palette)

    def test_lock_screen_follows_the_theme(self):
        with tempfile.TemporaryDirectory(prefix="hyprdots-test-") as temp:
            home = Path(temp)
            shutil.copytree(ROOT / "hypr", home / ".config/hypr")
            env = dict(os.environ, HOME=str(home))
            script = home / ".config/hypr/scripts/palette.py"
            for theme in THEMES:
                with self.subTest(theme=theme):
                    subprocess.run([sys.executable, script, theme], env=env, check=True)
                    config = (home / ".config/hypr/hyprlock/active.conf").read_text()
                    colors = self.data["themes"][theme]
                    self.assertIn(f"$base = {colors[0]}\n", config)
                    frames = re.search(r"^\$lain = ~/(.*)$", config, re.M)[1]
                    used = set(re.findall("#([0-9a-f]{6})", (home / frames).read_text()))
                    self.assertTrue(used <= set(colors), used - set(colors))
            failed = subprocess.run([sys.executable, script, "nope"], env=env, capture_output=True)
            self.assertNotEqual(failed.returncode, 0)


if __name__ == "__main__":
    unittest.main()
