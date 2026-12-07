extends Node2D

const BELL_ART = preload("res://assets/sprites/stations/emergency_button.png")

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	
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
	# var tint := Color("ff6b5b") if available else Color("887b70")
	if available:
		draw_circle(Vector2.ZERO, 32, Color(1.0, 0.8, 0.5, 0.08))
		draw_arc(Vector2.ZERO, 32.0, 0.0, TAU, 32, Color(1.0, 0.8, 0.5, 0.45), 2.0, true)
	# greyed out while the bell can't be used
	draw_texture_rect(BELL_ART, Rect2(-24, -48, 48, 72), false, Color.WHITE if available else Color(0.55, 0.55, 0.55))
	# No text: the bell is greyed out while it can't be rung.
