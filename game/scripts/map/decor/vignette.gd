@tool
extends Node2D
## Warm light in the middle of the café and darker corners, over the map but under the HUD.
## World Y-sorts its children, so this node sits on the bottom edge of the screen (position.y =
## screen height) to be drawn after everything on the map. Tune the look in the Inspector.

const SHADER = preload("res://shaders/vignette.gdshader")

@export var center_color := Color(1.0, 0.84, 0.59, 0.10):
	set(value):
		center_color = value
		_apply()
@export var edge_color := Color(0.157, 0.07, 0.03, 0.38):
	set(value):
		edge_color = value
		_apply()
## Where the light is brightest, as a share of the screen (0.5, 0.45 = middle, a bit high).
@export var light_center := Vector2(0.5, 0.45):
	set(value):
		light_center = value
		_apply()
## How far out (0-1, centre to corner) the light reaches before the corners start to darken.
@export_range(0.0, 1.0) var inner := 0.45:
	set(value):
		inner = value
		_apply()
@export var screen_size := Vector2(960, 720):
	set(value):
		screen_size = value
		queue_redraw()

func _ready() -> void:
	_apply()

func _apply() -> void:
	if material == null:
		material = ShaderMaterial.new()
		material.shader = SHADER
	material.set_shader_parameter("center_color", center_color)
	material.set_shader_parameter("edge_color", edge_color)
	material.set_shader_parameter("center", light_center)
	material.set_shader_parameter("inner", inner)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2(0, -screen_size.y), screen_size), Color.WHITE)
