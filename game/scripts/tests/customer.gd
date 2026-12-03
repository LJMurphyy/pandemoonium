extends Node2D
## One café customer (#27). CustomerManager tells it where to go; this script walks there,
## counts down patience while it waits for its drink, and shows how it feels.
## Uses Logan's cow sprite (PlayerVisual.tscn), recolored per customer.
enum State { IN_LINE, ORDERING, WAITING, LEAVING }
const WALK_SPEED := 130.0
const FADE_SPEED := 1.6 # leaving customers fade out over about 0.6s
const BUBBLE_FONT_SIZE := 12
const BUBBLE_MAX_WIDTH := 52.0 # keeps neighbours' bubbles from touching
const VISUAL_SCENE := preload("res://scenes/PlayerVisual.tscn")
const SPRITE_SCALE := 0.2 # players are 0.25; a little smaller so two rows of customers fit the bottom strip
const HEAD_Y := -34.0 # bubble sits above the sprite's head
var state := State.IN_LINE
var recipe := ""
var patience_total := 1.0
var patience_left := 1.0
var happy := true
var color := Color.WHITE
var path: Array[Vector2] = []
var visual: AnimatedSprite2D = null
var _was_upset := false

func _ready() -> void:
	visual = VISUAL_SCENE.instantiate()
	visual.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	visual.debug_override = true # customers aren't physics bodies, so tell the sprite when to walk
	visual.debug_facing = Vector2.LEFT # they walk in from the right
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

## Step back out of the way and fade out. Frees itself when done.
func leave(was_happy: bool) -> void:
	state = State.LEAVING
	happy = was_happy
	walk_to([position + Vector2(0, 45)])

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
	elif state == State.LEAVING:
		modulate.a -= FADE_SPEED * delta
		if modulate.a <= 0.0:
			queue_free()
	_update_look()
	queue_redraw()

func _is_upset() -> bool:
	return (state == State.LEAVING and not happy) or (state == State.WAITING and patience_left < patience_total * 0.3)

## Red-tinted and frowning-by-color once impatient (same threshold as before).
func _update_look() -> void:
	var upset := _is_upset()
	if visual != null and upset != _was_upset:
		_was_upset = upset
		visual.material.set_shader_parameter("tint", color.lerp(Color("e06666"), 0.45) if upset else color)

func _draw() -> void:
	if state == State.ORDERING or state == State.WAITING:
		_draw_bubble(Color("1c2636"))

## Speech bubble with what they ordered, with their patience bar along the bottom while they
## wait. One word per line keeps long names ("Vanilla Coffee") narrower than the gap between
## pickup spots, so neighbours' bubbles never cover each other.
func _draw_bubble(ink: Color) -> void:
	var words := recipe.split(" ", false)
	if words.is_empty():
		return
	var font := ThemeDB.fallback_font
	var size := bubble_font_size()
	var w := bubble_width()
	var line := font.get_ascent(size) + 1.0 # tight spacing: names are only a word or two
	var bar := 6.0 if state == State.WAITING else 0.0
	var h := 4.0 + line * words.size() + bar
	var top := HEAD_Y - h # sits just above the head
	draw_rect(Rect2(-w / 2.0, top, w, h), Color.WHITE)
	draw_rect(Rect2(-w / 2.0, top, w, h), ink, false, 1.0)
	for i in words.size():
		draw_string(font, Vector2(-w / 2.0, top + 1.0 + line * (i + 1)), words[i], HORIZONTAL_ALIGNMENT_CENTER, w, size, ink)
	if state == State.WAITING:
		# Patience bar: green when fresh, red when about to give up.
		var f := patience_left / patience_total
		draw_rect(Rect2(-w / 2.0 + 2.0, top + h - 5.0, (w - 4.0) * f, 3.0), Color("e06666").lerp(Color("7bd389"), f))

## Biggest font size (up to BUBBLE_FONT_SIZE) that keeps every word of the order inside BUBBLE_MAX_WIDTH.
func bubble_font_size() -> int:
	var words := recipe.split(" ", false)
	var size := BUBBLE_FONT_SIZE
	while size > 8 and _widest(words, size) + 8.0 > BUBBLE_MAX_WIDTH:
		size -= 1
	return size

## Width of the speech bubble in pixels.
func bubble_width() -> float:
	return _widest(recipe.split(" ", false), bubble_font_size()) + 8.0

func _widest(words: PackedStringArray, size: int) -> float:
	var widest := 0.0
	for word in words:
		widest = maxf(widest, ThemeDB.fallback_font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	return widest
