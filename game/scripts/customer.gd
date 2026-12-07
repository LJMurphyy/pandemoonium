extends Node2D
## One café customer (#27). CustomerManager tells it where to go; this script walks there,
## counts down patience while it waits for its drink, and shows how it feels (crying when
## patience runs low, angry when it gives up; see emotion_now()).
## PICKUP: their drink is on the Serve counter and they're walking over to take it
## (patience no longer counts down).
## Uses Logan's cow sprite (CustomerVisual.tscn), recolored per customer.
enum State { IN_LINE, ORDERING, WAITING, LEAVING, PICKUP }
const WALK_SPEED := 130.0
const GroundShadow = preload("res://scripts/map/ground_shadow.gd")
## How they feel (SAD is when they start crying, see CRY_BELOW).
enum Mood { HAPPY, OK, SAD }
const MOOD_OK_BELOW := 0.6 # OK once less than 60% of their patience is left...
const MOOD_SAD_BELOW := 0.3 # ...SAD below 30%
const VISUAL_SCENE := preload("res://scenes/CustomerVisual.tscn")
const ArtScale = preload("res://scripts/map/art_scale.gd")
const SPRITE_SCALE := ArtScale.CUSTOMER
## Emotions (art in assets/sprites/customer/): the face on the cow plus a bubble above its head.
## Each cow has a personality (`temperament`, picked at random by customer_manager.gd when it
## arrives): a crier (SAD) or a hothead (ANGRY). When its patience runs low it shows that
## emotion, and keeps it when it gives up and walks out. The rule is in emotion_now().
enum Emotion { NONE, SAD, ANGRY } # same order as customer_visual.gd's Emotion
const CRY_BELOW := MOOD_SAD_BELOW # start crying with less than 30% patience left
const EMOTE_SHEETS := {
	Emotion.SAD: "res://assets/sprites/customer/emotes/emote_sad_sheet.png",
	Emotion.ANGRY: "res://assets/sprites/customer/emotes/emote_angry_sheet.png",
}
const EMOTE_FRAME := 160 # each sheet: 8 frames of 160x160, left to right
const EMOTE_POP := [0, 4] # frames 0-4 pop the bubble in, once...
const EMOTE_LOOP := [5, 7] # ...then 5-7 loop
const EMOTE_POP_FPS := 14.0
const EMOTE_LOOP_FPS := 6.0
const EMOTE_SCALE := SPRITE_SCALE * 1.25 # bubble about 40 px wide over a 30 px wide cow
## Top of the cow's head (horn tips) on its 320 px frame, and how the sprite is placed
## (CustomerVisual.tscn: centered, offset (0, -128)). Used to put the bubble's tail tip on it.
const HEAD_TOP_PX := 41.0
const FRAME_PX := 320.0
const VISUAL_OFFSET_Y := -128.0
const EMOTE_GAP := 2.0 # px between the head and the tail tip
static var _emote_frames: SpriteFrames = null # built once from the sheets, shared by every customer
var emotion := Emotion.NONE
var temperament := Emotion.SAD # SAD or ANGRY: what this cow shows when it's upset
var emote: AnimatedSprite2D = null
var state := State.IN_LINE
var recipe := ""
var patience_total := 1.0
var patience_left := 1.0
## How patient this customer is (about 1.0, smaller late in the shift). OrderManager multiplies the
## drink's order time by it when they order, and sets patience_total/left from that.
var patience_scale := 1.0
var happy := true
var color := Color.WHITE
var path: Array[Vector2] = []
var carrying = null # the drink (item.gd) once they've taken it from the Serve counter
var visual: AnimatedSprite2D = null

func _ready() -> void:
	visual = VISUAL_SCENE.instantiate()
	visual.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	visual.debug_override = true # customers aren't physics bodies, so tell the sprite when to walk
	visual.debug_facing = Vector2.LEFT # they walk in from the right
	visual.show_behind_parent = true # so the cup drawn in _draw() appears on top of the cow
	add_child(visual)
	visual.material.set_shader_parameter("tint", color)
	emote = AnimatedSprite2D.new()
	emote.sprite_frames = _get_emote_frames()
	emote.scale = Vector2(EMOTE_SCALE, EMOTE_SCALE)
	emote.offset = Vector2(0, -EMOTE_FRAME / 2.0) # tail tip (bottom centre of the frame) sits on `position`
	emote.position = emote_anchor()
	emote.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	emote.z_index = 1 # bubbles show over the cow next in line
	emote.visible = false
	emote.animation_finished.connect(_on_emote_popped)
	add_child(emote)
	_show_emotion()

func setup(start: Vector2, wanted: String, patience: float, tint: Color) -> void:
	position = start
	recipe = wanted
	patience_total = maxf(0.1, patience)
	patience_left = patience_total
	color = tint

## Walk through these points in order (replaces any walk in progress).
func walk_to(points: Array) -> void:
	path.clear()
	for p in points:
		path.append(p)

func is_walking() -> bool:
	return not path.is_empty()

## Walk away (the manager gives a path off-screen; by default they just step back) and
## disappear once they get there. Frees itself when done.
func leave(was_happy: bool, points: Array = []) -> void:
	state = State.LEAVING
	happy = was_happy
	walk_to(points if not points.is_empty() else [position + Vector2(0, 45)])

## Called by CustomerManager every frame (or by tests with fake time).
func tick(delta: float) -> void:
	if visual != null:
		visual.debug_moving = is_walking()
		if is_walking() and absf(path[0].x - position.x) > 1.0:
			visual.debug_facing = Vector2(path[0].x - position.x, 0.0)
	var step := WALK_SPEED * delta
	while step > 0.0 and not path.is_empty():
		var gap := position.distance_to(path[0])
		if gap <= step:
			position = path.pop_front()
			step -= gap
		else:
			position = position.move_toward(path[0], step)
			step = 0.0
	if state == State.WAITING:
		patience_left = maxf(0.0, patience_left - delta)
	elif state == State.LEAVING and path.is_empty():
		queue_free() # walked off the screen
	set_emotion(emotion_now())
	queue_redraw()

## How they feel: happy until their patience drops, sad when leaving without a drink.
func mood() -> int:
	if state == State.LEAVING:
		return Mood.HAPPY if happy else Mood.SAD
	if state != State.WAITING:
		return Mood.HAPPY
	var f := patience_left / patience_total
	if f < MOOD_SAD_BELOW:
		return Mood.SAD
	if f < MOOD_OK_BELOW:
		return Mood.OK
	return Mood.HAPPY

## THE RULE (change it here): which emotion this customer shows right now.
func emotion_now() -> int:
	if state == State.LEAVING:
		return Emotion.NONE if happy else temperament # gave up: walks out still upset
	if state == State.WAITING and patience_left / patience_total < CRY_BELOW:
		return temperament # running out of patience: there's still time to serve them
	return Emotion.NONE # in line, ordering, happy, or walking to get their drink

func set_emotion(value: int) -> void:
	if value == emotion:
		return
	emotion = value
	_show_emotion()

## Where the bubble's tail tip goes: just above the top of the head.
func emote_anchor() -> Vector2:
	return Vector2(0, (HEAD_TOP_PX - FRAME_PX / 2.0 + VISUAL_OFFSET_Y) * SPRITE_SCALE - EMOTE_GAP)

## Face on the cow + bubble above it: the bubble pops in (frames 0-4) and then loops 5-7.
func _show_emotion() -> void:
	if visual != null and "emotion" in visual:
		visual.emotion = emotion
	if emote == null:
		return
	if emotion == Emotion.NONE:
		emote.visible = false
		emote.stop()
		return
	emote.visible = true
	emote.play(_emote_name(emotion, "pop"))

func _on_emote_popped() -> void:
	if emotion != Emotion.NONE:
		emote.play(_emote_name(emotion, "loop"))

static func _emote_name(e: int, part: String) -> StringName:
	return StringName(("sad_" if e == Emotion.SAD else "angry_") + part)

## sad_pop, sad_loop, angry_pop, angry_loop, cut out of the emote sheets.
static func _get_emote_frames() -> SpriteFrames:
	if _emote_frames != null:
		return _emote_frames
	_emote_frames = SpriteFrames.new()
	_emote_frames.remove_animation(&"default")
	for e in EMOTE_SHEETS:
		var sheet: Texture2D = load(EMOTE_SHEETS[e])
		for part in ["pop", "loop"]:
			var anim := _emote_name(e, part)
			var span: Array = EMOTE_POP if part == "pop" else EMOTE_LOOP
			_emote_frames.add_animation(anim)
			_emote_frames.set_animation_loop(anim, part == "loop")
			_emote_frames.set_animation_speed(anim, EMOTE_POP_FPS if part == "pop" else EMOTE_LOOP_FPS)
			for i in range(span[0], span[1] + 1):
				var cut := AtlasTexture.new()
				cut.atlas = sheet
				cut.region = Rect2(i * EMOTE_FRAME, 0, EMOTE_FRAME, EMOTE_FRAME)
				_emote_frames.add_frame(anim, cut)
	return _emote_frames

## Oval shadow under the cow's feet (CustomerVisual, a child, draws on top of it).
const SHADOW_WIDTH := 170.0 * SPRITE_SCALE # 170 px of the 320 px artboard

func _draw() -> void:
	GroundShadow.draw_at(self, Vector2.ZERO, SHADOW_WIDTH)
	if carrying != null:
		# the cup they just took off the Serve counter, held in front of them
		carrying.draw_at(self, Vector2(0, 2), 16.0)
