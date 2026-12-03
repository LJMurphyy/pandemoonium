extends CharacterBody2D
## Host-authoritative physics player. Network sends normalized direction only.
const WALK_SPEED := 210.0
var player_number := 1
var display_name := ""
var color := Color.WHITE
var direction := Vector2.ZERO
var held_action := false
var held_sabotage := false
var last_action := false
var last_sabotage := false
var carried = null  # an Item (res://scripts/item.gd) or null
var impostor := false
var facing := Vector2.DOWN
var target = null # the station this player's INTERACT goes to; main.gd updates it each frame (targeting.gd)
var buffer_left := 0.0 # seconds a press with no target is still remembered (input buffer)

## Input buffer (like Celeste's jump buffering): main.gd calls this when a press has no target.
func buffer_press(seconds: float) -> void:
	buffer_left = seconds

## Call once per frame. Returns "fire" if a target showed up while the press was remembered,
## "expired" if time ran out with no target, otherwise "". Each press fires or expires once.
func tick_buffer(delta: float, has_target: bool) -> String:
	if buffer_left <= 0.0:
		return ""
	if has_target:
		buffer_left = 0.0
		return "fire"
	buffer_left -= delta
	if buffer_left <= 0.0:
		buffer_left = 0.0
		return "expired"
	return ""

func configure(number: int, is_impostor: bool) -> void:
	player_number = number
	impostor = is_impostor
	var palette := [Color("ffbd69"), Color("72d6ba"), Color("8eafff"), Color("ff8ab0")]
	color = palette[clampi(number - 1, 0, 3)]

func _ready() -> void:
	var shape := CapsuleShape2D.new()
	shape.radius = 7.0
	shape.height = 30.0
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.position = Vector2(0, -10)
	collider.rotation = PI / 2.0
	add_child(collider)
	collision_layer = 1
	collision_mask = 2
	queue_redraw()
	var visual := preload("res://scenes/PlayerVisual.tscn").instantiate()
	visual.scale = Vector2(0.25, 0.25) # tune later
	add_child(visual)
	visual.material.set_shader_parameter("tint", color)

func _physics_process(_delta: float) -> void:
	velocity = direction.limit_length(1.0) * WALK_SPEED
	if direction.length_squared() > 0.02:
		facing = direction.normalized()
	move_and_slide()
	position = position.clamp(Vector2(28, 200), Vector2(932, 700))
	queue_redraw()

func _draw() -> void:
	# Simple animated character with eyes, feet and carried item. Replace with sprites later.
	var bob := sin(Time.get_ticks_msec() / 110.0) * 2.5 if velocity.length() > 3.0 else 0.0
	'''
	draw_circle(Vector2(-9, 17), 7, Color("253343"))
	draw_circle(Vector2(9, 17), 7, Color("253343"))
	draw_circle(Vector2(0, bob), 20, color)
	draw_circle(Vector2(-7, bob - 4), 4, Color.WHITE)
	draw_circle(Vector2(7, bob - 4), 4, Color.WHITE)
	draw_circle(Vector2(-7, bob - 3) + facing * 1.5, 1.7, Color("182c3b"))
	draw_circle(Vector2(7, bob - 3) + facing * 1.5, 1.7, Color("182c3b"))
	'''
	var tag := display_name if not display_name.is_empty() else "P%d" % player_number
	var font := ThemeDB.fallback_font
	var width := minf(160.0, font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x)
	draw_rect(Rect2(-width / 2.0 - 4.0, -44, width + 8.0, 21), Color(0.1, 0.06, 0.04, 0.85))
	draw_string(font, Vector2(-width / 2.0, -28), tag, HORIZONTAL_ALIGNMENT_LEFT, width, 16, Color.WHITE)
	if carried != null:
		draw_circle(Vector2(20, -20), 9, carried.color)
		draw_string(ThemeDB.fallback_font, Vector2(15, -16), carried.label.left(2), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.BLACK)
