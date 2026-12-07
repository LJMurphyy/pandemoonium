@tool
extends Node2D
## Rug under the register line. It stretches between two markers (the first and last spot in
## line, World/Customers/CowSlot1 and CowSlot5), so moving the line moves the mat.

const Palette = preload("res://scripts/map/cafe_palette.gd")

@export var from_marker: NodePath:
	set(value):
		from_marker = value
		queue_redraw()
@export var to_marker: NodePath:
	set(value):
		to_marker = value
		queue_redraw()
## How far the mat reaches past the outer cows, and how far above / below their feet.
@export var reach_x := 36.0
@export var above := 50.0
@export var below := 12.0
@export var color := Palette.MAT
@export var edge_color := Palette.MAT_EDGE
@export var edge_width := 4.0
@export var dash := 10.0
@export_range(0.0, 1.0) var opacity := 0.9

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		queue_redraw() # follow the markers while they're dragged

func mat_rect() -> Rect2:
	var a := get_node_or_null(from_marker) as Node2D
	var b := get_node_or_null(to_marker) as Node2D
	if a == null or b == null:
		return Rect2()
	var p := to_local(a.global_position)
	var q := to_local(b.global_position)
	var left := minf(p.x, q.x) - reach_x
	var right := maxf(p.x, q.x) + reach_x
	var feet := maxf(p.y, q.y)
	return Rect2(left, feet - above, right - left, above + below)

func _draw() -> void:
	var r := mat_rect()
	if r.size == Vector2.ZERO:
		return
	var radius := r.size.y / 2.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(color, opacity)
	fill.set_corner_radius_all(int(radius))
	draw_style_box(fill, r)
	# dashed edge: straight runs top and bottom, half circles at the ends
	var inset := r.grow(-edge_width / 2.0)
	var rr := inset.size.y / 2.0
	var path := PackedVector2Array()
	var left_c := Vector2(inset.position.x + rr, inset.get_center().y)
	var right_c := Vector2(inset.end.x - rr, inset.get_center().y)
	for i in 25:
		path.append(right_c + Vector2.from_angle(-PI / 2.0 + PI * i / 24.0) * rr)
	for i in 25:
		path.append(left_c + Vector2.from_angle(PI / 2.0 + PI * i / 24.0) * rr)
	path.append(path[0])
	var c := Color(edge_color, opacity)
	var carry := 0.0
	var on := true
	for i in path.size() - 1:
		var a := path[i]
		var b := path[i + 1]
		var seg := a.distance_to(b)
		var t := 0.0
		while t < seg:
			var step := minf(dash - carry, seg - t)
			if on:
				draw_line(a.lerp(b, t / seg), a.lerp(b, (t + step) / seg), c, edge_width)
			t += step
			carry += step
			if carry >= dash:
				carry = 0.0
				on = not on
