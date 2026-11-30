# PandeMOOnium Style Guide

How to draw, export and import art so every sprite fits the same world. If you add a new kind of asset, add its rules here.

**Look:** simple, chunky cartoon style (Among Us is best reference) that should be readable at a glance and use Davis themes.

## 1. Art rules

- **Bold ink outlines on every object.** 4 px outlines using `#2A2420`, thinner lines for some details is acceptable.
- **Flat color with one shade.** One base color and one shadow tone per area, plus an optional highlight. No smooth gradients.
- **Hand-drawn, not perfect.** Lines can wobble a little, but use geometric shapes when it fits.
- **3/4 top-down view.** Objects show their top and their front face, characters face right, Godot flips them for left.
- **Readable at game size.** Check every sprite at 25% zoom (its real size on screen). If a detail disappears, make it bigger or drop it.

## 2. The cow and player colors

- The cow's body is drawn in **`#FFF3E3`**. The shader `shaders/player_recolor.gdshader` swaps it to the player's color in game, keeping the shading.
- Only the pixels in each frame's **mask** are recolored. Horns, snout, apron, spots and hooves stay as drawn.
- **Never draw the body in a player color.** Draw it in `#FFF3E3`, with shadows as darker versions of that same color, or the recolor breaks.
- Don't use `#FFF3E3` (or near it) anywhere else on the cow, or that spot will be recolored too.
- Offline lobby slots use the same shader with `grayscale = 1`.

## 3. Sizes and scale

Draw every asset at **2× (the master)**. In Godot, nodes are scaled to **0.25**, so one tile is **48 px** on screen and the 960 × 720 window is a **20 × 15 tile grid**.

| Asset | Artboard | Key lines | Godot setup |
|---|---|---|---|
| Character frame | 320 × 320 | Feet on y = 288, centered on x = 160 | `AnimatedSprite2D`, scale 0.25, offset (0, -128) |
| Floor tile | 192 × 192 | Art fills the square, no border outline | TileSet tile size 192, `TileMapLayer` scale 0.25 |
| Counter tile | 192 × 192 | Top face y 0–120 (front lip ~102–120), maple front 120–176, kick plate 176–192 | Same TileSet, physics layer 2 |
| Machine / station | 192 × 288 | Bottom 192 px is the counter tile it sits on, keep the art inside x 24–168 | `Art` in `Station.tscn`, scale 0.25, offset (0, -48) |

**Tiles**
- Floor tiles repeat, so anything crossing an edge must continue on the opposite edge.
- Counters only get side outlines on exposed ends (left end, middle, right end, single pieces).

## 4. Animation

Draw individual frames in Curve and animate them in Godot with `SpriteFrames`. One PNG per frame.

| Animation | Frames | Speed | Notes |
|---|---|---|---|
| `idle` | 1 | — | |
| `walk` | `walk_1`, idle, `walk_2`, idle | 6 fps | Near leg forward, then far leg forward, with the idle frame between. The near leg overlaps the body and reaches less far. |
| `sprint` | `sprint_1`, `sprint_2`, `sprint_3`, `sprint_2` | 12 fps | Near leg up, airborne, far leg up, airborne. Lean back, eyes squeezed shut, mouth open. |

- Keep the feet on y = 288 in **every** frame, or the cow will bob.
- Stations use `idle`, `working` and `done` animations. Any that are missing fall back to `idle`.

## 5. Export pipeline

The helper scripts are in `tools/` at the repo root. They need Python 3 and Pillow (`python3 -m pip install pillow`, once). Run them from the repo root.

| Step | Command | When |
|---|---|---|
| Strip the white background | `python3 tools/remove_white_bg.py file.png` | Any sprite exported with a white background |
| Also strip enclosed white areas | `python3 tools/remove_white_bg.py --holes file.png` | Machines with see-through gaps. **Never on the cow**, it deletes the apron. |
| Make recolor masks | `python3 tools/make_masks.py path/to/cow_*.png` | Every cow frame, after stripping the background |

- Floor and counter tiles fill the whole square, so they don't need stripping.
- `make_masks.py` writes into a `masks` folder next to the frames. Move each mask next to its frame, named `<frame>_mask.png` (for example `cow_walk_1.png` → `cow_walk_1_mask.png`). `player_visual.gd` finds them by that name.

## 6. Importing into Godot

**Where files go**

```
game/assets/sprites/
  player/default/   cow frames + their _mask.png files
  lobby/            lobby cow portraits
  tiles/            floor and counter tiles, kitchen_tileset.tres
  stations/         one PNG per machine (and per animation frame)
```

**Import settings**
- **Mipmaps → Generate** on for every sprite. The art is shrunk to 25%, and without mipmaps it shimmers.
- Set **Texture → Filter** to **Linear Mipmap** on the sprite node or on the scene root.
- To replace art, overwrite the PNG with the same name and size. Godot reimports it and every scene using it updates.

**Draw order**
- The kitchen uses **Y Sort**: things lower on screen draw in front.
- Anything that should sort with counters and players must sit directly under a Y-sorted node (`Kitchen`, or the game's world node), and every parent above it must have Y Sort on too.
- Station roots sit at their tile's center (for example y = 216 on counter row 4), so they sort just in front of their counter. To move the art, move `Art`, not the root.
- The floor uses `z_index = -1` so it is always behind everything.