extends SceneTree
# tests for button presses in player.gd
# test setup based on test_customers.gd
# exits with code 0 if everything passes, 1 if a check fails, 2 if it timed out
var passes := 0
var failures := 0

func check(cond: bool, what: String) -> void:
	if cond:
		passes += 1
		print("  ok   ", what)
	else:
		failures += 1
		print("  FAIL ", what)

# safety net, quit even if a script error stops the tests, or Godot runs forever
func _process(_delta: float) -> bool:
	if Time.get_ticks_msec() > 10000:
		print("TIMED OUT (a script error probably stopped the tests; see above)")
		quit(2)
	return false

func _initialize() -> void:
	_run.call_deferred()

func make():
	return load("res://scripts/player.gd").new()

# one message from the phone
# take_*_press() stands in for the once-per-frame check
# messages sent between two takes arrive in the same frame
func send(p, action: bool, sabotage := false) -> void:
	p.apply_input({"type": "input", "x": 0.0, "y": 0.0, "action": action, "sabotage": sabotage})

func _run() -> void:
	print("Quick taps (down and up in the same frame)")
	var p = make()
	send(p, true)
	send(p, false)
	check(p.take_action_press(), "a quick INTERACT tap is recorded")
	check(not p.take_action_press(), "the tap is only counted once")
	p.free()

	p = make()
	send(p, false, true)
	send(p, false, false)
	check(p.take_sabotage_press(), "a quick SABOTAGE tap is recorded")
	check(not p.take_sabotage_press(), "the SABOTAGE tap is only counted once")
	p.free()

	p = make()
	for i in 2:
		send(p, true)
		send(p, false)
	check(p.take_action_press(), "two taps in one frame are recorded")
	check(not p.take_action_press(), "two taps in one frame count as one press")
	p.free()

	print("Holding and pressing again")
	p = make()
	check(not p.take_action_press() and not p.take_sabotage_press(), "a new player has no presses")
	send(p, true)
	check(p.take_action_press(), "pressing down counts right away, before letting go")
	send(p, true) # the phone resends its state every 100 ms
	check(not p.take_action_press(), "holding the button doesn't count again")
	send(p, false)
	check(not p.take_action_press(), "letting go doesn't count as a press")
	send(p, true)
	check(p.take_action_press(), "pressing again in a later frame counts")
	send(p, false)
	send(p, true)
	check(p.take_action_press(), "letting go and pressing again in one frame counts")
	p.free()

	print("Separate buttons")
	p = make()
	send(p, true)
	check(p.take_action_press() and not p.take_sabotage_press(), "INTERACT doesn't trigger SABOTAGE")
	p.free()

	p = make()
	send(p, false, true)
	check(p.take_sabotage_press() and not p.take_action_press(), "SABOTAGE doesn't trigger INTERACT")
	p.free()

	p = make()
	send(p, true, true)
	check(p.take_action_press() and p.take_sabotage_press(), "both buttons can be pressed at once")
	p.free()

	print("Movement and missing values")
	p = make()
	p.apply_input({"x": 3.0, "y": 4.0, "action": false})
	check(p.direction.is_equal_approx(Vector2(0.6, 0.8)), "joystick input is limited to a length of 1")
	p.apply_input({"x": 0.25, "y": 0.0, "action": true})
	check(p.direction.is_equal_approx(Vector2(0.25, 0.0)), "a partial tilt stays the same while pressing")
	p.free()

	p = make()
	p.apply_input({})
	check(p.direction == Vector2.ZERO and not p.take_action_press() and not p.take_sabotage_press(), "an empty message does nothing")
	p.free()

	print("Starting a round")
	p = make()
	send(p, true, true)
	p.clear_presses()
	check(not p.take_action_press() and not p.take_sabotage_press(), "clear_presses() forgets presses nobody used")
	send(p, true, true)
	check(not p.take_action_press() and not p.take_sabotage_press(), "buttons still held after clearing don't count as new presses")
	send(p, false, false)
	send(p, true, true)
	check(p.take_action_press() and p.take_sabotage_press(), "new presses after clearing still count")
	p.free()

	print("\n%d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)
