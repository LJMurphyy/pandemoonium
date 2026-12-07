@tool
extends Node2D
## Pill-shaped sign ("the CoHo"). Sizes itself to the text. The node is the sign's centre.

const Palette = preload("res://scripts/map/cafe_palette.gd")
const FONT = preload("res://assets/fonts/LilitaOne-Regular.ttf")

@export var text := "the CoHo":
	set(value):
		text = value
		queue_redraw()
@export var font_size := 28:
	set(value):
		font_size = value
		queue_redraw()
@export var height := 52.0
@export var padding_x := 18.0
@export var border := 4
@export var drop := 5.0 # shadow under the sign
@export var color := Palette.COHO_RED
@export var text_color := Palette.CREAM

func _draw() -> void:
	var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + padding_x * 2.0 + border * 2.0
	var r := Rect2(-w / 2.0, -height / 2.0, w, height)
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = text_color
	style.set_border_width_all(border)
	style.set_corner_radius_all(int(height / 2.0))
	style.shadow_color = Color(0, 0, 0, 0.25)
	style.shadow_offset = Vector2(0, drop)
	draw_style_box(style, r)
	var ascent := FONT.get_ascent(font_size)
	var descent := FONT.get_descent(font_size)
	draw_string(FONT, Vector2(r.position.x + border + padding_x, (ascent - descent) / 2.0), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, text_color)
