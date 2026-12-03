extends Node2D
## Visual only. The host in main.gd validates all interactions.
var seconds := 0
var used := 0
var maximum := 2
var busy := false

func update_status(cooldown: float, calls: int, limit: int, active: bool) -> void:
	seconds = ceili(cooldown)
	used = calls
	maximum = limit
	busy = active
	queue_redraw()

func _draw() -> void:
	var available := seconds <= 0 and used < maximum and not busy
	var tint := Color("ff6b5b") if available else Color("887b70")
	draw_circle(Vector2.ZERO, 63, Color(1.0, 0.8, 0.5, 0.10))
	draw_arc(Vector2.ZERO, 65.0, 0.0, TAU, 48, Color(1.0, 0.8, 0.5, 0.45), 2.0, true)
	draw_rect(Rect2(-28, -25, 56, 43), Color("38251a"))
	draw_rect(Rect2(-25, -22, 50, 37), Color("e6c69d"))
	draw_circle(Vector2(0, -4), 16, Color("6f2927"))
	draw_circle(Vector2(0, -8), 15, tint)
	draw_circle(Vector2(-5, -13), 4, Color("ffd4b2"))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(-80, -33), "EMERGENCY BELL", HORIZONTAL_ALIGNMENT_CENTER, 160, 15, Color.WHITE)
	var status := "INTERACT  |  %d left" % (maximum - used)
	if used >= maximum:
		status = "NO MEETINGS LEFT"
	elif busy:
		status = "MEETING IN PROGRESS"
	elif seconds > 0:
		status = "READY IN %ds" % seconds
	draw_rect(Rect2(-82, 24, 164, 25), Color("38251a"))
	draw_string(font, Vector2(-82, 42), status, HORIZONTAL_ALIGNMENT_CENTER, 164, 13, Color.WHITE)
