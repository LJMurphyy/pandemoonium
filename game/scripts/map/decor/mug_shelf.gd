@tool
extends Node2D
## Wall shelf with a mug for each player colour. The node is the centre of the shelf's top edge.

const Palette = preload("res://scripts/map/cafe_palette.gd")

@export var mug_colors: Array[Color] = Palette.PLAYER_COLORS:
	set(value):
		mug_colors = value
		queue_redraw()
@export var mug_size := Vector2(18, 20)
@export var mug_gap := 12.0
@export var margin := 8.0 # shelf past the outer mugs
@export var shelf_height := 8.0
@export var shelf_color := Palette.WOOD
@export var outline := Palette.INK_DARK

func _draw() -> void:
	var count := mug_colors.size()
	var mugs_w := count * mug_size.x + maxf(0, count - 1) * mug_gap
	var w := mugs_w + margin * 2.0
	var shelf := StyleBoxFlat.new()
	shelf.bg_color = shelf_color
	shelf.set_corner_radius_all(3)
	shelf.shadow_color = Color(0, 0, 0, 0.2)
	shelf.shadow_offset = Vector2(0, 4)
	draw_style_box(shelf, Rect2(-w / 2.0, 0, w, shelf_height))
	for i in count:
		var mug := StyleBoxFlat.new()
		mug.bg_color = mug_colors[i]
		mug.border_color = outline
		mug.set_border_width_all(2)
		mug.set_corner_radius_all(4)
		var x := -mugs_w / 2.0 + i * (mug_size.x + mug_gap)
		draw_style_box(mug, Rect2(x, -mug_size.y, mug_size.x, mug_size.y))
