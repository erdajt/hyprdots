"""Check the cell data the shell draws against the converter's own renderer."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "art"))
import console_art  # noqa: E402


class CellsTests(unittest.TestCase):
    def convert(self, folder, name, *options):
        output = folder / name
        subprocess.run([sys.executable, ROOT / "art/console_art.py", ROOT / "art/src/luks.webp", output,
                        "--columns", "30", "--lines", "8", *options], check=True)
        return output

    def test_cells_decode_to_the_same_picture(self):
        with tempfile.TemporaryDirectory(prefix="hyprdots-test-") as temp:
            folder = Path(temp)
            cells = self.convert(folder, "face.ascii.png", "--format", "cells")
            picture = self.convert(folder, "face.png", "--format", "png")
            meta = json.loads(cells.with_suffix(".json").read_text())
            self.assertEqual((meta["columns"], meta["lines"], meta["cells"]), (30, 8, "face.ascii.png"))
            self.assertTrue((folder / meta["glyphs"]).is_file())
            data = Image.open(cells).load()
            screen = [[(chr(data[x, y][0]), data[x, y][1], data[x, y][2]) for x in range(30)] for y in range(8)]
            self.assertTrue(all(" " <= char <= "~" and front < 16 and back < 16 for row in screen for char, front, back in row))
            self.assertEqual(console_art.png([screen], 30, 8, 0, 0, console_art.PLAIN), picture.read_bytes())

    def test_shaded_cells_use_palette_roles(self):
        with tempfile.TemporaryDirectory(prefix="hyprdots-test-") as temp:
            cells = self.convert(Path(temp), "room.ascii.png", "--format", "cells", "--shaded")
            backs = {pixel[2] for pixel in Image.open(cells).get_flattened_data()}
            self.assertTrue(backs <= set(range(16)) and len(backs) > 1, backs)


if __name__ == "__main__":
    unittest.main()
