# Art export tool

[`extract_art.py`](extract_art.py) converts the editable Photoshop and Aseprite artwork in [`art_source/`](../art_source/) into the textures and animation resources that Godot loads. The generated files are already included in the project, so you only need to run the script when you want to regenerate them after editing the source art.

## What it exports

| Source | Output | What the script does |
| --- | --- | --- |
| Photoshop files in `art_source/*.psd` | `assets/screens/*.png` | Saves the flattened room and menu designs as PNGs. |
| Selected layers in `DinerDesign.psd` and `KitchenDesign.psd` | `assets/furniture/*.png` | Cuts out tables, counters, and cooking equipment. The script takes the colors from the flattened design and uses each selected layer’s transparency as a mask. |
| `art_source/diner/door/door1.png` | `assets/furniture/door_open.png` | Crops the right half of the door artwork and uses it to make the open-door texture. |
| Aseprite files in `art_source/char/*.aseprite` | `assets/characters/*.png` and `*.tres` | Packs the frames into a PNG sprite sheet and writes a Godot `SpriteFrames` resource using the animation tags and frame durations from Aseprite. |

## How to run it

Run these commands from the project root with Python 3. The first command installs Pillow, the image library used by the script.

```powershell
python -m pip install Pillow
python tools/extract_art.py
```

The script overwrites existing generated files with the same names. Make lasting artwork changes in `art_source/`. If you reorder furniture layers in either room PSD, update the layer indices in `ROOM_LAYERS` in the script before regenerating the cutouts.
