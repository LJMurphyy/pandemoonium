extends SceneTree
## Tests for points, stars and the end-of-shift win rule.
## Run from the repo root (use the path to your Godot app if `godot` isn't on your PATH):
##   godot --headless --path game -s res://tests/test_points.gd
## Exits with code 0 if everything passes, 1 if a check fails, 2 if it timed out.
const OrderManager = preload("res://scripts/order_manager.gd")
var passes := 0
var failures := 0

func check(cond: bool, what: String) -> void:
	if cond:
		passes += 1
		print("  ok   ", what)
	else:
		failures += 1
		print("  FAIL ", what)

class FakeRecipe:
	extends Resource
	var display_name := ""
	func _init(n: String) -> void:
		display_name = n

func _process(_delta: float) -> bool:
	if Time.get_ticks_msec() > 60000:
		print("TIMED OUT (a script error probably stopped the tests; see above)")
		quit(2)
	return false

func _initialize() -> void:
	print("Points")
	var om = OrderManager.new()
	root.add_child(om)
	om.start_shift(60.0)
	check(om.points == 0, "a shift starts at 0 points")
	om.add_order("Latte", 30.0)
	om.add_order("Latte", 30.0)
	check(not om.serve_order(FakeRecipe.new("Latte")).is_empty() and om.points == 10, "serving an ordered drink: +10")
	check(om.serve_order(FakeRecipe.new("Mocha")).is_empty() and om.points == 10, "a drink nobody ordered: no change")
	om._process(31.0)
	check(om.points == 0 and om.orders.is_empty(), "an order that runs out of patience: -10")
	om.add_order("Latte", 5.0)
	om._process(6.0)
	check(om.points == -10, "points can go below 0")
	check(om.running, "running out of points does NOT end the shift")

	print("Stars")
	for case in [[-10, 0], [49, 0], [50, 1], [149, 1], [150, 2], [249, 2], [250, 3], [400, 3]]:
		check(OrderManager.stars_for(case[0]) == case[1], "%d points -> %d stars" % case)

	print("Shift ends on the timer")
	var ended := [false]
	om.shift_ended.connect(func(): ended[0] = true)
	om._process(100.0)
	check(ended[0] and not om.running, "time up ends the shift")
	om.queue_free()

	print("Win rule (Main.tscn)")
	var main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for i in 3:
		main._spawn_player("p%d" % (i + 1), i + 1)
		main.connected_players["p%d" % (i + 1)] = i + 1
	main._start_round()
	var imp_id := ""
	for id in main.characters:
		if main.characters[id].impostor:
			imp_id = id
	var barista_id: String = main.characters.keys().filter(func(id): return id != imp_id)[0]
	check(not main.impostor_caught, "nobody is caught at the start")
	# Vote the impostor out.
	main.bell_cooldown = 0.0
	main.characters[barista_id].position = main.bell_position + Vector2(0, 57)
	main._call_meeting(barista_id)
	for id in main.meeting_voters:
		main._cast_vote(id, imp_id, main.meeting_id)
	if main.meeting_state == "voting":
		main._resolve_meeting()
	check(main.impostor_caught, "voting the impostor out is remembered")
	check(not "impostor" in main.meeting_result.to_lower() and not "caught" in main.meeting_result.to_lower(), "the meeting result doesn't say it was the impostor: \"%s\"" % main.meeting_result)
	main.meeting_left = 0.0
	await process_frame
	check(main.phase == "playing" and main.meeting_state == "idle", "the round keeps going after the meeting")
	main.order_manager.time_left = 0.0
	await process_frame
	await process_frame
	check(main.phase == "finished" and main.victory.visible, "time up shows the results screen")
	check(not main.victory.get_meta("impostor_won", true), "impostor was voted out -> Baristas Win")
	check(main.victory.get_meta("cards", 0) == 3, "the voted-out impostor still gets a card (3 cards)")

	main._back_to_lobby()
	main._reset_round()
	for i in 2:
		main._spawn_player("q%d" % (i + 1), i + 1)
		main.connected_players["q%d" % (i + 1)] = i + 1
	main._start_round()
	main.order_manager.time_left = 0.0
	await process_frame
	await process_frame
	check(main.victory.get_meta("impostor_won", false), "impostor never voted out -> Impostor Wins")

	print("%d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)
