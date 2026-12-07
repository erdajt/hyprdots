# art

every picture here is text: a console font, 8x16 pixels a character, colored from the palette.

## console_art.py

`art/console_art.py` turns a picture or an animation into colored ascii. one source, many targets:

| `--format` | for | output |
| --- | --- | --- |
| `steps` | the luks prompt | console escape sequences, one frame after another |
| `dur` | ly | ly's animation file |
| `markup` | hyprlock | one pango markup frame per line |
| `png` | grub, previews | a picture drawn with the console font |
| `cells` | the shell | data for the gpu shader, below |

| option | does |
| --- | --- |
| `--columns`, `--lines` | the grid, 240x67 fills 1920x1080 |
| `--gamma` | below 1 lifts the dark areas |
| `--gravity` | which part to keep when cropping |
| `--frame-seconds` | animation speed |
| `--shaded` | tones behind the glyphs as well, as the room does |
| `--window-center` | where the prompt window sits, 0 top to 1 bottom |

## cells for the shell

```bash
python3 art/console_art.py art/src/ly.gif Wallpapers/dynamic/lain-room.ascii.png --format cells \
    --shaded --gamma 1.3 --columns 240 --lines 67
```

writes three files:

- `lain-room.ascii.png`: one pixel per cell, frames stacked top to bottom. red is the character, green the foreground role, blue the background role.
- `glyphs.png`: the 95 printable characters of the console font, 8x16 each.
- `lain-room.ascii.json`: grid size, frame count and speed. this is the file you pick as a wallpaper.

colors are roles from `hypr/themes/palettes.json`, not values, so the shader draws one animation in any theme. a whole animation is a few hundred KB, and drawing it is one texture lookup per pixel.

to make your own animated wallpaper, run the command above on any gif, webp or picture and put the three files in `~/Wallpapers/dynamic/`.

## the globe

`art/land_mask.py` rasterizes natural earth's public domain 110m land into a one degree mask and writes it as run lengths for the vpn widget:

```bash
curl -LO https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_110m_land.geojson
python3 art/land_mask.py ne_110m_land.geojson quickshell/widgets/vpn/land.js
```

## quote walls

`art/quote_wall.py` redraws a picture as a wall of lain quotes, each letter colored by the brightness under it. that is how `Wallpapers/dynamic/lain*.png` were made.
