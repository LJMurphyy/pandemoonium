@tool
extends Node2D
## Potted plant. The node is the bottom centre of the pot.

const Palette = preload("res://scripts/map/cafe_palette.gd")
const SvgArt = preload("res://scripts/map/svg_art.gd")

@export var pot_color := Palette.COHO_RED:
	set(value):
		pot_color = value
		queue_redraw()
@export var leaf_color := Palette.LEAF
@export var leaf_light := Palette.LEAF_LIGHT
@export var outline := Palette.INK_DARK

const SIZE := Vector2(56, 84)

func _draw() -> void:
	var o := SvgArt.hex(outline)
	var svg := ('<svg xmlns="http://www.w3.org/2000/svg" width="56" height="84" viewBox="0 0 56 84">'
		+ '<path d="M28 50 C10 40 4 18 14 6 C22 18 26 30 28 50 Z" fill="%s" stroke="%s" stroke-width="2.5"/>' % [SvgArt.hex(leaf_color), o]
		+ '<path d="M28 50 C46 40 52 18 42 6 C34 18 30 30 28 50 Z" fill="%s" stroke="%s" stroke-width="2.5"/>' % [SvgArt.hex(leaf_light), o]
		+ '<path d="M14 50 H42 L38 80 H18 Z" fill="%s" stroke="%s" stroke-width="2.5" stroke-linejoin="round"/>' % [SvgArt.hex(pot_color), o]
		+ '</svg>')
	SvgArt.draw(self, svg, Vector2(-SIZE.x / 2.0, -SIZE.y + 4.0)) # pot bottom (y 80) on the node
