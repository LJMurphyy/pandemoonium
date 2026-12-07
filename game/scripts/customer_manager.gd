extends Node2D
## Customers for a shift (#27): spawns them at random times, keeps the line moving,
## and hands their orders to Sruti's OrderManager (#30).
##
## Flow: walk in from the bottom -> back of the register line -> order at the register (by
## themselves, no player needed; takes 0-2s, then the ticket appears) -> walk along the front row to a free
## spot in the waiting area by the Serve counter -> wait. Drinks come out in any order:
## when a drink is served, the customer who ordered it walks up to the counter, takes it
## and leaves (main.gd calls collect() to say which of the counter's drink spots it is on).
## If their patience runs out first, they leave angry: straight down and off the screen.
signal customer_served(customer)       # their drink is on the counter (they now walk to get it)
signal customer_left_angry(customer)
signal drink_collected(customer, slot) # they reached the counter and took the drink at `slot`

const Customer = preload("res://scripts/customer.gd")

## --- Layout: defaults. main.gd replaces them with World.tscn's layout via set_layout() ---
## Rows of the customer strip at the bottom of the screen: the front row (nearest the counter)
## is the walkway; the back row is where customers stand, in line or waiting.
const FRONT_Y := 648.0
const BACK_Y := 696.0
const DOOR := Vector2(432, 768) # off-screen below; they walk straight up into the back row
## LINE_SPOTS[0] is the register; the rest is the line behind it (to its right).
const LINE_SPOTS := [Vector2(168, BACK_Y), Vector2(224, BACK_Y), Vector2(280, BACK_Y), Vector2(336, BACK_Y), Vector2(392, BACK_Y)]
## Waiting area by the Serve counter, best spot (nearest the counter) first. Customers keep
## their spot until they get their drink, so players can tell who ordered what. Needs at least
## one spot per open order (MAX_OPEN_ORDERS); the 4th is spare.
const WAIT_SPOTS := [Vector2(487, BACK_Y), Vector2(543, BACK_Y), Vector2(599, BACK_Y), Vector2(655, BACK_Y)]
## Where a customer stands to take a drink from each of the Serve counter's drink spots.
const PICKUP_SPOTS := [Vector2(455, FRONT_Y), Vector2(503, FRONT_Y)]
const EXIT := Vector2(1008, FRONT_Y) # off-screen right; happy customers walk out this way
## Placeholder until Sruti's recipes (#29).
const RECIPES := ["drink"]
const TINTS := [Color("f4d6b0"), Color("c9e4ca"), Color("d7c9f2"), Color("f6c6c6"), Color("cfe3f5")]

## --- Spawning: a steady stream of customers at random times ---
## Most gaps are random around an average (which shrinks as the shift goes on), so customers
## keep coming without long silences. Now and then a small rush: 2-3 customers back to back.
## Rushes are rare and never follow each other, so orders stack up sometimes, not all the time.
const START_GAP := 7.0 # average seconds between customers at the start of the shift
const END_GAP := 4.0 # ...and by the end of it
const GAP_SPREAD := 0.5 # each normal gap is the average +/- 50% (7s average: 3.5s to 10.5s)
const RUSH_CHANCE := Vector2(0.08, 0.18) # chance the next arrival starts a rush (start, end of shift)
const RUSH_SIZE := Vector2i(2, 3) # customers in a rush
const RUSH_GAP := Vector2(0.8, 1.5) # seconds between rush customers
const CALM_AFTER_RUSH := 2 # normal arrivals before another rush can happen
const FIRST_CUSTOMER := 2.0 # seconds into the shift

## --- Customers ---
const ORDER_TIME := Vector2(0.0, 2.0) # seconds spent ordering at the register: random, from instant to 2s
## The order queue holds at most this many open orders (the HUD's order rail fits 3 tickets;
## a 4th used to show as "+1"). While it's full, the customer at the register waits without
## ordering, and the line behind them waits too.
const MAX_OPEN_ORDERS := 3
## With OrderManager, how long they wait depends on the drink (OrderManager.order_time(): more
## steps, more time) times their patience_scale: PATIENCE_SPREAD (some customers are a bit more
## patient than others) times PATIENCE_END_SCALE late in the shift.
## PATIENCE is only used without an OrderManager (tests).
const PATIENCE := Vector2(30.0, 45.0) # seconds a customer waits for their drink...
const PATIENCE_END_SCALE := 0.7 # ...shrinking to 70% by the end of the shift
const PATIENCE_SPREAD := Vector2(0.9, 1.1) # +/- 10% per customer
## Chance a new customer is a hothead (gets angry when upset) instead of a crier.
const ANGRY_CHANCE := 0.5

## Set this if OrderManager is not an autoload; otherwise /root/OrderManager is used if it exists.
## With no OrderManager, customers time out by themselves and main.gd calls serve().
var order_manager: Node = null
var rng := RandomNumberGenerator.new()
var running := false
var paused := false
var shift_length := 180.0
var shift_time := 0.0
var next_spawn := 0.0
var rush_left := 0
var calm_left := 0
var order_timer := 0.0
var door: Vector2 = DOOR
var front_y: float = FRONT_Y
var line_spots: Array = LINE_SPOTS
var wait_spots: Array = WAIT_SPOTS
var pickup_spots: Array = PICKUP_SPOTS
var exit: Vector2 = EXIT
var line: Array = [] # line[i] stands at line_spots[i]
var waiting: Array = [] # ordered and waiting for their drink, oldest order first
var wait_slot: Array = [] # wait_slot[i] is the customer at wait_spots[i], or null
var heading_to: Dictionary = {} # customer walking to the counter -> drink spot index
var pickups_paused := false # main.gd: the Serve counter is jammed, so arriving customers wait

func _ready() -> void:
	rng.randomize()
	var net := get_node_or_null("/root/NetworkManager")
	if net:
		net.disconnected.connect(clear)
		net.message_received.connect(_on_message)

## Point customers at a different layout (main.gd passes World.get_customer_layout()).
## Keys: door, front_y, line, wait, pickup, exit (same meaning as the constants above).
## Call before start_shift(). Needs at least one spot in each list.
func set_layout(layout: Dictionary) -> void:
	door = layout.get("door", DOOR)
	front_y = layout.get("front_y", FRONT_Y)
	line_spots = layout.get("line", LINE_SPOTS)
	wait_spots = layout.get("wait", WAIT_SPOTS)
	pickup_spots = layout.get("pickup", PICKUP_SPOTS)
	exit = layout.get("exit", EXIT)

## Start a new shift (round). Clears any customers left from the last one.
func start_shift(length_seconds: float) -> void:
	clear()
	shift_length = maxf(1.0, length_seconds)
	next_spawn = FIRST_CUSTOMER
	running = true
	paused = false
	_connect_order_manager()

## Round over: no new customers, everyone freezes where they are.
func stop_shift() -> void:
	running = false

## Emergency meeting (#22): freeze arrivals, walking and patience.
func set_paused(value: bool) -> void:
	paused = value

func clear() -> void:
	for c in get_children():
		c.queue_free()
	line.clear()
	waiting.clear()
	wait_slot.clear()
	wait_slot.resize(wait_spots.size())
	heading_to.clear()
	pickups_paused = false
	running = false
	shift_time = 0.0
	rush_left = 0
	calm_left = 0
	order_timer = 0.0

## Without an OrderManager (tests): a drink was served. The customer who has waited longest
## for that recipe walks to the counter for it. Returns false if nobody wants it (or if
## OrderManager is handling orders).
func serve(recipe: String) -> bool:
	if _has_order_manager():
		return false
	for c in waiting:
		if c.recipe == recipe and c.state == Customer.State.WAITING:
			_send_for_drink(c)
			return true
	return false

## main.gd: this customer's drink was put on the Serve counter's drink spot `slot`.
## They walk there (from wherever they are) to take it.
func collect(c, slot: int) -> void:
	if not heading_to.has(c):
		return
	heading_to[c] = clampi(slot, 0, pickup_spots.size() - 1)
	c.walk_to([Vector2(c.position.x, front_y), pickup_spots[heading_to[c]]])

func _process(delta: float) -> void:
	if running and not paused:
		tick(delta)

## One step of the shift. Runs every frame; tests call it directly with fake time.
func tick(delta: float) -> void:
	shift_time += delta
	if shift_time >= next_spawn:
		if line.size() < line_spots.size():
			_spawn()
			next_spawn = shift_time + next_gap()
		else:
			next_spawn = shift_time + 1.0 # line is full: try again in a second
	for c in get_children():
		if not c.is_queued_for_deletion():
			c.tick(delta)
	_run_register(delta)
	_run_pickups()
	if not _has_order_manager():
		for c in waiting.duplicate():
			if c.patience_left <= 0.0:
				_leave_angry(c)

## Seconds until the next customer: usually around the current average, sometimes the
## start of a short rush.
func next_gap() -> float:
	var progress := clampf(shift_time / shift_length, 0.0, 1.0)
	if rush_left > 0:
		rush_left -= 1
		if rush_left == 0:
			calm_left = CALM_AFTER_RUSH
		return rng.randf_range(RUSH_GAP.x, RUSH_GAP.y)
	if calm_left == 0 and rng.randf() < lerpf(RUSH_CHANCE.x, RUSH_CHANCE.y, progress):
		rush_left = rng.randi_range(RUSH_SIZE.x, RUSH_SIZE.y) - 2 # this gap is the first of the rush
		if rush_left == 0:
			calm_left = CALM_AFTER_RUSH
		return rng.randf_range(RUSH_GAP.x, RUSH_GAP.y)
	calm_left = maxi(0, calm_left - 1)
	var average := lerpf(START_GAP, END_GAP, progress)
	return average * rng.randf_range(1.0 - GAP_SPREAD, 1.0 + GAP_SPREAD)

func _spawn() -> void:
	var progress := clampf(shift_time / shift_length, 0.0, 1.0)
	var shift_scale := lerpf(1.0, PATIENCE_END_SCALE, progress)
	var patience := rng.randf_range(PATIENCE.x, PATIENCE.y) * shift_scale
	var c = Customer.new()
	c.setup(door, RECIPES[rng.randi() % RECIPES.size()], patience, TINTS[rng.randi() % TINTS.size()])
	c.patience_scale = rng.randf_range(PATIENCE_SPREAD.x, PATIENCE_SPREAD.y) * shift_scale
	c.temperament = Customer.Emotion.ANGRY if rng.randf() < ANGRY_CHANCE else Customer.Emotion.SAD
	add_child(c)
	line.append(c)
	_walk_to_line_spot(c, line.size() - 1)

## Walk up from the door into the back row (just past the end of the line), then along it to
## the spot. Everyone in front is already standing still, so nobody walks through the line.
func _walk_to_line_spot(c, i: int) -> void:
	var spot: Vector2 = line_spots[i]
	if c.position.y > spot.y + 1.0:
		c.walk_to([Vector2(c.position.x, spot.y), spot])
	else:
		c.walk_to([spot])

## Orders not yet served or expired: OrderManager's list, or (without one) the customers waiting.
func open_orders() -> int:
	var om := _get_order_manager()
	if om != null and "orders" in om:
		return om.orders.size()
	return waiting.size()

## First free spot in the waiting area (best spots first), or -1 if it's full.
func _free_wait_slot() -> int:
	if wait_slot.size() != wait_spots.size():
		wait_slot.resize(wait_spots.size())
	return wait_slot.find(null)

## The customer at the register orders by themselves, then walks along the front row to the
## waiting area, and everyone behind them moves up one spot.
func _run_register(delta: float) -> void:
	if line.is_empty():
		return
	var c = line[0]
	if c.is_walking():
		return
	if c.state == Customer.State.IN_LINE:
		if open_orders() >= MAX_OPEN_ORDERS:
			return # the order queue is full: wait at the register until an order is done
		c.state = Customer.State.ORDERING
		order_timer = rng.randf_range(ORDER_TIME.x, ORDER_TIME.y)
		return
	order_timer -= delta
	var slot := _free_wait_slot()
	if order_timer > 0.0 or slot == -1:
		return # still ordering, or no room to wait yet (so the line backs up)
	line.pop_front()
	waiting.append(c)
	wait_slot[slot] = c
	c.state = Customer.State.WAITING
	var spot: Vector2 = wait_spots[slot]
	c.walk_to([Vector2(c.position.x, front_y), Vector2(spot.x, front_y), spot])
	_place_order(c)
	for i in line.size():
		_walk_to_line_spot(line[i], i)

## Customers who reached the counter take their drink and walk out to the right.
func _run_pickups() -> void:
	if pickups_paused:
		return # Serve is jammed: they wait at the counter until it works again
	for c in heading_to.keys():
		if c.is_walking():
			continue
		var slot: int = heading_to[c]
		heading_to.erase(c)
		drink_collected.emit(c, slot) # main.gd moves the drink from the counter to c.carrying
		c.leave(true, [Vector2(exit.x, c.position.y)])

## Stop waiting: free their spot and stop the patience bar. Returns false if they weren't waiting.
func _stop_waiting(c) -> bool:
	var i := waiting.find(c)
	if i == -1:
		return false
	waiting.remove_at(i)
	var s := wait_slot.find(c)
	if s != -1:
		wait_slot[s] = null
	return true

## Their drink is ready: walk to the counter (drink spot 0 until main.gd calls collect()).
func _send_for_drink(c) -> void:
	if not _stop_waiting(c):
		return
	c.state = Customer.State.PICKUP
	heading_to[c] = 0
	c.walk_to([Vector2(c.position.x, front_y), pickup_spots[0]])
	customer_served.emit(c)

func _leave_angry(c) -> void:
	if not _stop_waiting(c):
		return
	c.leave(false, [Vector2(c.position.x, door.y)]) # back out the bottom, the way they came in
	customer_left_angry.emit(c)

## --- OrderManager (#30): add_order(recipe, patience_seconds, customer),
## signals order_completed(customer) / order_expired(customer) ---
func _get_order_manager() -> Node:
	if order_manager:
		return order_manager
	return get_node_or_null("/root/OrderManager") if is_inside_tree() else null

func _has_order_manager() -> bool:
	var om := _get_order_manager()
	return om != null and om.has_method("add_order")

func _connect_order_manager() -> void:
	var om := _get_order_manager()
	if om == null:
		return
	if om.has_signal("order_completed") and not om.is_connected("order_completed", _on_order_completed):
		om.connect("order_completed", _on_order_completed)
	if om.has_signal("order_expired") and not om.is_connected("order_expired", _on_order_expired):
		om.connect("order_expired", _on_order_expired)

func _place_order(c) -> void:
	if _has_order_manager():
		_get_order_manager().add_order(c.recipe, c.patience_total, c)

func _on_order_completed(customer) -> void:
	_send_for_drink(customer)

func _on_order_expired(customer) -> void:
	_leave_angry(customer)

func _on_message(msg: Dictionary) -> void:
	if str(msg.get("type", "")) == "room_created":
		clear()
