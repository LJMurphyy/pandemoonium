extends CharacterBody2D
## Host-authoritative physics player. Network sends normalized direction only.
const WALK_SPEED := 210.0
const GroundShadow = preload("res://scripts/map/ground_shadow.gd")
const ArtScale = preload("res://scripts/map/art_scale.gd")
var player_number := 1
var display_name := ""
var color := Color.WHITE
var direction := Vector2.ZERO
var held_action := false
var hold_target = null   # a mixer this player is long-pressing to start (main.gd)
var hold_time := 0.0     # how long they have held it
var hold_rumbling := false # their phone is rumbling because of the hold
var held_sabotage := false
var action_pressed := false    # pressed since the last take_action_press()
var sabotage_pressed := false  # pressed since the last take_sabotage_press()
var carried = null  # an Item (res://scripts/item.gd) or null
var impostor := false
var facing := Vector2.DOWN
## Kept inside this box (main.gd sets it to the walkable floor, world.gd get_play_bounds()).
## A safety net only: the walls and counters stop the player first.
var bounds := Rect2(0, 0, 960, 720)
var target = null # the station this player's INTERACT goes to; main.gd updates it each frame (targeting.gd)
var buffer_left := 0.0 # seconds a press with no target is still remembered (input buffer)
var visual: AnimatedSprite2D # the cow (PlayerVisual)
var carried_sprite: Sprite2D # the carried item, drawn on the cow's 320 x 320 artboard

func configure(number: int, is_impostor: bool) -> void:
	player_number = number
	impostor = is_impostor
	var palette := [Color("ffbd69"), Color("72d6ba"), Color("8eafff"), Color("ff8ab0")]
	color = palette[clampi(number - 1, 0, 3)]

# save the latest input
# presses are recorded here, as each message arrives
# quick tap still counts when "down" and "up" arrive in the same frame
func apply_input(msg: Dictionary) -> void:
	direction = Vector2(float(msg.get("x", 0.0)), float(msg.get("y", 0.0))).limit_length(1.0)
	var action: bool = msg.get("action", false) == true
	var sabotage: bool = msg.get("sabotage", false) == true
	if action and not held_action:
		action_pressed = true
	if sabotage and not held_sabotage:
		sabotage_pressed = true
	held_action = action
	held_sabotage = sabotage

# true if INTERACT was pressed since the last call, several presses count as one
func take_action_press() -> bool:
	var pressed := action_pressed
	action_pressed = false
	return pressed

# true if SABOTAGE was pressed since the last call, several presses count as one
func take_sabotage_press() -> bool:
	var pressed := sabotage_pressed
	sabotage_pressed = false
	return pressed

# forget unused presses, such as from before the round started
func clear_presses() -> void:
	action_pressed = false
	sabotage_pressed = false
	buffer_left = 0.0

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
	visual = preload("res://scenes/PlayerVisual.tscn").instantiate()
	visual.scale = Vector2.ONE * ArtScale.COW
	add_child(visual)
	visual.material.set_shader_parameter("tint", color)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# some item art shares the cow's artboard, so it copies the cow's scale and offset
	# added after the cow, so it draws on top of it
	carried_sprite = Sprite2D.new()
	carried_sprite.scale = visual.scale
	carried_sprite.offset = visual.offset
	add_child(carried_sprite)

# shows the carried item's sprite facing the same way as the cow
# two kinds of item art: 320 x 320 is drawn on the cow's artboard, so it copies the cow
# 192 x 288 is station art (milk, cups, ice), so it's shrunk and held in front of the cow
func _process(_delta: float) -> void:
	var icon: Texture2D = carried.get_icon() if carried != null else null
	carried_sprite.texture = icon
	carried_sprite.flip_h = visual.flip_h
	if icon != null and carried != null and (carried.kind == 1 or carried.id == "steamed_milk"):
		carried_sprite.scale = Vector2.ONE * (28.0 * ArtScale.COW_GROWTH / maxf(icon.get_width(), icon.get_height()))
		carried_sprite.offset = Vector2.ZERO
		carried_sprite.position = Vector2(-17 if visual.flip_h else 17, -12) * ArtScale.COW_GROWTH
	elif icon != null and icon.get_height() == 288:
		carried_sprite.scale = Vector2.ONE * 0.14 * ArtScale.COW_GROWTH
		carried_sprite.offset = Vector2(0, -40) # bottom of the object (y 184 on the artboard) sits on the sprite's origin
		carried_sprite.position = Vector2(-12 if visual.flip_h else 12, -6) * ArtScale.COW_GROWTH
	else:
		carried_sprite.scale = visual.scale
		carried_sprite.offset = visual.offset
		carried_sprite.position = Vector2.ZERO

func _physics_process(_delta: float) -> void:
	velocity = direction.limit_length(1.0) * WALK_SPEED
	if direction.length_squared() > 0.02:
		facing = direction.normalized()
	move_and_slide()
	position = position.clamp(bounds.position, bounds.end)
	queue_redraw()

## Oval shadow under the cow's feet (the cow sprite, a child, draws on top of it).
const SHADOW_WIDTH := 160.0 * ArtScale.COW # 160 px of the 320 px artboard

func _draw() -> void:
	# The cow sprite is PlayerVisual, this draws its shadow, the label and the carried item
	GroundShadow.draw_at(self, Vector2.ZERO, SHADOW_WIDTH)
	var tag := display_name if not display_name.is_empty() else "P%d" % player_number
	var font := ThemeDB.fallback_font
	var width := minf(160.0, font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x)
	draw_rect(Rect2(-width / 2.0 - 4.0, -44, width + 8.0, 21), Color(0.1, 0.06, 0.04, 0.85))
	draw_string(font, Vector2(-width / 2.0, -28), tag, HORIZONTAL_ALIGNMENT_LEFT, width, 16, Color.WHITE)
	if carried != null and carried.get_icon() == null:
		draw_circle(Vector2(20, -20), 9, carried.color)
		draw_string(ThemeDB.fallback_font, Vector2(15, -16), carried.label.left(2), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.BLACK)
