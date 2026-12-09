"""Check the shared palette and the lock screen recoloring."""
import base64
import io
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
            env = dict(os.environ, HOME=str(home), LY_COLORS=str(home / "no-ly"))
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


class LyTests(unittest.TestCase):
    def setUp(self):
        self.data = json.loads((ROOT / "hypr/themes/palettes.json").read_text())
        self.temp = tempfile.TemporaryDirectory(prefix="hyprdots-test-")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        shutil.copytree(ROOT / "hypr", self.root / ".config/hypr")
        self.colors = self.root / "colors"
        self.env = dict(os.environ, HOME=str(self.root), LY_COLORS=str(self.colors))

    def switch(self, theme):
        subprocess.run([sys.executable, self.root / ".config/hypr/scripts/palette.py", theme], env=self.env, check=True)

    def paint(self, mode):
        # palette.sh only paints a terminal, so script gives it one
        out = subprocess.run(["script", "-qc", f"sh {ROOT / 'ly/palette.sh'} {mode}", "/dev/null"],
                             env=self.env, capture_output=True, text=True, check=True).stdout
        return re.findall(r"\x1b\]P([0-9a-f])([0-9a-fA-F]{6})", out)

    def test_theme_switch_reaches_ly(self):
        self.colors.touch()
        self.switch("nord")
        self.assertEqual(self.colors.read_text().split(), self.data["themes"]["nord"])
        self.assertEqual([color for _, color in self.paint("")], self.data["themes"]["nord"])

    def test_no_ly_no_file(self):
        self.switch("nord")
        self.assertFalse(self.colors.exists())

    def test_text_and_clock_slot_is_the_rose_of_the_theme(self):
        self.colors.touch()
        self.switch("dracula")
        slots = dict(self.paint("shades"))
        colors = dict(zip(self.data["roles"], self.data["themes"]["dracula"]))
        self.assertEqual(slots["b"], colors["rose"])
        self.assertEqual(slots["0"], colors["base"])
        self.assertEqual(len(slots), 16)

    def test_bad_colors_fall_back_to_rose_pine(self):
        self.colors.write_text("191724; reboot\n")
        slots = [color for _, color in self.paint("")]
        self.assertEqual(slots, self.data["themes"]["rose-pine"])


class AppTests(unittest.TestCase):
    def setUp(self):
        self.data = json.loads((ROOT / "hypr/themes/palettes.json").read_text())
        self.temp = tempfile.TemporaryDirectory(prefix="hyprdots-test-")
        self.addCleanup(self.temp.cleanup)
        self.home = Path(self.temp.name)
        shutil.copytree(ROOT / "hypr", self.home / ".config/hypr")
        self.spicetify = self.home / ".config/spicetify/Themes/lain"
        self.vesktop = self.home / ".config/vesktop/themes"
        self.env = dict(os.environ, HOME=str(self.home), LY_COLORS=str(self.home / "no-ly"))
        for name in ("SPICETIFY_THEME", "VESKTOP_THEMES", "GTK_CONFIG", "BRAVE_CONFIG", "FASTFETCH_CONFIG"):
            self.env.pop(name, None)

    def switch(self, theme):
        subprocess.run([sys.executable, self.home / ".config/hypr/scripts/palette.py", theme], env=self.env, check=True)

    def palette_of(self, png):
        from PIL import Image
        with Image.open(io.BytesIO(png)) as image:
            return image.getpalette()[:48], image.n_frames

    def test_nothing_is_written_for_apps_that_are_not_set_up(self):
        self.switch("nord")
        self.assertFalse((self.home / ".config/spicetify").exists())
        self.assertFalse((self.home / ".config/vesktop").exists())

    def test_spotify_takes_the_theme_colors_and_recolored_animations(self):
        self.spicetify.mkdir(parents=True)
        self.switch("dracula")
        colors = dict(zip(self.data["roles"], self.data["themes"]["dracula"]))
        scheme = self.spicetify.joinpath("color.ini").read_text()
        self.assertTrue(scheme.startswith("[lain]\n"))
        self.assertIn(f"main = {colors['base']}\n", scheme)
        self.assertIn(f"button = {colors['rose']}\n", scheme)
        for name in ("strip", "room"):
            palette, frames = self.palette_of((self.spicetify / f"assets/lain/{name}.png").read_bytes())
            self.assertEqual(bytes(palette).hex(), "".join(self.data["themes"]["dracula"]))
            self.assertGreater(frames, 1)

    def test_vesktop_theme_carries_the_palette_and_both_animations(self):
        self.vesktop.mkdir(parents=True)
        self.switch("nord")
        css = (self.vesktop / "lain.css").read_text()
        self.assertTrue(css.startswith("/**\n * @name lain"))
        self.assertIn(f"--lain-base: #{self.data['themes']['nord'][0]};", css)
        self.assertNotIn("/* palette */", css)
        for name in ("face",):
            data = re.search(rf"--lain-{name}: url\(data:image/png;base64,([A-Za-z0-9+/=]+)\);", css)[1]
            palette, _ = self.palette_of(base64.b64decode(data))
            self.assertEqual(bytes(palette).hex(), "".join(self.data["themes"]["nord"]))

    def test_gtk_takes_the_theme_and_the_terminal_colors(self):
        self.switch("everforest")
        colors = dict(zip(self.data["roles"], self.data["themes"]["everforest"]))
        gtk3 = (self.home / ".config/gtk-3.0/gtk.css").read_text()
        gtk4 = (self.home / ".config/gtk-4.0/gtk.css").read_text()
        self.assertIn(f"@define-color lain_base #{colors['base']};", gtk3)
        self.assertIn(f"--lain-rose: #{colors['rose']};", gtk4)
        self.assertIn("@define-color lain_term_bg #", gtk3)
        terminal = self.home / ".config/ghostty/themes/everforest.conf"
        terminal.parent.mkdir(parents=True)
        terminal.write_text("background = #010203\nforeground = #a0b0c0\npalette = 0=#ffffff\n")
        self.switch("everforest")
        gtk3 = (self.home / ".config/gtk-3.0/gtk.css").read_text()
        self.assertIn("@define-color lain_term_bg #010203;", gtk3)
        self.assertIn("@define-color lain_term_fg #a0b0c0;", gtk3)

    def test_gtk_css_of_your_own_is_left_alone(self):
        mine = self.home / ".config/gtk-3.0/gtk.css"
        mine.parent.mkdir(parents=True)
        mine.write_text("window { color: red; }\n")
        result = subprocess.run([sys.executable, self.home / ".config/hypr/scripts/palette.py", "nord"],
                                env=self.env, capture_output=True, text=True, check=True)
        self.assertEqual(mine.read_text(), "window { color: red; }\n")
        self.assertIn("leaving", result.stderr)
        self.assertTrue((self.home / ".config/gtk-4.0/gtk.css").exists())

    def test_fastfetch_takes_the_theme_once_it_is_set_up(self):
        fetch = self.home / ".config/fastfetch"
        self.switch("nord")
        self.assertFalse(fetch.exists())
        fetch.mkdir()
        self.switch("nord")
        colors = dict(zip(self.data["roles"], self.data["themes"]["nord"]))
        config = (fetch / "config.jsonc").read_text()
        self.assertIn(f'"keys": "#{colors["rose"]}"', config)
        self.assertIn('"format": "nord"', config)
        parsed = json.loads(re.sub(r"^\s*(//.*|/\*.*\*/)$", "", config, flags=re.M))
        self.assertEqual(parsed["logo"]["type"], "kitty-direct")
        palette, frames = self.palette_of((fetch / "lain.png").read_bytes())
        self.assertEqual(frames, 1)
        self.assertEqual(bytes(palette).hex(), "".join(self.data["themes"]["nord"]))

    def test_fastfetch_config_of_your_own_is_left_alone(self):
        mine = self.home / ".config/fastfetch/config.jsonc"
        mine.parent.mkdir(parents=True)
        mine.write_text('{ "modules": ["os"] }\n')
        result = subprocess.run([sys.executable, self.home / ".config/hypr/scripts/palette.py", "nord"],
                                env=self.env, capture_output=True, text=True, check=True)
        self.assertEqual(mine.read_text(), '{ "modules": ["os"] }\n')
        self.assertIn("leaving", result.stderr)

    def test_brave_new_tab_takes_the_terminal_background_while_closed(self):
        brave = self.home / ".config/BraveSoftware/Brave-Browser"
        preferences = brave / "Default/Preferences"
        preferences.parent.mkdir(parents=True)
        preferences.write_text(json.dumps({"brave": {"new_tab_page": {"show_clock": False}}, "kept": 1}))
        terminal = self.home / ".config/ghostty/themes/nord.conf"
        terminal.parent.mkdir(parents=True)
        terminal.write_text("background = #0a0b0c\n")
        self.switch("nord")
        written = json.loads(preferences.read_text())
        self.assertEqual(written["brave"]["new_tab_page"]["background"]["selected_value"], "#0a0b0c")
        self.assertEqual((written["kept"], written["brave"]["new_tab_page"]["show_clock"]), (1, False))
        (brave / "SingletonLock").symlink_to("host-1")
        self.switch("everforest")
        self.assertEqual(json.loads(preferences.read_text()), written)

    def test_game_mode_gives_vesktop_a_still_face(self):
        self.vesktop.mkdir(parents=True)
        run = self.home / "run"
        run.mkdir()
        self.env["XDG_RUNTIME_DIR"] = str(run)
        face = lambda: self.palette_of(base64.b64decode(re.search(
            r"--lain-face: url\(data:image/png;base64,([A-Za-z0-9+/=]+)\);", (self.vesktop / "lain.css").read_text())[1]))[1]
        self.switch("nord")
        self.assertGreater(face(), 1)
        (run / "hyprdots-game").touch()
        (self.home / ".config/gtk-3.0/gtk.css").unlink()
        subprocess.run([sys.executable, self.home / ".config/hypr/scripts/palette.py", "nord", "--only", "vesktop"], env=self.env, check=True)
        self.assertEqual(face(), 1)
        self.assertFalse((self.home / ".config/gtk-3.0/gtk.css").exists())


if __name__ == "__main__":
    unittest.main()
