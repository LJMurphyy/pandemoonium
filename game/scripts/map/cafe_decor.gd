@tool
extends Node2D
## The CoHo look for the back wall, drawn in code (no art files): a glass wall with the garden
## behind it, a skylight strip on top, white pendant lights with little orange globes, a wooden
## menu tower with chalkboards, and a hanging "the CoHo" chalkboard.
## It sits under Visuals/Decor and only covers the wall zone (y 0 to WALL_BOTTOM). To move or
## resize something, change the numbers at the top.

const Palette = preload("res://scripts/map/cafe_palette.gd")

const WALL_BOTTOM := 144.0
const GLASS := Color("cfe8e4")
const GLASS_LOW := Color("e6f3ee")
const MULLION := Color("3a2418")
const LEAF_A := Color("6fa86a")
const LEAF_B := Color("4f8f5c")
const LEAF_C := Color("86bd74")
const WOOD := Color("c48a47")
const WOOD_DARK := Color("8f5f33")
const BOARD := Color("1f2624")
const CHALK := Color("f3efe6")
const PENDANT := Color("fbf8f1")
const GLOBE := Color("ff9b3d")
const INK := Palette.INK

## Pendant lights: x and how far each hangs down from the ceiling.
const PENDANTS := [[470.0, 66.0], [676.0, 52.0], [860.0, 70.0], [250.0, 60.0]]
## Orange globes: x, hang length.
const GLOBES := [[170.0, 34.0], [386.0, 52.0], [584.0, 40.0], [788.0, 50.0], [930.0, 36.0]]

func _draw() -> void:
	_draw_glass_wall()
	_draw_skylight()
	_draw_sill()
	for p in GLOBES:
		_draw_globe(p[0], p[1])
	for p in PENDANTS:
		_draw_pendant(p[0], p[1])
	_draw_menu_tower(Vector2(548, 18))
	_draw_sign(Rect2(704, 22, 112, 44))

## Windows with the garden outside: leafy bushes behind a grid of panes.
func _draw_glass_wall() -> void:
	draw_rect(Rect2(0, 0, 960, WALL_BOTTOM), GLASS)
	draw_rect(Rect2(0, 60, 960, WALL_BOTTOM - 60), GLASS_LOW)
	# bushes: overlapping blobs along the lower half, same every time
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 46:
		var x := rng.randf_range(-10.0, 970.0)
		var y := rng.randf_range(64.0, WALL_BOTTOM - 8.0)
		var r := rng.randf_range(14.0, 30.0)
		var c: Color = [LEAF_A, LEAF_B, LEAF_C][rng.randi() % 3]
		draw_circle(Vector2(x, y), r, c)
	# panes
	for gx in range(0, 961, 80):
		draw_rect(Rect2(gx - 2.5, 0, 5, WALL_BOTTOM), MULLION)
	for gy in [46.0, 94.0]:
		draw_rect(Rect2(0, gy - 2.5, 960, 5), MULLION)
	# glass shine: one soft diagonal sheen per pane column
	for gx in range(0, 960, 160):
		draw_colored_polygon(PackedVector2Array([Vector2(gx + 14, 6), Vector2(gx + 34, 6), Vector2(gx + 8, 44), Vector2(gx - 12, 44)]), Color(1, 1, 1, 0.22))

## Steel-and-glass roof along the top edge.
func _draw_skylight() -> void:
	draw_rect(Rect2(0, 0, 960, 20), Color("e9f2f0"))
	for gx in range(-20, 980, 40):
		draw_line(Vector2(gx, 0), Vector2(gx + 20, 20), Color("a9bcb8"), 2.0)
		draw_line(Vector2(gx + 20, 0), Vector2(gx, 20), Color("a9bcb8"), 2.0)
	draw_rect(Rect2(0, 18, 960, 4), MULLION)

## Wooden rail where the glass meets the counters.
func _draw_sill() -> void:
	draw_rect(Rect2(0, WALL_BOTTOM - 14, 960, 14), WOOD)
	draw_rect(Rect2(0, WALL_BOTTOM - 14, 960, 3), WOOD_DARK)
	draw_rect(Rect2(0, WALL_BOTTOM - 16, 960, 3), INK)

func _draw_pendant(x: float, hang: float) -> void:
	draw_line(Vector2(x, 20), Vector2(x, hang), INK, 2.0)
	var body := Rect2(x - 10, hang, 20, 34)
	draw_rect(body.grow(2), INK)
	draw_rect(body, PENDANT)
	draw_rect(Rect2(x - 10, hang + 26, 20, 8), Color("d9d2c4"))
	draw_rect(Rect2(x - 10, hang, 20, 4), Color("ffffff"))
	draw_circle(Vector2(x, hang + 36), 4.0, Color(1.0, 0.9, 0.6, 0.9))

func _draw_globe(x: float, hang: float) -> void:
	draw_line(Vector2(x, 20), Vector2(x, hang), INK, 1.5)
	draw_circle(Vector2(x, hang + 5), 9.0, Color(GLOBE, 0.22))
	draw_circle(Vector2(x, hang + 5), 5.5, INK)
	draw_circle(Vector2(x, hang + 5), 4.0, GLOBE)

## A chalkboard: dark panel, chalk-white lines for the menu.
func _draw_chalkboard(r: Rect2, lines: int) -> void:
	draw_rect(r.grow(2), INK)
	draw_rect(r, BOARD)
	var step := (r.size.y - 14.0) / maxf(1.0, lines)
	for i in lines:
		var w := r.size.x - 10.0 - (i % 3) * 5.0
		draw_rect(Rect2(r.position.x + 5, r.position.y + 7 + i * step, w, 2), Color(CHALK, 0.75))

## The signature piece: a wooden menu tower with three chalkboards and shelves of cups.
## `at` is its top-left corner; it is 104 wide and stands on the counter at WALL_BOTTOM.
func _draw_menu_tower(at: Vector2) -> void:
	var h := WALL_BOTTOM - at.y
	var body := Rect2(at, Vector2(104, h))
	draw_rect(body.grow(3), INK)
	draw_rect(body, WOOD)
	draw_rect(Rect2(at.x - 5, at.y - 6, 114, 10), WOOD_DARK) # crown
	draw_rect(Rect2(at.x - 5, at.y - 8, 114, 3), INK)
	_draw_chalkboard(Rect2(at.x + 7, at.y + 12, 26, 58), 6)
	_draw_chalkboard(Rect2(at.x + 39, at.y + 12, 26, 58), 7)
	_draw_chalkboard(Rect2(at.x + 71, at.y + 12, 26, 58), 5)
	# shelves with cups
	for sy in [h - 40.0, h - 18.0]:
		draw_rect(Rect2(at.x + 4, at.y + sy, 96, 3), WOOD_DARK)
		for i in 7:
			var cx: float = at.x + 12.0 + i * 13.0
			var c: Color = [Color("fff6e8"), Color("f0a24a"), Color("fff6e8"), Color("7fb7a4")][i % 4]
			draw_rect(Rect2(cx - 4, at.y + sy - 9, 8, 9), c)
			draw_rect(Rect2(cx - 4, at.y + sy - 9, 8, 9), INK, false, 1.0)

## "the CoHo", hanging from two chains.
func _draw_sign(r: Rect2) -> void:
	draw_line(Vector2(r.position.x + 14, 20), Vector2(r.position.x + 14, r.position.y), INK, 2.0)
	draw_line(Vector2(r.end.x - 14, 20), Vector2(r.end.x - 14, r.position.y), INK, 2.0)
	draw_rect(r.grow(3), INK)
	draw_rect(r, BOARD)
	draw_rect(r.grow(-4), Color(CHALK, 0.35), false, 1.5)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(r.position.x, r.position.y + 29), "the CoHo", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, CHALK)
