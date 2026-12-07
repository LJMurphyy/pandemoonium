extends RefCounted
## Soft oval shadow on the ground under a station, prop or cow (the design's `.sh`).
## Sized from what it sits under, so nothing needs its own shadow numbers.

const Palette = preload("res://scripts/map/cafe_palette.gd")

## Shadow width as a share of the object's width, and how tall the oval is.
const WIDTH_SHARE := 0.76
const HEIGHT := 12.0
## How far the oval's centre sits above the object's bottom edge.
const LIFT := 3.0

## Shadow under the visible `bounds` of something drawn on `canvas` (local coordinates).
static func draw_under(canvas: CanvasItem, bounds: Rect2, color := Palette.SHADOW) -> void:
	draw_at(canvas, Vector2(bounds.get_center().x, bounds.end.y - LIFT), bounds.size.x * WIDTH_SHARE, color)

static func draw_at(canvas: CanvasItem, center: Vector2, width: float, color := Palette.SHADOW) -> void:
	canvas.draw_set_transform(center, 0.0, Vector2(width / 2.0, HEIGHT / 2.0))
	canvas.draw_circle(Vector2.ZERO, 1.0, color)
	canvas.draw_set_transform(Vector2.ZERO)

## Points around an ellipse, for filled / outlined ovals (draw_colored_polygon, draw_polyline).
static func ellipse(center: Vector2, radii: Vector2, segments := 32) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segments + 1:
		pts.append(center + Vector2.from_angle(TAU * i / segments) * radii)
	return pts
