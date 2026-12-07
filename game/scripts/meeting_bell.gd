extends Node2D

const BELL_ART = preload("res://assets/sprites/stations/emergency_button.png")
const GroundShadow = preload("res://scripts/map/ground_shadow.gd")

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	
## Visual only. The host in main.gd validates all interactions.
var seconds := 0
var used := 0
var maximum := 2
var busy := false
## A press right now would ring it (main.gd sets it): it glows like a targeted station.
var highlighted := false:
	set(value):
		if value != highlighted:
			highlighted = value
			queue_redraw()
const GLOW := Color(1.0, 0.9, 0.4) # the stations' highlight colour (workstation.gd)

func update_status(cooldown: float, calls: int, limit: int, active: bool) -> void:
	seconds = ceili(cooldown)
	used = calls
	maximum = limit
	busy = active
	queue_redraw()

## Wooden base under the bell (the design's pedestal), sized from the bell art.
const PEDESTAL_WIDTH := 1.4   # x the bell's visible width
const PEDESTAL_DEPTH := 0.35  # height / width of the oval
const PEDESTAL_THICK := 8.0   # px of wood below the top
const PEDESTAL_TOP := Color("9C6440")
const PEDESTAL_SIDE := Color("5E361F")
const PEDESTAL_INK := Color("1A0F0A")
const ART_RECT := preload("res://scripts/map/art_scale.gd").STATION_ART_RECT # drawn like the stations
var _bell_bounds := Rect2()

func _draw() -> void:
	var available := seconds <= 0 and used < maximum and not busy
	if _bell_bounds.size == Vector2.ZERO:
		var img := BELL_ART.get_image()
		var used_px := Rect2(img.get_used_rect()) if img != null else Rect2(Vector2.ZERO, BELL_ART.get_size())
		var k := ART_RECT.size / BELL_ART.get_size()
		_bell_bounds = Rect2(ART_RECT.position + used_px.position * k, used_px.size * k)
	var radii := Vector2(_bell_bounds.size.x * PEDESTAL_WIDTH, _bell_bounds.size.x * PEDESTAL_WIDTH * PEDESTAL_DEPTH) / 2.0
	var top := Vector2(_bell_bounds.get_center().x, _bell_bounds.end.y - radii.y * 0.4)
	GroundShadow.draw_at(self, top + Vector2(0, PEDESTAL_THICK + radii.y * 0.6), radii.x * 2.1)
	if highlighted:
		# soft rings around the base, fading outward
		var centre := top + Vector2(0, PEDESTAL_THICK / 2.0)
		for i in range(5, -1, -1):
			var t := i / 5.0
			var grow := 2.0 + 8.0 * t
			var ring := GroundShadow.ellipse(centre, radii + Vector2(grow, grow * PEDESTAL_DEPTH * 2.0 + PEDESTAL_THICK / 2.0))
			draw_colored_polygon(ring.slice(0, -1), Color(GLOW, 0.16 * (1.0 - t) + 0.02))
	for layer in [[top + Vector2(0, PEDESTAL_THICK), PEDESTAL_SIDE], [top, PEDESTAL_TOP]]:
		var pts := GroundShadow.ellipse(layer[0], radii)
		draw_colored_polygon(pts.slice(0, -1), layer[1])
		draw_polyline(pts, PEDESTAL_INK, 3.0, true)
	# greyed out while the bell can't be used (no text: the colour says it)
	draw_texture_rect(BELL_ART, ART_RECT, false, Color.WHITE if available else Color(0.55, 0.55, 0.55))
