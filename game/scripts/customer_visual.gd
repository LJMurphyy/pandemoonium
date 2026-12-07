extends "res://scripts/player_visual.gd"
## The customer cow's sprite: the normal idle/walk animations (player_visual.gd) plus the
## emotion faces. customer.gd sets `emotion`; this only picks what to draw.
##   SAD:   crying face, 6 frames looping at 10 fps, on whatever pose the cow is in
##          (standing, or the walk cycle) so the tears keep flowing while they walk.
##   ANGRY: angry face, one frame per pose, using the normal walk cycle.
## Art: assets/sprites/customer/sad/ and angry/. Each frame has a _mask next to it, and
## _update_mask() (player_visual.gd) finds it by name, so the per-customer tint still works.

enum Emotion { NONE, SAD, ANGRY } # same order as customer.gd's Emotion

const SAD_DIR := "res://assets/sprites/customer/sad/"
const ANGRY_DIR := "res://assets/sprites/customer/angry/"
const SAD_FRAMES := 6
const SAD_FPS := 10.0
## The walk cycle in CustomerVisual.tscn: walk_1, idle, walk_3, idle at 6 fps.
const WALK_POSES := ["walk_1", "idle", "walk_3", "idle"]
const WALK_FPS := 6.0

var emotion := Emotion.NONE
var _sad_time := 0.0
var _walk_time := 0.0

func _ready() -> void:
	_add_emotion_animations()
	super()

## Adds sad_idle / sad_walk_1 / sad_walk_3 (6 frames each) and angry_idle / angry_walk to
## the cow's SpriteFrames. Every customer shares that resource, so this only runs once.
func _add_emotion_animations() -> void:
	var frames := sprite_frames
	if frames == null or frames.has_animation(&"angry_walk"):
		return
	for pose in ["idle", "walk_1", "walk_3"]:
		var sad := StringName("sad_" + pose)
		frames.add_animation(sad)
		frames.set_animation_loop(sad, true)
		frames.set_animation_speed(sad, SAD_FPS)
		for i in SAD_FRAMES:
			frames.add_frame(sad, load(SAD_DIR + "npc_%s_sad_%d.png" % [pose, i]))
	frames.add_animation(&"angry_idle")
	frames.add_frame(&"angry_idle", load(ANGRY_DIR + "npc_idle_angry.png"))
	frames.add_animation(&"angry_walk")
	frames.set_animation_loop(&"angry_walk", true)
	frames.set_animation_speed(&"angry_walk", WALK_FPS)
	for pose in WALK_POSES:
		frames.add_frame(&"angry_walk", load(ANGRY_DIR + "npc_%s_angry.png" % pose))

func _process(delta: float) -> void:
	_sad_time += delta
	if debug_moving:
		_walk_time += delta
	super(delta)

func _update_animation(moving: bool, sprinting: bool, speed: float) -> void:
	match emotion:
		Emotion.ANGRY:
			var anim := &"angry_walk" if moving else &"angry_idle"
			if animation != anim or not is_playing():
				play(anim)
			speed_scale = clampf(speed / walk_anim_speed, 0.4, 1.5) if moving else 1.0
		Emotion.SAD:
			# Two clocks: the pose follows the walk cycle, the tears follow the crying loop.
			var pose: String = WALK_POSES[int(_walk_time * WALK_FPS) % WALK_POSES.size()] if moving else "idle"
			var anim := StringName("sad_" + pose)
			if is_playing():
				stop()
			if animation != anim:
				animation = anim
			var f := int(_sad_time * SAD_FPS) % SAD_FRAMES
			if frame != f:
				frame = f
			speed_scale = 1.0
		_:
			super(moving, sprinting, speed)
