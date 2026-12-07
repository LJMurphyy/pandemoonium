@tool
extends Node2D
## Little "order up" bell on the counter next to the Serve tray. The node is its bottom centre.

const Palette = preload("res://scripts/map/cafe_palette.gd")
const SvgArt = preload("res://scripts/map/svg_art.gd")

@export var color := Palette.MAT_EDGE:
	set(value):
		color = value
		queue_redraw()

func _draw() -> void:
	var ink := SvgArt.hex(Palette.INK_DARK)
	var svg := ('<svg xmlns="http://www.w3.org/2000/svg" width="34" height="28" viewBox="0 0 34 28">'
		+ '<path d="M4 22 H30" stroke="%s" stroke-width="4" stroke-linecap="round"/>' % ink
		+ '<path d="M7 22 A10 10 0 0 1 27 22" fill="%s" stroke="%s" stroke-width="3"/>' % [SvgArt.hex(color), ink]
		+ '<circle cx="17" cy="8" r="3" fill="%s"/></svg>' % ink)
	SvgArt.draw(self, svg, Vector2(-17, -24))
