extends CharacterBody2D
## Host-authoritative physics player. Network sends normalized direction only.
const WALK_SPEED := 210.0
var player_number := 1
var color := Color.WHITE
var direction := Vector2.ZERO
var held_action := false
var held_sabotage := false
var last_action := false
var last_sabotage := false
var carried = null  # an Item (res://scripts/item.gd) or null
var impostor := false
var facing := Vector2.DOWN

func configure(number: int, is_impostor: bool) -> void:
	player_number = number
	impostor = is_impostor
	var palette := [Color("ffbd69"), Color("72d6ba"), Color("8eafff"), Color("ff8ab0")]
	color = palette[clampi(number - 1, 0, 3)]

# save latest input from player's phone
func apply_input(msg: Dictionary) -> void:
	direction = Vector2(float(msg.get("x", 0.0)), float(msg.get("y", 0.0))).limit_length(1.0)
	held_action = msg.get("action", false) == true
	held_sabotage = msg.get("sabotage", false) == true

# true once for each new interact press
func take_action_press() -> bool:
	var pressed := held_action and not last_action
	last_action = held_action
	return pressed

# true once for each new sabotage press
func take_sabotage_press() -> bool:
	var pressed := held_sabotage and not last_sabotage
	last_sabotage = held_sabotage
	return pressed

func _ready() -> void:
	var shape := CircleShape2D.new()
	shape.radius = 19.0
	var collider := CollisionShape2D.new()
	collider.shape = shape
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
	position = position.clamp(Vector2(28, 225), Vector2(930, 635))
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
	draw_string(ThemeDB.fallback_font, Vector2(-12, -27), "P%d" % player_number, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	if carried != null:
		draw_circle(Vector2(20, -20), 9, carried.color)
		draw_string(ThemeDB.fallback_font, Vector2(15, -16), carried.label.left(2), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.BLACK)
