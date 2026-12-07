#!/usr/bin/python3
"""Write the land of a GeoJSON file (Natural Earth's ne_110m_land) as a one-degree mask for the shell's globe."""
import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw

WIDTH, HEIGHT = 360, 180


def rasterize(geojson):
    mask = Image.new("1", (WIDTH, HEIGHT))
    draw = ImageDraw.Draw(mask)
    for feature in geojson["features"]:
        geometry = feature["geometry"]
        polygons = [geometry["coordinates"]] if geometry["type"] == "Polygon" else geometry["coordinates"]
        for rings in polygons:
            for index, ring in enumerate(rings):
                points = [((lon + 180) * WIDTH / 360, (90 - lat) * HEIGHT / 180) for lon, lat in ring]
                draw.polygon(points, fill=0 if index else 1)
    return mask


def runs(mask):
    rows = []
    for y in range(HEIGHT):
        lengths, value, length = [], 0, 0
        for x in range(WIDTH):
            land = 1 if mask.getpixel((x, y)) else 0
            if land == value:
                length += 1
            else:
                lengths.append(length)
                value, length = land, 1
        lengths.append(length)
        rows.append(",".join(map(str, lengths)))
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("geojson", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    rows = runs(rasterize(json.loads(args.geojson.read_text())))
    args.output.write_text(
        ".pragma library\n"
        "// written by art/land_mask.py from Natural Earth's 110m land (public domain): one row per degree of\n"
        "// latitude from the north pole, as run lengths that start with water\n"
        f"var rows = {json.dumps(rows, separators=(',', ':'))};\n"
        "var land = new Uint8Array(360 * 180);\n"
        "rows.forEach(function (row, y) {\n"
        "    var x = 0;\n"
        "    row.split(\",\").forEach(function (length, index) {\n"
        "        land.fill(index % 2, y * 360 + x, y * 360 + x + Number(length));\n"
        "        x += Number(length);\n"
        "    });\n"
        "});\n"
        "function at(latitude, longitude) {\n"
        "    var y = Math.min(179, Math.max(0, Math.floor(90 - latitude)));\n"
        "    var x = ((Math.floor(longitude + 180) % 360) + 360) % 360;\n"
        "    return land[y * 360 + x] === 1;\n"
        "}\n"
    )


if __name__ == "__main__":
    main()
