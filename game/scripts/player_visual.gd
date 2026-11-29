class_name PlayerVisual
extends AnimatedSprite2D
# pick animation from parent state, never change state here

# speed in px/s which counts as moving
@export var move_threshold := 3.0

@export_group("Debug") # use debug vals instead of parent state when on
@export var debug_override := false
@export var debug_moving := false
@export var debug_sprinting := false
@export var debug_facing := Vector2.RIGHT

## Movement speeds (px/s) the walk and sprint animations look right at.
@export var walk_anim_speed := 210.0
@export var sprint_anim_speed := 400.0

var _body: Node2D

func _ready() -> void:
	_body = get_parent() as Node2D
	play(&"idle")
	frame_changed.connect(_update_mask)
	animation_changed.connect(_update_mask)
	_update_mask()

func _process(_delta: float) -> void:
	var moving := false
	var speed := 0.0
	var sprinting := false
	var facing := Vector2.RIGHT
	
	if debug_override or not (_body is CharacterBody2D):
		moving = debug_moving
		sprinting = debug_sprinting
		facing = debug_facing
		speed = sprint_anim_speed if debug_sprinting else walk_anim_speed
	else:
		var body := _body as CharacterBody2D
		speed = body.velocity.length()
		moving = speed > move_threshold
		sprinting = moving and body.get("sprinting") == true # works before sprinting exists
		var f = body.get("facing")
		if f is Vector2:
			facing = f
	
	_update_animation(moving, sprinting, speed)
	if absf(facing.x) > 0.1: # keep last direction if moving up/down
		flip_h = facing.x < 0.0

func _update_animation(moving: bool, sprinting: bool, speed: float) -> void:
	var anim := &"idle"
	if sprinting:
		anim = &"sprint"
	elif moving:
		anim = &"walk"
	if animation != anim:
		play(anim)

	if anim == &"walk":
		speed_scale = clampf(speed / walk_anim_speed, 0.4, 1.5)
	elif anim == &"sprint":
		speed_scale = clampf(speed / sprint_anim_speed, 0.6, 1.5)
	else:
		speed_scale = 1.0

# gives the recolor shader the mask that matches the frame on screen
# masks sit next to their frames, cow_walk_1.png -> cow_walk_1_mask.png
func _update_mask() -> void:
	var mat := material as ShaderMaterial
	if mat == null or sprite_frames == null:
		return
	var tex := sprite_frames.get_frame_texture(animation, frame)
	if tex == null:
		return
	var path := tex.resource_path.get_basename() + "_mask.png"
	mat.set_shader_parameter("mask", load(path) if ResourceLoader.exists(path) else null)
