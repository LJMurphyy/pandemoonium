extends CharacterBody2D
#  test stand in for player.gd before movement exists

@export var walk_spd := 210.0
@export var sprint_spd := 400.0

var facing := Vector2.RIGHT
var sprinting := false

func _physics_process(delta: float) -> void:
	var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	sprinting = Input.is_key_pressed(KEY_SHIFT) and dir != Vector2.ZERO
	velocity = dir * (sprint_spd if sprinting else walk_spd)
	if dir != Vector2.ZERO:
		facing = dir
	move_and_slide()

var carried := ""

# null in test scenes without a kitchen, like PlayerVisualTest
@onready var kitchen: Kitchen = get_node_or_null("../Kitchen")

func _ready() -> void:
	if kitchen:
		kitchen.station_finished.connect(_on_station_finished)

# stand in for main.gd's scoring
func _on_station_finished(station: Station, _player) -> void:
	if station.station_name == "Serve":
		print("served a drink! +1")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			_interact()
		elif event.keycode == KEY_Q:
			carried = ""
			print("dropped item")


# uses the closest station whose zone the cow is standing in
func _interact() -> void:
	if kitchen == null:
		return
	var station := kitchen.station_in_reach(self)
	if station == null:
		print("nothing in reach")
		return
	var ok := station.interact(self)
	print("%s: %s, carrying '%s'" % [station.station_name, "ok" if ok else "refused", carried])
