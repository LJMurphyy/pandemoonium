@tool
extends Node2D
## Chalkboard menu on the wall: a title and the icon of each ingredient in `items`
## (ids from item.gd, art from assets/sprites/items/<id>.png). Sizes itself to fit.
## The node is the board's centre.

const Palette = preload("res://scripts/map/cafe_palette.gd")
const TITLE_FONT = preload("res://assets/fonts/LilitaOne-Regular.ttf")
const ITEM_ART := "res://assets/sprites/items/%s.png"

@export var title := "MENU":
	set(value):
		title = value
		queue_redraw()
@export var items: PackedStringArray = ["coffee", "chai", "matcha", "vanilla"]:
	set(value):
		items = value
		queue_redraw()
@export var title_size := 18
@export var icon_size := 24.0
@export var gap := 10.0
@export var padding := Vector2(14, 10)
@export var frame_width := 6
@export var board_color := Palette.CHALKBOARD
@export var frame_color := Palette.WOOD
@export var chalk_color := Palette.CHALK

## id -> [texture, visible rect]. Kept here: a texture loaded only inside _draw() is freed
## as soon as _draw() returns, and then draws as a white box.
var _icons := {}

func _icon(id: String) -> Texture2D:
	if not _icons.has(id):
		var path := ITEM_ART % id
		if not ResourceLoader.exists(path):
			return null
		var tex: Texture2D = load(path)
		var img := tex.get_image()
		_icons[id] = [tex, Rect2(img.get_used_rect()) if img != null else Rect2(Vector2.ZERO, tex.get_size())]
	return _icons[id][0]

func board_size() -> Vector2:
	var title_w := TITLE_FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
	var w := title_w + items.size() * (icon_size + gap) + padding.x * 2.0 + frame_width * 2.0
	var h := maxf(icon_size, title_size) + padding.y * 2.0 + frame_width * 2.0
	return Vector2(w, h)

func _draw() -> void:
	var s := board_size()
	var r := Rect2(-s / 2.0, s)
	var style := StyleBoxFlat.new()
	style.bg_color = board_color
	style.border_color = frame_color
	style.set_border_width_all(frame_width)
	style.set_corner_radius_all(6)
	draw_style_box(style, r)
	var x := r.position.x + frame_width + padding.x
	var baseline := TITLE_FONT.get_ascent(title_size) / 2.0 - 2.0
	draw_string(TITLE_FONT, Vector2(x, baseline), title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, chalk_color)
	x += TITLE_FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x + gap
	for id in items:
		var tex := _icon(id)
		if tex != null:
			var used: Rect2 = _icons[id][1]
			var k := icon_size / maxf(used.size.x, used.size.y)
			var size := used.size * k
			draw_texture_rect_region(tex, Rect2(Vector2(x + (icon_size - size.x) / 2.0, -size.y / 2.0), size), used)
		x += icon_size + gap
