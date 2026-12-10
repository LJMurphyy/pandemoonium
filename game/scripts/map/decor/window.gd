@tool
extends Node2D
## A window in the back wall looking out on the sky and some trees (the "Gameplay map" design).
## The node is the window's top-left corner. A window running off the edge of the screen has
## no frame on that side (`open_side`), so it reads as carrying on.

const Palette = preload("res://scripts/map/cafe_palette.gd")

enum OpenSide { NONE, LEFT, RIGHT }

@export var size := Vector2(236, 120):
	set(value):
		size = value
		queue_redraw()
@export var open_side: OpenSide = OpenSide.NONE:
	set(value):
		open_side = value
		queue_redraw()
@export var frame_width := 6.0:
	set(value):
		frame_width = value
		queue_redraw()
## Treetops: [centre as a share of the glass (x, y), radius in px, colour].
@export var trees: Array = [
	[Vector2(0.3, 0.8), 26.0, Palette.TREE_LIGHT],
	[Vector2(0.7, 0.7), 30.0, Palette.TREE_DARK],
	[Vector2(0.5, 1.0), 34.0, Palette.TREE_PALE],
]:
	set(value):
		trees = value
		queue_redraw()

func _draw() -> void:
	var f := frame_width
	var glass := Rect2(Vector2(0.0 if open_side == OpenSide.LEFT else f, f),
		size - Vector2((0.0 if open_side == OpenSide.LEFT else f) + (0.0 if open_side == OpenSide.RIGHT else f), 2.0 * f))
	draw_rect(glass, Palette.SKY)
	var pane := PackedVector2Array([glass.position, Vector2(glass.end.x, glass.position.y), glass.end, Vector2(glass.position.x, glass.end.y)])
	for t in trees:
		var centre: Vector2 = glass.position + glass.size * (t[0] as Vector2)
		var circle := PackedVector2Array()
		for i in 40:
			circle.append(centre + Vector2.from_angle(TAU * i / 40.0) * float(t[1]))
		for piece in Geometry2D.intersect_polygons(circle, pane): # only what shows through the glass
			draw_colored_polygon(piece, t[2])
	# the cross between the four panes
	var mid := glass.get_center()
	draw_rect(Rect2(mid.x - f / 2.0, glass.position.y, f, glass.size.y), Palette.WINDOW_FRAME)
	draw_rect(Rect2(glass.position.x, mid.y - f / 2.0, glass.size.x, f), Palette.WINDOW_FRAME)
	# the frame, except on the open side
	draw_rect(Rect2(0, 0, size.x, f), Palette.WINDOW_FRAME)
	draw_rect(Rect2(0, size.y - f, size.x, f), Palette.WINDOW_FRAME)
	if open_side != OpenSide.LEFT:
		draw_rect(Rect2(0, 0, f, size.y), Palette.WINDOW_FRAME)
	if open_side != OpenSide.RIGHT:
		draw_rect(Rect2(size.x - f, 0, f, size.y), Palette.WINDOW_FRAME)
