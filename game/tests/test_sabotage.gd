extends SceneTree
## Tests for sabotage (impostor): jamming a station instead of taking points directly.
## Run from the repo root (use the path to your Godot app if `godot` isn't on your PATH):
##   godot --headless --path game -s res://tests/test_sabotage.gd
## Exits with code 0 if everything passes, 1 if a check fails, 2 if it timed out.
const Station = preload("res://scripts/workstation.gd")
const ItemScript = preload("res://scripts/item.gd")
const Manager = preload("res://scripts/customer_manager.gd")
var passes := 0
var failures := 0

func check(cond: bool, what: String) -> void:
	if cond:
		passes += 1
		print("  ok   ", what)
	else:
		failures += 1
		print("  FAIL ", what)

## Stands in for main.gd: stations call game.announce() and game.serve_drink().
class FakeGame:
	extends RefCounted
	var said: Array = []
	var served: Array = []
	func announce(msg: String) -> void:
		said.append(msg)
	func serve_drink(_p, drink, _station = null) -> void:
		served.append(drink)

class FakePlayer:
	extends RefCounted
	var player_number := 1
	var carried = null

func _process(_delta: float) -> bool:
	if Time.get_ticks_msec() > 60000:
		print("TIMED OUT (a script error probably stopped the tests; see above)")
		quit(2)
	return false

func _initialize() -> void:
	_run.call_deferred()

func make(kind: int) -> Node2D:
	var st = Station.new()
	st.setup(kind, "TEST", Vector2.ZERO, Vector2(96, 48), Color.WHITE)
	root.add_child(st)
	return st

func run(st, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		st.tick(0.05)
		t += 0.05

func _run() -> void:
	print("Jamming a station")
	var game := FakeGame.new()
	var p := FakePlayer.new()
	var pot = make(Station.Kind.SUPPLY)
	pot.supply_id = "coffee"
	pot.jam(8.0)
	check(pot.is_jammed(), "a sabotaged station is jammed")
	pot.interact(p, game)
	check(p.carried == null, "pressing a jammed station does nothing")
	check(game.said.size() == 1 and "jammed" in game.said[0], "...and says it's jammed")
	run(pot, 7.9)
	check(pot.is_jammed(), "still jammed just before the time is up")
	run(pot, 0.2)
	check(not pot.is_jammed(), "works again after the jam time")
	pot.interact(p, game)
	check(p.carried != null and p.carried.id == "coffee", "...and gives out coffee like normal")
	pot.free()

	print("A jammed mixer pauses, nothing is lost")
	var mixer = make(Station.Kind.MIX)
	var r := Resource.new()
	r.set_script(load("res://scripts/recipe.gd"))
	r.display_name = "Test Latte"
	r.ingredients.assign(["coffee", "steamed_milk"])
	r.work_seconds = 4.0
	mixer.recipes = [r]
	p.carried = ItemScript.from_id("coffee")
	mixer.interact(p, game)
	p.carried = ItemScript.from_id("steamed_milk")
	mixer.interact(p, game)
	check(mixer.state == Station.State.IDLE, "mixer waits for a press, it doesn't start by itself")
	check(mixer.can_start(), "a full recipe is waiting for a long press")
	p.carried = null
	mixer.interact(p, game)
	check(mixer.state == Station.State.IDLE and mixer.contents.size() == 1, "a quick tap takes the last ingredient back out")
	p.carried = ItemScript.from_id("steamed_milk")
	mixer.interact(p, game)
	mixer.begin_mixing()
	check(mixer.state == Station.State.WORKING, "a long press starts the drink")
	run(mixer, 1.0)
	check(is_equal_approx(mixer.work_left, 4.0), "the mixer doesn't move on its own")
	mixer.mix_progress(1.0)
	var left_before: float = mixer.work_left
	check(is_equal_approx(left_before, 3.0), "holding moves it along")
	mixer.mix_progress(0.0)
	check(is_equal_approx(mixer.work_left, left_before), "let go: it pauses where it is")
	mixer.jam(5.0)
	run(mixer, 3.0)
	mixer.mix_progress(1.0) # holding a jammed mixer does nothing
	check(mixer.state == Station.State.WORKING and is_equal_approx(mixer.work_left, left_before), "while jammed, the drink doesn't progress")
	check(mixer.contents.size() == 2, "...and its ingredients stay inside")
	run(mixer, 2.1)
	check(not mixer.is_jammed(), "jam wears off")
	mixer.mix_progress(left_before + 0.1)
	check(mixer.state == Station.State.DONE and mixer.held != null, "the drink finishes where it left off")
	mixer.free()

	print("A jammed Serve counter")
	var serve = make(Station.Kind.SERVE)
	serve.jam(8.0)
	p.carried = ItemScript.drink(r)
	game.served.clear()
	serve.interact(p, game)
	check(p.carried != null and game.served.is_empty(), "can't serve while it's jammed: the player keeps the drink")
	serve.free()
	var m = Manager.new()
	root.add_child(m)
	m.start_shift(180.0)
	m.next_spawn = INF
	m._spawn()
	var t := 0.0
	while m.waiting.is_empty() and t < 15.0:
		m.tick(0.05)
		t += 0.05
	var cow = m.waiting[0]
	var got := []
	m.drink_collected.connect(func(c, _slot): got.append(c))
	m.pickups_paused = true
	m.serve("drink")
	t = 0.0
	while t < 8.0:
		m.tick(0.05)
		t += 0.05
	check(got.is_empty() and not cow.is_walking() and cow.state == cow.State.PICKUP, "customers wait at a jammed counter instead of taking their drink")
	m.pickups_paused = false
	m.tick(0.05)
	check(got == [cow], "...and take it once it works again")
	m.free()

	print("Sabotage in the real game (Main.tscn)")
	var main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._start_solo()
	main._start_round() # solo opens on the tutorial now (#64); skip straight to the round
	await process_frame
	var imp = main.characters.values()[0]
	check(imp.impostor, "the solo player is the impostor")
	var target = main.stations.filter(func(st): return st.kind == Station.Kind.MIX)[0]
	imp.target = target
	var points_before: int = main.order_manager.points
	var msg_before: String = main.event_message
	main._sabotage("solo", imp)
	check(target.is_jammed(), "sabotage jams the targeted station")
	check(is_equal_approx(target.jam_left, main.JAM_SECONDS), "...for JAM_SECONDS (%.0fs)" % main.JAM_SECONDS)
	check(main.order_manager.points == points_before, "points are NOT changed directly")
	check(main.event_message == msg_before, "no announcement: the red station is the only clue")
	check(is_equal_approx(main.sabotage_cooldown, main.SABOTAGE_COOLDOWN) and main.sabotage_count == 1, "cooldown starts and the sabotage is counted")
	var other = main.stations.filter(func(st): return st.kind == Station.Kind.SUPPLY)[0]
	imp.target = other
	main._sabotage("solo", imp)
	check(not other.is_jammed() and main.sabotage_count == 1, "can't sabotage again during the cooldown")
	check("recharging" in main.event_message, "solo: says the sabotage is recharging (no phone to show the cooldown)")
	main.solo = false
	main.event_message = ""
	main._sabotage("solo", imp)
	check(main.event_message == "", "real games: stays silent during the cooldown (nothing given away)")
	main.solo = true
	main.sabotage_cooldown = 0.0
	imp.target = target
	main._sabotage("solo", imp)
	check(main.sabotage_count == 1, "re-sabotaging an already jammed station does nothing (no wasted cooldown)")
	imp.target = null
	main._sabotage("solo", imp)
	check(main.sabotage_count == 1, "nothing in range: nothing happens")
	var steamer = main.stations.filter(func(st): return st.kind == Station.Kind.STEAM)[0]
	main.sabotage_cooldown = 0.0
	imp.position = steamer.position + Vector2(-50, 0)
	imp.facing = Vector2.RIGHT
	imp.target = null
	main._update_targets()
	main._sabotage("solo", imp)
	check(steamer.is_jammed() and main.sabotage_count == 2, "standing next to the steamer and pressing sabotage jams the steamer")
	main.sabotage_cooldown = 0.0
	main.jam_seconds = 3.0
	imp.target = other
	main._sabotage("solo", imp)
	check(is_equal_approx(other.jam_left, 3.0), "solo tuning: the jam length can be changed")
	main._reset_stations()
	check(not target.is_jammed() and not other.is_jammed(), "a new round starts with no jammed stations")
	main._end_solo()
	main.free()

	print("\n%d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)
