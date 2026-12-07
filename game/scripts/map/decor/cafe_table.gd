@tool
extends Node2D
## Round café table with stools and a mug, for the customer area. The node is the floor point
## under the table's centre, so cows walking past sort in front of or behind it.

const Palette = preload("res://scripts/map/cafe_palette.gd")
const SvgArt = preload("res://scripts/map/svg_art.gd")
const GroundShadow = preload("res://scripts/map/ground_shadow.gd")

@export var top_color := Palette.TABLE_TOP:
	set(value):
		top_color = value
		queue_redraw()
@export var stool_color := Palette.COHO_RED:
	set(value):
		stool_color = value
		queue_redraw()
@export var mug_color := Palette.PLAYER_COLORS[1]:
	set(value):
		mug_color = value
		queue_redraw()
@export var left_stool := true:
	set(value):
		left_stool = value
		queue_redraw()
@export var right_stool := true:
	set(value):
		right_stool = value
		queue_redraw()

# Drawn from the design's table (120 x 110 with its foot at 60, 96).
const SIZE := Vector2(120, 110)
const FOOT := Vector2(60, 96)

func _draw() -> void:
	GroundShadow.draw_at(self, Vector2.ZERO, 88.0)
	var ink := SvgArt.hex(Palette.INK)
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="120" height="110" viewBox="0 0 120 110">'
	svg += '<ellipse cx="60" cy="60" rx="44" ry="18" fill="%s" stroke="%s" stroke-width="3"/>' % [SvgArt.hex(top_color), ink]
	svg += '<rect x="56" y="62" width="8" height="34" fill="%s"/>' % ink
	for stool in [[left_stool, 14], [right_stool, 106]]:
		if stool[0]:
			svg += '<circle cx="%d" cy="88" r="12" fill="%s" stroke="%s" stroke-width="3"/>' % [stool[1], SvgArt.hex(stool_color), ink]
	svg += '<rect x="48" y="44" width="12" height="14" rx="3" fill="%s" stroke="%s" stroke-width="2"/>' % [SvgArt.hex(mug_color), SvgArt.hex(Palette.INK_DARK)]
	svg += '</svg>'
	SvgArt.draw(self, svg, -FOOT)
