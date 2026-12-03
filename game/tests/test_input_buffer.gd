extends SceneTree
## Tests for the input buffer in player.gd (buffer_press / tick_buffer).
## Run from the repo root (use the path to your Godot app if `godot` isn't on your PATH):
##   godot --headless --path game -s res://tests/test_input_buffer.gd
## Exits with code 0 if everything passes, 1 if a check fails.
const PlayerScript = preload("res://scripts/player.gd")
const BUFFER := 0.15
const FRAME := 1.0 / 60.0
var passes := 0
var failures := 0

func check(cond: bool, what: String) -> void:
	if cond:
		passes += 1
		print("  ok   ", what)
	else:
		failures += 1
		print("  FAIL ", what)

## Runs frames for `seconds`. has_target(t) says whether a station is in range at time t.
## Returns every non-empty result with the time it happened, e.g. [["fire", 0.1]].
func run(p, seconds: float, has_target: Callable) -> Array:
	var events := []
	var t := 0.0
	while t < seconds:
		var r: String = p.tick_buffer(FRAME, has_target.call(t))
		if r != "":
			events.append([r, t])
		t += FRAME
	return events

func _initialize() -> void:
	var p = PlayerScript.new()
	var never := func(_t): return false

	print("Nothing pressed")
	check(run(p, 1.0, func(_t): return true).is_empty(), "no press -> nothing happens, even next to a station")

	print("Press just before reaching a station")
	p.buffer_press(BUFFER)
	var e := run(p, 1.0, func(t): return t >= 0.1)
	check(e.size() == 1 and e[0][0] == "fire", "station in range 0.1 s after the press -> fires")
	check(e.size() == 1, "fires exactly once")
	check(e.size() == 1 and absf(e[0][1] - 0.1) < FRAME * 1.5, "fires as soon as the station is in range")

	print("Press too early")
	p.buffer_press(BUFFER)
	e = run(p, 1.0, func(t): return t >= 0.3)
	check(e.size() == 1 and e[0][0] == "expired", "station only in range after 0.3 s -> expires, never fires")
	check(e.size() == 1 and absf(e[0][1] - BUFFER) < FRAME * 1.5, "expires after about BUFFER seconds")

	print("Press with nowhere to go")
	p.buffer_press(BUFFER)
	e = run(p, 1.0, never)
	check(e.size() == 1 and e[0][0] == "expired", "no station ever -> expires once (the game shows 'Move closer')")

	print("Pressing again")
	p.buffer_press(BUFFER)
	run(p, 0.1, never)
	p.buffer_press(BUFFER) # second press restarts the timer
	e = run(p, 1.0, func(t): return t >= 0.12)
	check(e.size() == 1 and e[0][0] == "fire", "second press restarts the timer (0.22 s after the first press, still fires)")

	print("Cleared (a meeting or a new round calls clear_presses)")
	p.buffer_press(BUFFER)
	p.clear_presses()
	check(run(p, 1.0, func(_t): return true).is_empty(), "clear_presses() -> remembered press never fires")

	p.free()
	print("\n%d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)
