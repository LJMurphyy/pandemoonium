extends Node2D
## One café customer (#27). CustomerManager tells it where to go; this script walks there,
## counts down patience while it waits for its drink, and turns red when it's running out.
## PICKUP: their drink is on the Serve counter and they're walking over to take it
## (patience no longer counts down).
## Uses Logan's cow sprite (CustomerVisual.tscn), recolored per customer.
enum State { IN_LINE, ORDERING, WAITING, LEAVING, PICKUP }
const WALK_SPEED := 130.0
const GroundShadow = preload("res://scripts/map/ground_shadow.gd")
## How they feel. Only SAD shows for now (the cow turns red); mood faces were tried and
## removed until there's art for them.
enum Mood { HAPPY, OK, SAD }
const MOOD_OK_BELOW := 0.6 # OK once less than 60% of their patience is left...
const MOOD_SAD_BELOW := 0.3 # ...SAD below 30%
const VISUAL_SCENE := preload("res://scenes/CustomerVisual.tscn")
const ArtScale = preload("res://scripts/map/art_scale.gd")
const SPRITE_SCALE := ArtScale.CUSTOMER
var state := State.IN_LINE
var recipe := ""
var patience_total := 1.0
var patience_left := 1.0
var happy := true
var color := Color.WHITE
var path: Array[Vector2] = []
var carrying = null # the drink (item.gd) once they've taken it from the Serve counter
var visual: AnimatedSprite2D = null
var _was_upset := false

func _ready() -> void:
	visual = VISUAL_SCENE.instantiate()
	visual.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	visual.debug_override = true # customers aren't physics bodies, so tell the sprite when to walk
	visual.debug_facing = Vector2.LEFT # they walk in from the right
	visual.show_behind_parent = true # so the cup drawn in _draw() appears on top of the cow
	add_child(visual)
	visual.material.set_shader_parameter("tint", color)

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
	_update_look()
	queue_redraw()

func _is_upset() -> bool:
	return mood() == Mood.SAD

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

## Red-tinted and frowning-by-color once impatient (same threshold as before).
func _update_look() -> void:
	var upset := _is_upset()
	if visual != null and upset != _was_upset:
		_was_upset = upset
		visual.material.set_shader_parameter("tint", color.lerp(Color("e06666"), 0.45) if upset else color)

## Oval shadow under the cow's feet (CustomerVisual, a child, draws on top of it).
const SHADOW_WIDTH := 170.0 * SPRITE_SCALE # 170 px of the 320 px artboard

func _draw() -> void:
	GroundShadow.draw_at(self, Vector2.ZERO, SHADOW_WIDTH)
	if carrying != null:
		# the cup they just took off the Serve counter, held in front of them
		carrying.draw_at(self, Vector2(0, 2), 16.0)
