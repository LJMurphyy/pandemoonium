extends SceneTree
## Builds the café tiles and their TileSet from a few settings, so the look can be tuned
## without redrawing anything by hand. Run from the repo root:
##
##   /Applications/Godot.app/Contents/MacOS/Godot --headless --path game -s res://tools/build_cafe_tiles.gd
##
## Writes (into assets/sprites/tiles/cafe/):
##   floor.png      Logan's stone floor tile, glare removed   kind "floor"   (walkable)
##   planks.png     wooden floor of the customer area     kind "planks"  (customers only)
##   wall.png       back wall                             kind "wall"    (solid)
##   wall_trim.png  lowest wall row, with the cream trim   kind "wall"    (solid)
##   counter.png    8 x 6 atlas, one countertop per neighbour combination (auto-tiled, 47 tiles)
##   counter_front.png  4 x 1 atlas: a counter's front face, drawn at the top of the FLOOR tile
##                  below it, plus its shadow on the floor   kind "counter_front"
##   cafe_tileset.tres
##
## Counters use a "match corners and sides" terrain: paint them with the Terrains tab in the
## TileMap editor and Godot picks the right piece. A piece's mask says which neighbours are
## counters too: N 1, E 2, S 4, W 8, NE 16, SE 32, SW 64, NW 128. A corner only matters when both
## sides next to it are counters (then a missing corner is an inside corner and gets a little
## outline), so there are 47 pieces, laid out in COUNTER_MASKS order, 8 per row.
## Open sides get an outline. Top corners round; bottom corners don't, the front face below
## carries the counter's outline down and rounds instead. A counter tile is all countertop; its front face is not part of
## it. The face goes on the floor tile in front of it, placed automatically by
## scripts/map/counter_fronts.gd. Front atlas cell (mask, 0): W 1 + E 2 set when the counter
## next to it also has a face (so the face runs on; ends get outlined and rounded).
##
## Every tile is 192 px (drawn at 4x, shown at 0.25 = 48 px, see docs/STYLE_GUIDE.md). Any PNG
## can be replaced by hand-drawn art of the same size and layout; re-running this overwrites it.
##
## Each tile carries custom data that game code reads instead of hard-coded rows:
##   kind     String  floor / planks / wall / counter / counter_front

const Palette = preload("res://scripts/map/cafe_palette.gd")

const OUT_DIR := "res://assets/sprites/tiles/cafe/"
const TILESET_PATH := "res://assets/sprites/tiles/cafe/cafe_tileset.tres"

## Master pixels per tile (4x the 48 px on-screen tile).
const T := 192
const SCALE := 4.0 # master px per screen px

# --- look (screen px) ---
const OUTLINE := 3.0        # counter outline
const CORNER := 8.0         # radius of a counter's outer corners
const FACE := 20.0          # height of a counter's front face (on the floor tile below it)
const FACE_SHADOW := 8.0    # shadow the counter casts on the floor, below its face
const FACE_SHADOW_COLOR := Color(0.16, 0.08, 0.04, 0.22)
const WALL_STRIPE_EVERY := 48.0 # a seam between wall boards, one per tile
const WALL_STRIPE_W := 2.0
const TRIM_TOP := 12.0      # wall_trim: wall above this line, the wooden rail below
const TRIM_EDGE_W := 4.0    # wall_trim: dark edge on top of the rail
const PLANK_SEAM_W := 2.0
const PLANK_LINE_EVERY := 24.0

# --- collision (screen px) ---
## A counter's front face is solid, so players stop in front of it. Cows are taller than a tile,
## so their heads still reach over the counter, like standing at a real counter.

## The 47 counter pieces, in atlas order (see _counter_masks()).
var COUNTER_MASKS: Array[int] = _counter_masks()
const ATLAS_COLUMNS := 8
## Counter tops and fronts are drawn in this colour, then textured with Logan's art (_textured()).
const TEXTURE_KEY := Color.WHITE

const TERRAIN_SET := 0
const TERRAIN_COUNTER := 0

# Source ids in the TileSet. Keep these stable: World.tscn stores them per cell.
enum Src { FLOOR, PLANKS, WALL, WALL_TRIM, COUNTER, COUNTER_FRONT }

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_save(clean_floor(), "floor.png")
	_save(_svg_tile(_planks_svg()), "planks.png")
	_save(_svg_tile(_wall_svg(false)), "wall.png")
	_save(_svg_tile(_wall_svg(true)), "wall_trim.png")
	var rows := ceili(COUNTER_MASKS.size() / float(ATLAS_COLUMNS))
	var atlas := Image.create_empty(T * ATLAS_COLUMNS, T * rows, false, Image.FORMAT_RGBA8)
	var granite := clean_granite()
	var granite_at := func(x: int, _y_in_fill: int, y: int) -> Color:
		return granite.get_pixel(GRANITE_RECT.position.x + x % GRANITE_RECT.size.x, GRANITE_RECT.position.y + y % GRANITE_RECT.size.y)
	for i in COUNTER_MASKS.size():
		var tile := _textured(_svg_tile(_counter_svg(COUNTER_MASKS[i])), granite_at)
		atlas.blit_rect(tile, Rect2i(0, 0, T, T), _atlas_coords(i) * T)
	_save(atlas, "counter.png")
	var fronts := Image.create_empty(T * 4, T, false, Image.FORMAT_RGBA8)
	var wood := _load_rgba(FRONT_ART)
	var face_h := FACE * SCALE - OUTLINE * SCALE # the inside of the face, below its top edge
	var wood_at := func(x: int, _y_in_fill: int, y: int) -> Color:
		var row := FRONT_ROWS.x + int(clampf(y / face_h, 0.0, 0.999) * (FRONT_ROWS.y - FRONT_ROWS.x))
		return wood.get_pixel(4 + x % (wood.get_width() - 8), row)
	for mask in 4:
		var tile := _textured(_svg_tile(_front_svg(mask)), wood_at)
		fronts.blit_rect(tile, Rect2i(0, 0, T, T), Vector2i(mask * T, 0))
	_save(fronts, "counter_front.png")
	# The PNGs must be imported before the TileSet can point at them; the caller re-runs
	# with --import (see the usage note). When the textures are already known, build it now.
	if ResourceLoader.exists(OUT_DIR + "counter_front.png"):
		_build_tileset()
	else:
		print("Tiles written. Run `--headless --path game --import`, then run this again to build the TileSet.")
	quit()

## Fills drawn in TEXTURE_KEY (white) take their colour from `texture_at.call(x, 0, y)` instead;
## anti-aliased edges against the outline blend into it the same way. Shadows (see-through
## pixels) are left alone.
func _textured(img: Image, texture_at: Callable) -> Image:
	var ink := Palette.INK
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.9:
				continue
			var t := clampf((c.r - ink.r) / (TEXTURE_KEY.r - ink.r), 0.0, 1.0)
			if t <= 0.0:
				continue
			var tex: Color = texture_at.call(x, 0, y)
			var out := ink.lerp(tex, t)
			out.a = c.a
			img.set_pixel(x, y, out)
	return img

func _save(img: Image, file: String) -> void:
	img.save_png(ProjectSettings.globalize_path(OUT_DIR + file))
	print("wrote ", OUT_DIR + file)

func _svg_tile(body: String, w := T, h := T) -> Image:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">%s</svg>' % [w, h, w, h, body]
	var img := Image.new()
	var err := img.load_svg_from_string(svg, 1.0)
	assert(err == OK, "bad SVG")
	img.convert(Image.FORMAT_RGBA8)
	return img

# --- SVG helpers (all sizes in master px) ---

static func _fill(c: Color) -> String:
	return 'fill="#%s" fill-opacity="%.3f"' % [c.to_html(false), c.a]

static func _stroke(c: Color, w: float) -> String:
	return 'stroke="#%s" stroke-opacity="%.3f" stroke-width="%.1f"' % [c.to_html(false), c.a, w]

static func _rect(x: float, y: float, w: float, h: float, attrs: String) -> String:
	return '<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" %s/>' % [x, y, w, h, attrs]

## Rectangle with its own radius per corner (tl, tr, br, bl).
static func _round_rect(x0: float, y0: float, x1: float, y1: float, r: Array, attrs: String) -> String:
	var d := "M%.1f %.1f " % [x0 + r[0], y0]
	d += "H%.1f " % (x1 - r[1])
	if r[1] > 0: d += "A%.1f %.1f 0 0 1 %.1f %.1f " % [r[1], r[1], x1, y0 + r[1]]
	d += "V%.1f " % (y1 - r[2])
	if r[2] > 0: d += "A%.1f %.1f 0 0 1 %.1f %.1f " % [r[2], r[2], x1 - r[2], y1]
	d += "H%.1f " % (x0 + r[3])
	if r[3] > 0: d += "A%.1f %.1f 0 0 1 %.1f %.1f " % [r[3], r[3], x0, y1 - r[3]]
	d += "V%.1f " % (y0 + r[0])
	if r[0] > 0: d += "A%.1f %.1f 0 0 1 %.1f %.1f " % [r[0], r[0], x0 + r[0], y0]
	return '<path d="%sZ" %s/>' % [d, attrs]

# --- tiles ---

func _planks_svg() -> String:
	var s := _rect(0, 0, T, T, _fill(Palette.PLANK))
	var y := PLANK_LINE_EVERY * SCALE
	while y < T:
		s += _rect(0, y - SCALE, T, 2 * SCALE, _fill(Color(0, 0, 0, 0.08)))
		y += PLANK_LINE_EVERY * SCALE
	return s + _rect(T - PLANK_SEAM_W * SCALE, 0, PLANK_SEAM_W * SCALE, T, _fill(Palette.PLANK_SEAM))

func _wall_svg(trim: bool) -> String:
	var s := _rect(0, 0, T, T, _fill(Palette.WALL))
	var x := WALL_STRIPE_EVERY * SCALE
	while x <= T:
		s += _rect(x - WALL_STRIPE_W * SCALE, 0, WALL_STRIPE_W * SCALE, T, _fill(Palette.WALL_STRIPE))
		x += WALL_STRIPE_EVERY * SCALE
	if trim:
		var top := TRIM_TOP * SCALE
		var edge := TRIM_EDGE_W * SCALE
		s += _rect(0, top, T, edge, _fill(Palette.TRIM_EDGE))
		s += _rect(0, top + edge, T, T - top - edge, _fill(Palette.TRIM))
	return s

## mask bits: N 1, E 2, S 4, W 8 (set = connected to another counter on that side).
func _counter_svg(mask: int) -> String:
	var n := mask & 1 != 0
	var e := mask & 2 != 0
	var s_ := mask & 4 != 0
	var w := mask & 8 != 0
	var o := OUTLINE * SCALE
	var r := CORNER * SCALE
	# Connected sides are pushed outside the tile, so their outline is cut off and the
	# wood runs straight into the neighbour.
	var x0 := o / 2.0 if not w else -o
	var x1 := T - o / 2.0 if not e else T + o
	var y0 := o / 2.0 if not n else -o
	var y1 := T - o / 2.0 if not s_ else T + o
	# only the top corners round: below an open south side the front face continues the outline
	var radii := [r if not n and not w else 0.0, r if not n and not e else 0.0, 0.0, 0.0]
	var out := _round_rect(x0, y0, x1, y1, radii, _fill(TEXTURE_KEY) + " " + _stroke(Palette.INK, o))
	# inside corners: both sides are counter but the diagonal isn't, so the neighbours' outlines
	# meet here; fill in the square between them
	for c in [[n and e and mask & 16 == 0, T - o, 0.0], [s_ and e and mask & 32 == 0, T - o, T - o],
			[s_ and w and mask & 64 == 0, 0.0, T - o], [n and w and mask & 128 == 0, 0.0, 0.0]]:
		if c[0]:
			out += _rect(c[1], c[2], o, o, _fill(Palette.INK))
	return out

## Every distinct counter piece: a corner bit is kept only when both sides next to it are set.
static func _counter_masks() -> Array[int]:
	var masks: Array[int] = []
	for mask in 256:
		if _canonical(mask) == mask:
			masks.append(mask)
	return masks

static func _canonical(mask: int) -> int:
	var out := mask & 15
	for corner in [[16, 1, 2], [32, 4, 2], [64, 4, 8], [128, 1, 8]]: # NE, SE, SW, NW
		if mask & corner[0] and mask & corner[1] and mask & corner[2]:
			out |= corner[0]
	return out

static func _atlas_coords(i: int) -> Vector2i:
	return Vector2i(i % ATLAS_COLUMNS, i / ATLAS_COLUMNS)

## The front face of a counter, at the top of the floor tile in front of it.
## mask bits: W 1, E 2 (set = the face carries on into that side).
func _front_svg(mask: int) -> String:
	var w := mask & 1 != 0
	var e := mask & 2 != 0
	var o := OUTLINE * SCALE
	var r := CORNER * SCALE
	var x0 := o / 2.0 if not w else -o
	var x1 := T - o / 2.0 if not e else T + o
	var face := FACE * SCALE
	var shadow := FACE_SHADOW * SCALE
	# shadow on the floor, then the face (its top edge runs under the countertop's outline)
	var out := _round_rect(x0, 0, x1, face + shadow, [0.0, 0.0, r if not e else 0.0, r if not w else 0.0],
		_fill(FACE_SHADOW_COLOR))
	out += _round_rect(x0, -o, x1, face - o / 2.0, [0.0, 0.0, r if not e else 0.0, r if not w else 0.0],
		_fill(TEXTURE_KEY) + " " + _stroke(Palette.INK, o))
	return out

# --- Logan's textures, without the glare ---------------------------------------------------

## The source art (docs/STYLE_GUIDE.md): a stone floor tile, a granite counter tile and a counter
## back tile whose lower part is the wooden front. Each has a light diagonal "glare" painted on;
## it's taken out here so the files themselves stay as drawn.
const FLOOR_ART := "res://assets/sprites/tiles/floor_tile.png"
const GRANITE_ART := "res://assets/sprites/tiles/counter_top_tile.png"
const FRONT_ART := "res://assets/sprites/tiles/counter_back_tile.png"
## The plain granite inside counter_top_tile (inside its border and bottom edge).
const GRANITE_RECT := Rect2i(2, 2, 180, 180)
## The counter's front in counter_back_tile: dark wood lip, wood, kick plate.
const FRONT_ROWS := Vector2i(122, 190)
## How much lighter than its surroundings a pixel must be to count as glare.
const GLARE_LIGHTER := 0.025
const STREAK_LIGHTER := 0.03

static func _lum(c: Color) -> float:
	return c.r * 0.299 + c.g * 0.587 + c.b * 0.114

static func _load_rgba(path: String) -> Image:
	var img := Image.load_from_file(path)
	img.convert(Image.FORMAT_RGBA8)
	return img

## Average brightness in a (2r+1)^2 box around each pixel of `area`.
static func _blurred_lum(img: Image, area: Rect2i, r: int) -> Dictionary:
	var out := {}
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var s := 0.0
			var n := 0
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					var p := Vector2i(x + dx, y + dy)
					if area.has_point(p):
						s += _lum(img.get_pixelv(p))
						n += 1
			out[Vector2i(x, y)] = s / n
	return out

static func _dilate(mask: Dictionary, area: Rect2i, r: int) -> Dictionary:
	var out := {}
	for p in mask:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var q: Vector2i = p + Vector2i(dx, dy)
				if area.has_point(q):
					out[q] = true
	return out

## The granite with its glare band replaced by granite from elsewhere in the tile (the speckles
## are random, so a patch from another spot looks the same).
static func clean_granite() -> Image:
	var img := _load_rgba(GRANITE_ART)
	var area := GRANITE_RECT
	var base := _lum(img.get_pixelv(area.position + Vector2i(4, 4)))
	var blur := _blurred_lum(img, area, 4)
	var mask := {}
	for p in blur:
		if blur[p] > base + GLARE_LIGHTER:
			mask[p] = true
	mask = _dilate(mask, area, 3)
	var out := img.duplicate()
	for p in mask:
		for shift in [area.size.y / 2, area.size.y / 3, area.size.y * 2 / 3]:
			var q := Vector2i(p.x, area.position.y + posmod(p.y - area.position.y + shift, area.size.y))
			if not mask.has(q):
				out.set_pixelv(p, img.get_pixelv(q))
				break
	return out

## The stone floor with its thin diagonal streaks painted over from the stone around them.
static func clean_floor() -> Image:
	var img := _load_rgba(FLOOR_ART)
	var area := Rect2i(3, 3, img.get_width() - 6, img.get_height() - 6) # inside the grout line and its soft edge
	var blur := _blurred_lum(img, area, 4)
	var light := {}
	for p in blur:
		if _lum(img.get_pixelv(p)) > blur[p] + STREAK_LIGHTER:
			light[p] = true
	# a streak, not a speck: most of its neighbours along the diagonal are light too
	var mask := {}
	for p in light:
		var run := 0
		var inside := 0
		for k in range(-5, 6):
			var q: Vector2i = p + Vector2i(k, k)
			if area.has_point(q):
				inside += 1
				if light.has(q):
					run += 1
		if run >= maxi(3, ceili(inside * 0.55)): # near the edge there are fewer neighbours
			mask[p] = true
	mask = _dilate(mask, area, 1)
	var out := img.duplicate()
	for p in mask:
		var sum := Color(0, 0, 0, 0)
		var n := 0
		for dy in range(-5, 6):
			for dx in range(-5, 6):
				var q: Vector2i = p + Vector2i(dx, dy)
				if area.has_point(q) and not mask.has(q):
					sum += img.get_pixelv(q)
					n += 1
		if n > 0:
			out.set_pixelv(p, sum / n)
	return out

# --- TileSet ---

func _build_tileset() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 2) # player.gd collides with layer 2
	ts.set_physics_layer_collision_mask(0, 0)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "kind")
	ts.set_custom_data_layer_type(0, TYPE_STRING)
	ts.add_terrain_set()
	ts.set_terrain_set_mode(TERRAIN_SET, TileSet.TERRAIN_MODE_MATCH_CORNERS_AND_SIDES)
	ts.add_terrain(TERRAIN_SET)
	ts.set_terrain_name(TERRAIN_SET, TERRAIN_COUNTER, "Counter")
	ts.set_terrain_color(TERRAIN_SET, TERRAIN_COUNTER, Palette.COUNTER_FACE)

	_single(ts, Src.FLOOR, "floor.png", "floor", false)
	_single(ts, Src.PLANKS, "planks.png", "planks", false)
	_single(ts, Src.WALL, "wall.png", "wall", true)
	_single(ts, Src.WALL_TRIM, "wall_trim.png", "wall", true)

	var counter := TileSetAtlasSource.new()
	counter.texture = load(OUT_DIR + "counter.png")
	counter.texture_region_size = Vector2i(T, T)
	ts.add_source(counter, Src.COUNTER)
	var neighbours := [TileSet.CELL_NEIGHBOR_TOP_SIDE, TileSet.CELL_NEIGHBOR_RIGHT_SIDE,
		TileSet.CELL_NEIGHBOR_BOTTOM_SIDE, TileSet.CELL_NEIGHBOR_LEFT_SIDE,
		TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER, TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER,
		TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER, TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER]
	for i in COUNTER_MASKS.size():
		var mask := COUNTER_MASKS[i]
		var coords := _atlas_coords(i)
		counter.create_tile(coords)
		var data := counter.get_tile_data(coords, 0)
		data.terrain_set = TERRAIN_SET
		data.terrain = TERRAIN_COUNTER
		for bit in 8:
			if mask & (1 << bit):
				data.set_terrain_peering_bit(neighbours[bit], TERRAIN_COUNTER)
		data.set_custom_data("kind", "counter")
		_solid(data, -T / 2.0, T / 2.0)
	var front := TileSetAtlasSource.new()
	front.texture = load(OUT_DIR + "counter_front.png")
	front.texture_region_size = Vector2i(T, T)
	ts.add_source(front, Src.COUNTER_FRONT)
	for mask in 4:
		front.create_tile(Vector2i(mask, 0))
		var data := front.get_tile_data(Vector2i(mask, 0), 0)
		data.set_custom_data("kind", "counter_front")
		_solid(data, -T / 2.0, -T / 2.0 + FACE * SCALE) # just the face, the floor below it is walkable
	var err := ResourceSaver.save(ts, TILESET_PATH)
	print("wrote ", TILESET_PATH, " (", error_string(err), ")")

func _single(ts: TileSet, id: int, file: String, kind: String, solid: bool) -> void:
	var src := TileSetAtlasSource.new()
	src.texture = load(OUT_DIR + file)
	src.texture_region_size = Vector2i(T, T)
	ts.add_source(src, id)
	src.create_tile(Vector2i.ZERO)
	var data := src.get_tile_data(Vector2i.ZERO, 0)
	data.set_custom_data("kind", kind)
	if solid:
		_solid(data, -T / 2.0, T / 2.0)

## Collision across the whole width of the tile, from `top` to `bottom` (px from its centre).
func _solid(data: TileData, top: float, bottom: float) -> void:
	var h := T / 2.0
	data.add_collision_polygon(0)
	data.set_collision_polygon_points(0, 0, PackedVector2Array([
		Vector2(-h, top), Vector2(h, top), Vector2(h, bottom), Vector2(-h, bottom)]))
