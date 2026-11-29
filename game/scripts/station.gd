class_name Station
extends Node2D
# base for every work station, each is an inherited scene that changes art and settings

signal state_changed(new_state: State)
signal finished(station: Station, player)

enum State {IDLE, WORKING, PAUSED, DONE}

@export var station_name := "Station"
@export var accepts := ""            # item needed to start
@export var produces := "drink"      # item the player collects when it's done
@export var work_time := 3.0         # seconds of work
@export var needs_operator := false  # true = pauses when the player who started it walks away

var state := State.IDLE
var progress := 0.0                  # 0 to 1, kept on the station so anyone can finish it
var _operator: Node2D = null
var _wobble_time := 0.0

@onready var art: AnimatedSprite2D = $Art
@onready var bar: ProgressBar = $ProgressBar
@onready var zone: Area2D = $InteractZone

func _ready() -> void:
	add_to_group("stations")
	zone.body_exited.connect(_on_body_exited)
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.step = 0.0
	_set_state(State.IDLE)

# called by a player who pressed interact while inside the zone
# returns false if the station can't take the action right now
func interact(player) -> bool:
	match state:
		State.IDLE:
			if player.carried != accepts:
				return false
			player.carried = ""
			_operator = player
			progress = 0.0
			if work_time <= 0.0:
				_complete()
			else:
				_set_state(State.WORKING)
			return true
		State.PAUSED:
			_operator = player  # anyone can pick up where it left off
			_set_state(State.WORKING)
			return true
		State.DONE:
			if player.carried != "":
				return false
			player.carried = produces
			reset()
			return true
	return false

func _process(delta: float) -> void:
	if state != State.WORKING:
		return
	progress = minf(progress + delta / work_time, 1.0)
	bar.value = progress
	# little shake so you can see it working, until there's a real animation
	_wobble_time += delta
	art.rotation = sin(_wobble_time * 40.0) * 0.03
	if progress >= 1.0:
		_complete()

# work is finished
# instant stations hand the result over
# stations that make nothing (serve) are ready again
# the rest wait in DONE for someone to collect
func _complete() -> void:
	finished.emit(self, _operator)
	if work_time <= 0.0 or produces.is_empty():
		if _operator != null and _operator.carried == "" and not produces.is_empty():
			_operator.carried = produces
		reset()
	else:
		_set_state(State.DONE)

# back to empty and ready, also used when a new round starts
func reset() -> void:
	progress = 0.0
	_operator = null
	_set_state(State.IDLE)

func _on_body_exited(body: Node2D) -> void:
	if needs_operator and body == _operator and state == State.WORKING:
		_set_state(State.PAUSED)

func _set_state(new_state: State) -> void:
	state = new_state
	bar.visible = new_state != State.IDLE
	bar.value = progress
	bar.modulate.a = 0.5 if new_state == State.PAUSED else 1.0
	art.rotation = 0.0
	var anim: String = ["idle", "working", "working", "done"][new_state]
	if art.sprite_frames and art.sprite_frames.has_animation(anim):
		art.play(anim)
	elif art.sprite_frames and art.sprite_frames.has_animation("idle"):
		art.play("idle")
	if new_state == State.PAUSED:
		art.pause()
	state_changed.emit(new_state)
