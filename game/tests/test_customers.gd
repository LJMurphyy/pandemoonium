extends SceneTree
## Tests for customer_manager.gd + customer.gd (#27). Fast-forwards whole shifts with fake time.
## Run from the repo root (use the path to your Godot app if `godot` isn't on your PATH):
##   godot --headless --path game -s res://tests/test_customers.gd
## On a Mac: /Applications/Godot.app/Contents/MacOS/Godot --headless --path game -s res://tests/test_customers.gd
## Exits with code 0 if everything passes, 1 if a check fails, 2 if it timed out.
const Manager = preload("res://scripts/customer_manager.gd")
const Customer = preload("res://scripts/customer.gd")
const STEP := 0.05
var passes := 0
var failures := 0

func check(cond: bool, what: String) -> void:
	if cond:
		passes += 1
		print("  ok   ", what)
	else:
		failures += 1
		print("  FAIL ", what)

func make(seed_value := 12345):
	var m = Manager.new()
	root.add_child(m)
	m.rng.seed = seed_value
	return m

## Customers still in the café (not fading out).
func present(m) -> Array:
	return m.get_children().filter(func(c): return not c.is_queued_for_deletion() and c.state != Customer.State.LEAVING)

func run(m, seconds: float, each_step := Callable()) -> void:
	var t := 0.0
	while t < seconds:
		m.tick(STEP)
		if each_step.is_valid():
			each_step.call()
		t += STEP

func settle(m, seconds := 4.0) -> void:
	m.next_spawn = INF
	run(m, seconds)

## Safety net: quit even if a script error stops the tests (otherwise Godot runs forever).
func _process(_delta: float) -> bool:
	if Time.get_ticks_msec() > 60000:
		print("TIMED OUT (a script error probably stopped the tests; see above)")
		quit(2)
	return false

## Wait (in fake time) until cond() is true. Returns false if it never happens.
func until(m, cond: Callable, max_seconds := 10.0) -> bool:
	var t := 0.0
	while not cond.call():
		if t > max_seconds:
			return false
		m.tick(STEP)
		t += STEP
	return true

func _initialize() -> void:
	_run.call_deferred() # after the scene tree is up, so /root lookups and signals work

func _run() -> void:
	print("Random arrivals")
	var m = make()
	m.start_shift(180.0)
	var gaps: Array[float] = []
	for i in 3000:
		gaps.append(m.next_gap())
	var mean_start := 0.0
	for g in gaps:
		mean_start += g
	mean_start /= gaps.size()
	var quick := gaps.filter(func(g): return g <= Manager.RUSH_GAP.y).size()
	var longest_streak := 0
	var streak := 0
	for g in gaps:
		streak = streak + 1 if g <= Manager.RUSH_GAP.y else 0
		longest_streak = maxi(longest_streak, streak)
	var longest: float = gaps.max()
	print("    start of shift: avg gap %.1fs, longest %.1fs, %.0f%% rush gaps, longest rush %d customers" % [mean_start, longest, 100.0 * quick / gaps.size(), longest_streak + 1])
	check(longest <= Manager.START_GAP * (1.0 + Manager.GAP_SPREAD) + 0.01, "no long silences: customers keep coming (longest gap %.1fs)" % longest)
	check(quick > 60, "sometimes customers come right after each other (a rush)")
	check(quick < gaps.size() * 0.2, "...but not all the time")
	check(longest_streak <= Manager.RUSH_SIZE.y - 1, "a rush is never more than %d customers in a row" % Manager.RUSH_SIZE.y)
	var normal := gaps.filter(func(g): return g > Manager.RUSH_GAP.y)
	check(normal.max() - normal.min() > Manager.START_GAP * 0.8, "normal gaps vary (random times, not a fixed beat)")
	m.shift_time = 180.0
	var mean_end := 0.0
	for i in 3000:
		mean_end += m.next_gap()
	mean_end /= 3000.0
	print("    end of shift: avg gap %.1fs" % mean_end)
	check(mean_end < mean_start * 0.7, "customers come faster near the end of the shift")
	var a = make(1)
	var b = make(2)
	a.start_shift(180.0)
	b.start_shift(180.0)
	var seq_a := []
	var seq_b := []
	for i in 10:
		seq_a.append(snappedf(a.next_gap(), 0.01))
		seq_b.append(snappedf(b.next_gap(), 0.01))
	check(seq_a != seq_b, "different shifts get different timing")
	for x in [m, a, b]:
		x.free()

	print("Line")
	m = make()
	m.start_shift(180.0)
	m.next_spawn = INF
	for i in 3:
		m._spawn()
		run(m, 0.3)
	check(m.line.size() == 3 and m.line.all(func(c): return c.state == Customer.State.IN_LINE), "3 customers walk in and line up")
	var front = m.line[0]
	var second = m.line[1]
	check(m.line.all(func(c): return c.position.y > Manager.FRONT_Y + 1.0), "they come in from the bottom and stay in the back row")
	check(until(m, func(): return front.state == Customer.State.ORDERING), "front customer starts ordering by themselves at the register")
	check(front.position.distance_to(Manager.LINE_SPOTS[0]) < 1.0, "...standing at the register")
	check(until(m, func(): return m.waiting.size() == 1, Manager.ORDER_TIME.y + 0.5), "after ordering (up to %.0fs) they head off to wait for their drink" % Manager.ORDER_TIME.y)
	check(m.line.size() == 2 and m.line[0] == second, "the line moves up: 2nd customer is now at the front")
	check(until(m, func(): return second.state == Customer.State.ORDERING), "2nd customer steps up to the register and orders")
	check(second.position.distance_to(Manager.LINE_SPOTS[0]) < 1.0, "...standing at the register")
	check(until(m, func(): return not front.is_walking(), 15.0), "the first customer reaches the waiting area")
	check(front.position.distance_to(Manager.WAIT_SPOTS[0]) < 1.0, "...at the best spot by the Serve counter")
	m.free()

	print("A whole busy shift")
	m = make(7)
	m.start_shift(180.0)
	var closest := [INF]
	var limits_ok := [true]
	var spawned := [0]
	m.child_entered_tree.connect(func(_c): spawned[0] += 1)
	run(m, 180.0, func():
		var cs := present(m)
		for i in cs.size():
			for j in range(i + 1, cs.size()):
				closest[0] = minf(closest[0], cs[i].position.distance_to(cs[j].position))
		if m.line.size() > Manager.LINE_SPOTS.size() or m.waiting.size() > Manager.MAX_OPEN_ORDERS:
			limits_ok[0] = false
		for i in m.wait_slot.size():
			if m.wait_slot[i] != null and m.wait_slot.count(m.wait_slot[i]) > 1:
				limits_ok[0] = false
	)
	print("    %d customers came in; closest two ever got: %.0fpx (bodies touch at 34px)" % [spawned[0], closest[0]])
	check(spawned[0] >= 20, "a shift brings a steady stream of customers")
	check(closest[0] >= 34.0, "customers never walk into each other")
	check(limits_ok[0], "never more than %d open orders, the line never overflows, nobody has two spots" % Manager.MAX_OPEN_ORDERS)
	m.free()

	print("Leaving")
	m = make()
	m.start_shift(180.0)
	var angry := []
	var happy := []
	m.customer_left_angry.connect(func(c): angry.append(c))
	m.customer_served.connect(func(c): happy.append(c))
	m.next_spawn = INF
	for i in 3:
		m._spawn()
		run(m, 0.6)
	var collected := []
	m.drink_collected.connect(func(c, slot): collected.append([c, slot]))
	settle(m, 14.0)
	check(m.waiting.size() == 3, "3 customers ordered and are waiting")
	var first = m.waiting[0]
	var third = m.waiting[2]
	var third_spot: Vector2 = third.position
	check(m.serve("tea") == false, "serving something nobody ordered does nothing")
	check(m.serve("drink") == true and happy == [first], "serving a drink: the one who waited longest is served")
	check(first.state == Customer.State.PICKUP and m.waiting.size() == 2, "...and walks to the counter for it (no longer waiting)")
	var patience_then: float = first.patience_left
	check(until(m, func(): return collected.size() == 1), "they reach the counter and take the drink")
	check(collected[0] == [first, 0] and first.position.distance_to(Manager.PICKUP_SPOTS[0]) < 1.0, "...from drink spot 0, standing in front of it")
	check(first.patience_left == patience_then, "patience stops counting once their drink is out")
	check(first.state == Customer.State.LEAVING and first.happy, "then they leave happy")
	check(first.path.size() == 1 and first.path[0].x > first.position.x, "...walking out to the right")
	settle(m, 2.0)
	check(third.position == third_spot, "the others keep their spots (no shuffling)")
	settle(m, 60.0)
	check(angry.size() == 2 and m.waiting.is_empty(), "when patience runs out they leave angry")
	check(present(m).is_empty(), "everyone is gone after leaving")
	m.free()

	print("Pause, end of round, new room")
	m = make()
	m.start_shift(180.0)
	m.next_spawn = INF
	m._spawn()
	m._process(0.5)
	var c0 = m.line[0]
	var before: Vector2 = c0.position
	m.set_paused(true)
	m._process(2.0)
	check(c0.position == before, "emergency meeting pause freezes customers")
	m.set_paused(false)
	m._process(0.5)
	check(c0.position != before, "they walk again after the meeting")
	m.stop_shift()
	before = c0.position
	m._process(1.0)
	check(c0.position == before and not m.running, "end of round: nobody new, everyone freezes")
	m._on_message({"type": "room_created"})
	check(m.line.is_empty() and m.waiting.is_empty(), "creating a new room clears the customers")
	m.free()

	print("Ordering takes a random time")
	m = make()
	m.start_shift(180.0)
	var times: Array[float] = []
	for i in 400:
		times.append(m.rng.randf_range(Manager.ORDER_TIME.x, Manager.ORDER_TIME.y))
	check(times.min() < 0.1 and times.max() > 1.9, "sometimes instant, sometimes up to 2s")
	m.next_spawn = INF
	var took: Array[float] = []
	for i in 6:
		m._spawn()
		m.line[-1].position = Manager.LINE_SPOTS[0]
		m.line[-1].walk_to([])
		var t0: float = m.shift_time
		until(m, func(): return m.waiting.size() == 1)
		took.append(m.shift_time - t0)
		m.serve("drink")
		settle(m, 0.1)
	check(took.max() - took.min() > 0.3, "different customers take different times (%s)" % str(took.map(func(x): return snappedf(x, 0.1))))
	m.free()

	print("Order queue full: the register waits")
	m = make()
	m.start_shift(180.0)
	m.next_spawn = INF
	for i in Manager.MAX_OPEN_ORDERS + 2:
		m._spawn()
		m.line[-1].patience_total = 999.0 # nobody gives up during this test
		m.line[-1].patience_left = 999.0
		run(m, 3.0) # let each one reach the line and order before the next walks in
	settle(m, 8.0)
	check(m.open_orders() == Manager.MAX_OPEN_ORDERS, "%d orders open, no more" % Manager.MAX_OPEN_ORDERS)
	var at_register = m.line[0]
	check(at_register.state == Customer.State.IN_LINE and at_register.position.distance_to(Manager.LINE_SPOTS[0]) < 1.0, "the next customer stands at the register without ordering")
	check(m.line.size() == 2, "...and the one behind them waits in line")
	m.serve("drink")
	check(until(m, func(): return at_register.state == Customer.State.ORDERING or m.waiting.has(at_register), 0.5), "an order is done: they order right away")
	check(until(m, func(): return m.open_orders() == Manager.MAX_OPEN_ORDERS), "...and the queue is back to %d" % Manager.MAX_OPEN_ORDERS)
	m.free()

	print("Drinks out of order, two at once")
	m = make()
	m.start_shift(180.0)
	m.next_spawn = INF
	var drinks := ["Latte", "Chai Latte", "Matcha Latte"]
	for i in 3:
		m._spawn()
		m.line[-1].recipe = drinks[i]
		run(m, 0.6)
	settle(m, 14.0)
	check(m.waiting.size() == 3, "3 customers are waiting")
	var latte = m.waiting[0]
	var chai = m.waiting[1]
	var matcha = m.waiting[2]
	collected = []
	m.drink_collected.connect(func(c, slot): collected.append([c, slot]))
	check(m.serve("Matcha Latte") and m.serve("Chai Latte"), "the last two orders are served first")
	m.collect(matcha, 0)
	m.collect(chai, 1)
	check(latte.state == Customer.State.WAITING, "the first customer keeps waiting for their Latte")
	check(until(m, func(): return collected.size() == 2), "both walk up at the same time and take their drinks")
	check(collected.has([matcha, 0]) and collected.has([chai, 1]), "each takes the drink from their own spot on the counter")
	var spot_free: int = m.wait_slot.find(null)
	check(spot_free != -1 and m.wait_slot.count(null) == Manager.WAIT_SPOTS.size() - 1, "their waiting spots are free again")
	m.free()

	print("Layout from World.tscn")
	var world = load("res://scenes/World.tscn").instantiate()
	root.add_child(world)
	var layout: Dictionary = world.get_customer_layout()
	check(layout["line"] == Manager.LINE_SPOTS, "register line matches the defaults")
	check(layout["wait"] == Manager.WAIT_SPOTS, "waiting area matches the defaults")
	check(layout["pickup"] == Manager.PICKUP_SPOTS and is_equal_approx(layout["front_y"], Manager.FRONT_Y), "pickup spots and front row match the defaults")
	check(layout["door"] == Manager.DOOR and layout["exit"] == Manager.EXIT, "door (below) and exit (right) match the defaults")
	check(layout["door"].y > 720.0, "cows walk in from below the screen")
	world.free()

	print("Mood (SAD = when they start crying)")
	var cow = Customer.new()
	cow.setup(Vector2.ZERO, "Latte", 40.0, Color.WHITE)
	check(cow.mood() == Customer.Mood.HAPPY, "in line: happy")
	cow.state = Customer.State.WAITING
	cow.patience_left = 30.0
	check(cow.mood() == Customer.Mood.HAPPY, "waiting with plenty of patience left: happy")
	cow.patience_left = 20.0
	check(cow.mood() == Customer.Mood.OK, "half their patience gone: straight face")
	cow.patience_left = 8.0
	check(cow.mood() == Customer.Mood.SAD, "almost out of patience: sad")
	cow.state = Customer.State.PICKUP
	check(cow.mood() == Customer.Mood.HAPPY, "their drink is out: happy again")
	cow.leave(false, [Vector2(0, 768)])
	check(cow.mood() == Customer.Mood.SAD, "leaving without a drink: sad")
	cow.free()

	print("Angry customers walk off the screen")
	m = make()
	m.start_shift(180.0)
	m.next_spawn = INF
	m._spawn()
	settle(m, 12.0)
	var mad = m.waiting[0]
	mad.patience_left = 0.0
	m.tick(STEP)
	check(mad.state == Customer.State.LEAVING and not mad.happy, "patience runs out: they leave angry")
	check(mad.modulate.a == 1.0, "...without fading away on the spot")
	check(until(m, func(): return mad.position.y > 720.0), "they walk down off the bottom of the screen")
	check(until(m, func(): return mad.is_queued_for_deletion(), 1.0), "...and are removed once they're off-screen")
	m.free()

	print("Emotions: each cow is a crier or a hothead")
	var em = Customer.new()
	em.setup(Vector2(400, 600), "Latte", 40.0, Color.WHITE)
	em.temperament = Customer.Emotion.SAD
	root.add_child(em) # _ready() makes the cow sprite and the bubble
	var vis = em.visual
	check(em.emotion == Customer.Emotion.NONE and not em.emote.visible, "in line: no emotion, no bubble")
	em.state = Customer.State.WAITING
	em.patience_left = 20.0
	em.tick(STEP)
	check(em.emotion == Customer.Emotion.NONE, "waiting with half their patience: still fine")
	em.patience_left = 40.0 * Customer.CRY_BELOW - 0.5
	em.tick(STEP)
	check(em.emotion == Customer.Emotion.SAD and vis.emotion == Customer.Emotion.SAD, "crier under 30% patience: crying (face on the cow)")
	check(em.emote.visible and em.emote.animation == &"sad_pop", "...and the sad bubble pops in")
	check((vis.material as ShaderMaterial).get_shader_parameter("tint") == Color.WHITE, "...and keeps its own colour (no red tint any more)")
	vis._process(0.0)
	check(vis.animation == &"sad_idle" and vis.sprite_frames.get_frame_count(&"sad_idle") == 6, "standing still: the 6-frame crying loop")
	vis._process(0.35) # 10 fps -> frame 3
	check(vis.frame == 3, "the tears loop at 10 fps")
	var mat: ShaderMaterial = vis.material
	var mask: Texture2D = mat.get_shader_parameter("mask")
	check(mask != null and mask.resource_path.ends_with("sad/npc_idle_sad_3_mask.png"), "the crying frame brings its own tint mask")
	vis.debug_moving = true
	vis._process(0.0)
	check(str(vis.animation).begins_with("sad_") and vis.frame == 3, "walking while crying: pose follows the walk, tears keep going")
	vis.debug_moving = false
	em.emote.animation_finished.emit()
	check(em.emote.animation == &"sad_loop" and em.emote.sprite_frames.get_animation_loop(&"sad_loop"), "after the pop-in the bubble loops frames 5-7")
	check(em.emote.sprite_frames.get_frame_count(&"sad_pop") == 5 and em.emote.sprite_frames.get_frame_count(&"sad_loop") == 3, "pop = 5 frames (0-4), loop = 3 frames (5-7)")
	em.state = Customer.State.PICKUP
	em.tick(STEP)
	check(em.emotion == Customer.Emotion.NONE and not em.emote.visible, "served in time: stops crying, bubble goes away")
	em.state = Customer.State.WAITING
	em.tick(STEP)
	em.leave(false, [Vector2(400, 768)])
	em.tick(STEP)
	check(em.emotion == Customer.Emotion.SAD, "a crier who gives up walks out still crying")
	var head_top: float = (Customer.HEAD_TOP_PX - Customer.FRAME_PX / 2.0 + Customer.VISUAL_OFFSET_Y) * Customer.SPRITE_SCALE
	check(em.emote.position.y < head_top and em.emote.position.y > head_top - 6.0, "bubble's tail tip sits just above the head")
	em.free()
	var hot = Customer.new()
	hot.setup(Vector2(400, 600), "Latte", 40.0, Color.WHITE)
	hot.temperament = Customer.Emotion.ANGRY
	root.add_child(hot)
	hot.state = Customer.State.WAITING
	hot.patience_left = 5.0
	hot.tick(STEP)
	check(hot.emotion == Customer.Emotion.ANGRY and hot.emote.animation == &"angry_pop", "hothead under 30% patience: angry face and the angry bubble")
	hot.visual._process(0.0)
	check(hot.visual.animation == &"angry_idle", "...standing there fuming (angry idle)")
	hot.leave(false, [Vector2(400, 768)])
	hot.tick(STEP)
	hot.visual._process(0.0)
	check(hot.emotion == Customer.Emotion.ANGRY and hot.visual.animation == &"angry_walk", "gives up: storms out with the angry walk")
	hot.free()
	m = make()
	m.start_shift(180.0)
	m.next_spawn = INF
	var kinds := {}
	for i in 40:
		m._spawn()
		kinds[m.line.back().temperament] = int(kinds.get(m.line.back().temperament, 0)) + 1
		m.line.pop_back().free()
	check(kinds.get(Customer.Emotion.SAD, 0) > 8 and kinds.get(Customer.Emotion.ANGRY, 0) > 8, "new customers are a random mix of criers and hotheads %s" % kinds)
	m.free()
	var glad = Customer.new()
	glad.setup(Vector2.ZERO, "Latte", 40.0, Color.WHITE)
	glad.leave(true, [Vector2(900, 600)])
	check(glad.emotion_now() == Customer.Emotion.NONE, "leaving with their drink: no emotion")
	glad.free()
	for pose in ["idle", "walk_1", "walk_3"]:
		var missing := []
		for i in 6:
			for f in ["sad/npc_%s_sad_%d" % [pose, i], "sad/npc_%s_sad_%d_mask" % [pose, i]]:
				if not ResourceLoader.exists("res://assets/sprites/customer/%s.png" % f):
					missing.append(f)
		for f in ["angry/npc_%s_angry" % pose, "angry/npc_%s_angry_mask" % pose]:
			if not ResourceLoader.exists("res://assets/sprites/customer/%s.png" % f):
				missing.append(f)
		check(missing.is_empty(), "every %s emotion frame has its mask %s" % [pose, missing])

	print("Order time depends on the drink")
	var om_real = preload("res://scripts/order_manager.gd").new()
	root.add_child(om_real)
	for path in ["latte", "vanilla_coffee", "chai_latte", "matcha_latte"]:
		var r = load("res://resources/recipes/%s.tres" % path)
		om_real.menu.append(r.display_name)
		om_real.recipes[r.display_name] = r
	check(om_real.steps_for("Latte", false) == 3 and om_real.steps_for("Latte", true) == 3, "latte: 3 steps hot (coffee + steamed milk x2) or iced (coffee, milk, ice)")
	check(om_real.steps_for("Vanilla Latte", false) == 4 and om_real.steps_for("Vanilla Latte", true) == 4, "vanilla latte: 4 steps")
	check(om_real.order_time("Vanilla Latte", false) > om_real.order_time("Latte", false), "more steps -> more time")
	check(om_real.order_time("Latte", false) > 45.0, "simple drinks get longer than the old 30-45 s")
	check(om_real.order_time("Mystery", false) == 0.0, "unknown drink: no order time (falls back to the customer's patience)")
	m = make()
	m.order_manager = om_real
	m.start_shift(180.0)
	om_real.start_shift(180.0)
	m.next_spawn = INF
	m._spawn()
	var oc = m.line[0]
	oc.recipe = "Vanilla Latte"
	oc.patience_scale = 1.0
	check(until(m, func(): return oc.state == Customer.State.WAITING, 15.0), "customer orders")
	var order: Dictionary = om_real.orders[0]
	var want: float = om_real.order_time("Vanilla Latte", order["cold"])
	check(is_equal_approx(order["patience"], want) and is_equal_approx(oc.patience_total, want), "the order and the customer's patience both use the drink's time (%.0f s)" % want)
	om_real.orders.clear()
	m._spawn()
	var late = m.line.back()
	m.shift_time = 180.0
	m._spawn()
	var later = m.line.back()
	check(later.patience_scale < late.patience_scale or later.patience_scale <= 0.77, "customers get less patient late in the shift")
	m.free()
	om_real.free()

	print("With Sruti's OrderManager")
	var src := GDScript.new()
	src.source_code = "extends Node\nsignal order_completed(customer)\nsignal order_expired(customer)\nvar calls := []\nfunc add_order(recipe, patience, customer):\n\tcalls.append([recipe, patience, customer])\n"
	src.reload()
	var om := Node.new()
	om.set_script(src)
	om.name = "OrderManager"
	root.add_child(om)
	m = make()
	m.start_shift(180.0)
	happy = []
	angry = []
	m.customer_served.connect(func(c): happy.append(c))
	m.customer_left_angry.connect(func(c): angry.append(c))
	m.next_spawn = INF
	m._spawn()
	m._spawn()
	settle(m, 10.0)
	var cust = m.waiting[0]
	check(om.calls.size() == 2 and om.calls[0][0] == "drink" and om.calls[0][2] == cust and is_equal_approx(om.calls[0][1], cust.patience_total), "orders go to OrderManager.add_order(recipe, patience, customer)")
	settle(m, 60.0)
	check(m.waiting.size() == 2 and angry.is_empty(), "OrderManager decides when orders expire, not the customer")
	check(m.serve("drink") == false, "serve() steps aside when OrderManager is in charge")
	om.order_completed.emit(cust)
	check(happy == [cust] and m.waiting.size() == 1 and cust.state == Customer.State.PICKUP, "order_completed -> customer walks up to take the drink")
	om.order_expired.emit(m.waiting[0])
	check(angry.size() == 1 and m.waiting.is_empty(), "order_expired -> customer leaves angry")
	m.free()
	om.free()

	print("\n%d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)
