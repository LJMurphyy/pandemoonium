extends SceneTree
## Tests for targeting.gd (station targeting). Uses made-up station positions, not the real
## map, so these don't break when the map changes.
## Run from the repo root (use the path to your Godot app if `godot` isn't on your PATH):
##   godot --headless --path game -s res://tests/test_targeting.gd
## Exits with code 0 if everything passes, 1 if a check fails.
const Targeting = preload("res://scripts/targeting.gd")
var passes := 0
var failures := 0
var made: Array = []

func check(cond: bool, what: String) -> void:
	if cond:
		passes += 1
		print("  ok   ", what)
	else:
		failures += 1
		print("  FAIL ", what)

## A fake station: just a named Node2D at a position.
func station(label: String, at: Vector2) -> Node2D:
	var n := Node2D.new()
	n.name = label
	n.position = at
	made.append(n)
	return n

func pick(pos: Vector2, facing: Vector2, stations: Array, current = null, preferred := []):
	return Targeting.pick_target(pos, facing, stations, current, preferred)

func _initialize() -> void:
	var here := Vector2.ZERO
	var none := Vector2.ZERO # no facing direction

	print("Ranges")
	check(pick(here, none, []) == null, "no stations -> null")
	var near := station("Near", Vector2(70, 0))
	check(pick(here, none, [near]) == near, "station at 70 px (inside ENTER 80) -> picked")
	var far := station("Far", Vector2(90, 0))
	check(pick(here, none, [far]) == null, "new station at 90 px (outside ENTER) -> not picked")
	check(pick(here, none, [far], far) == far, "current target at 90 px (inside KEEP 100) -> kept")
	var gone := station("Gone", Vector2(105, 0))
	check(pick(here, none, [gone], gone) == null, "current target at 105 px (outside KEEP) -> dropped")

	print("Closest wins when nothing else applies")
	var a := station("A", Vector2(-40, 0))
	var b := station("B", Vector2(60, 0))
	check(pick(here, none, [a, b]) == a, "A at 40, B at 60, no facing -> A")
	check(pick(here, none, [b, a]) == a, "same, list order doesn't matter")

	print("Sticky: no flicker between neighbours")
	var left := station("Left", Vector2(-50, 0))
	var right := station("Right", Vector2(50, 0))
	check(pick(here, none, [left, right], left) == left, "exactly between, current Left -> stays Left")
	check(pick(here, none, [left, right], right) == right, "exactly between, current Right -> stays Right")
	check(pick(Vector2(8, 0), none, [left, right], left) == left, "drifted 8 px toward Right -> still Left")
	var close := station("Close", Vector2(30, 0))
	var old := station("Old", Vector2(-75, 0))
	check(pick(here, none, [old, close], old) == close, "much closer station (30 vs 75) beats sticky current")

	print("Facing")
	var behind := station("Behind", Vector2(-45, 0))
	var ahead := station("Ahead", Vector2(50, 0))
	check(pick(here, Vector2.RIGHT, [behind, ahead]) == ahead, "facing Ahead (50) beats Behind (45)")
	check(pick(here, Vector2.LEFT, [behind, ahead]) == behind, "facing Behind -> Behind")
	check(pick(here, none, [behind, ahead]) == behind, "no facing -> closest (off switch works)")
	check(pick(here, Vector2(5, 0), [behind, ahead]) == ahead, "facing doesn't need to be normalized")
	# Real-map case: pots 48 px apart, closest you can stand is 60 px below.
	var coffee := station("Coffee", Vector2(0, -60))
	var matcha := station("Matcha", Vector2(48, -60))
	check(pick(here, Vector2.RIGHT, [coffee, matcha]) == coffee,
		"under Coffee, facing right toward Matcha -> still Coffee")
	check(pick(Vector2(24, 0), Vector2.RIGHT, [coffee, matcha], coffee) == coffee,
		"halfway between pots, current Coffee -> stays Coffee")

	print("Preferred (e.g. SERVE while holding a drink)")
	var serve := station("Serve", Vector2(60, 0))
	var trash := station("Trash", Vector2(-20, 0))
	check(pick(here, none, [serve, trash], null, [serve]) == serve, "preferred at 60 beats closer Trash at 20")
	check(pick(here, none, [serve, trash], trash, [serve]) == serve, "preferred beats sticky current")
	check(pick(here, none, [serve, trash]) == trash, "not preferred -> normal rules (Trash)")
	var far_serve := station("FarServe", Vector2(90, 0))
	check(pick(here, none, [far_serve, trash], null, [far_serve]) == trash,
		"preferred outside ENTER -> ignored")
	check(pick(here, none, [far_serve, trash], far_serve, [far_serve]) == far_serve,
		"preferred current target inside KEEP -> kept")

	for n in made:
		n.free()
	print("\n%d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)
