"""Exercise wallpaper state and dynamic wallpapers without touching the running desktop."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import time
import unittest

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]


class WallpaperTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="hyprdots-test-")
        self.addCleanup(self.temp.cleanup)
        self.home = Path(self.temp.name)
        self.hypr = self.home / ".config/hypr"
        shutil.copytree(ROOT / "hypr", self.hypr)
        shutil.copytree(ROOT / "Wallpapers/dynamic", self.home / "Wallpapers/dynamic")
        (self.hypr / ".wallpaper-state").unlink(missing_ok=True)
        bin_dir = self.home / "bin"
        bin_dir.mkdir()
        self.log = self.home / "commands.jsonl"
        for name in ("swaybg", "killall"):
            (bin_dir / name).write_text('#!/usr/bin/python3\nimport json, os, sys\n'
                                        'open(os.environ["TEST_LOG"], "a").write(json.dumps(sys.argv) + "\\n")\n')
            (bin_dir / name).chmod(0o755)
        self.env = dict(os.environ, HOME=str(self.home), PATH=f"{bin_dir}:/usr/bin:/bin", TEST_LOG=str(self.log))
        self.script = self.hypr / "scripts/wallpaper.sh"

    def run_script(self, *args, check=True):
        return subprocess.run([self.script, *args], env=self.env, check=check, capture_output=True, text=True)

    def shown(self, count):
        # swaybg is started in the background
        for _ in range(100):
            calls = [json.loads(line) for line in self.log.read_text().splitlines()] if self.log.exists() else []
            shown = [call[2] for call in calls if call[0].endswith("swaybg")]
            if len(shown) >= count:
                return shown
            time.sleep(0.05)
        return shown

    def test_plain_wallpaper_is_shown_as_is_and_remembered(self):
        (self.hypr / ".theme-state").write_text("nord\n")
        picture = self.home / "Wallpapers/a b.png"
        Image.new("RGB", (4, 4), "red").save(picture)
        self.run_script("set", "nord", str(picture))
        self.run_script("set", "dracula", str(picture))
        self.assertEqual(self.shown(1), [str(picture)])
        self.assertEqual(self.run_script("get", "nord").stdout, f"{picture}\n")
        self.assertEqual(self.run_script("get", "dracula").stdout, f"{picture}\n")

    def test_dynamic_wallpapers_follow_the_theme(self):
        animation = self.home / "Wallpapers/dynamic/lain-face.ascii.json"
        for theme in ("nord", "rose-pine"):
            (self.hypr / ".theme-state").write_text(f"{theme}\n")
            self.run_script("set", theme, str(animation))
        first, second = (Image.open(path) for path in self.shown(2))
        self.assertEqual(first.size, (1920, 1072))
        self.assertNotEqual(first.getpixel((0, 0)), second.getpixel((0, 0)))
        self.assertEqual(self.run_script("get", "nord").stdout, f"{animation}\n")

    def test_list_puts_the_theme_folder_first_and_skips_animation_data(self):
        walls = self.home / "Wallpapers"
        (walls / "nord").mkdir()
        for name in ("nord/b.jpg", "a.png", "dynamic/glyphs.png", "dynamic/lain-face.ascii.png", "notes.txt"):
            (walls / name).touch()
        listed = self.run_script("list", "nord").stdout.split()
        self.assertEqual(listed[0], str(walls / "nord/b.jpg"))
        self.assertIn(str(walls / "dynamic/lain-face.ascii.json"), listed)
        self.assertIn(str(walls / "a.png"), listed)
        self.assertFalse(any(path.endswith((".ascii.png", "glyphs.png", ".txt")) for path in listed))

    def test_list_without_a_theme_lists_the_shared_folders(self):
        (self.home / "Wallpapers/a.png").touch()
        self.assertIn(str(self.home / "Wallpapers/a.png"), self.run_script("list", "").stdout.split())

    def test_missing_wallpaper_changes_nothing(self):
        failed = self.run_script("set", "nord", str(self.home / "gone.png"), check=False)
        self.assertNotEqual(failed.returncode, 0)
        self.assertFalse((self.hypr / ".wallpaper-state").exists())


if __name__ == "__main__":
    unittest.main()
