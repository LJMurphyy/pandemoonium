@tool
extends Node2D
## Café string lights along the top of the wall: a wire that dips between hooks, with bulbs
## hanging from it that glow softly out of step. The node is the left end of the wire.

const Palette = preload("res://scripts/map/cafe_palette.gd")

@export var length := 960.0:
	set(value):
		length = value
		queue_redraw()
## Distance between the hooks the wire hangs from, and how far it dips between them.
@export var span := 240.0:
	set(value):
		span = maxf(1.0, value)
		queue_redraw()
@export var sag := 26.0:
	set(value):
		sag = value
		queue_redraw()
@export var bulb_spacing := 40.0:
	set(value):
		bulb_spacing = maxf(4.0, value)
		queue_redraw()
@export var bulb_size := Vector2(10, 12)
@export var bulb_color := Palette.BULB
@export var wire_color := Palette.WIRE
@export var wire_width := 2.0
## Seconds for one glow cycle, and how dim a bulb gets at its lowest (1 = no flicker).
@export var glow_period := 2.4
@export_range(0.0, 1.0) var dimmest := 0.55

func _process(_delta: float) -> void:
	queue_redraw()

## The wire's height at `x` (0 at the hooks, `sag` halfway between them).
func wire_y(x: float) -> float:
	var t := fposmod(x, span) / span
	return 4.0 * sag * t * (1.0 - t)

func _draw() -> void:
	var points := PackedVector2Array()
	var x := 0.0
	while x <= length:
		points.append(Vector2(x, wire_y(x)))
		x += 6.0
	draw_polyline(points, wire_color, wire_width, true)
	var t := Time.get_ticks_msec() / 1000.0
	var i := 0
	var bx := bulb_spacing / 2.0
	while bx < length:
		var phase := fposmod(t / glow_period + i * 0.37 / glow_period, 1.0)
		var glow := lerpf(dimmest, 1.0, 0.5 + 0.5 * cos(phase * TAU))
		var top := Vector2(bx, wire_y(bx))
		var body := Rect2(top - Vector2(bulb_size.x / 2.0, 0), bulb_size)
		draw_circle(body.get_center(), bulb_size.y * 0.75, Color(bulb_color, 0.25 * glow))
		var style := StyleBoxFlat.new()
		style.bg_color = Color(bulb_color, glow)
		style.set_corner_radius_all(int(bulb_size.x / 2.0))
		draw_style_box(style, body)
		bx += bulb_spacing
		i += 1
