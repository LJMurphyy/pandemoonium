extends Control
## Milestone 2: 2-4 local phone controllers, movement and playable drink loop.
## The lobby screens (create room, roster, start) live in lobby.gd; this script runs the round.
const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const LOBBY_SCRIPT = preload("res://scripts/lobby.gd")
const WORLD_SCENE = preload("res://scenes/World.tscn")
const HUD_SCRIPT = preload("res://scripts/hud.gd")
const MIXER_ART = preload("res://assets/sprites/stations/mixer.png")
const WORKSTATION_SCRIPT = preload("res://scripts/workstation.gd")
const ItemScript = preload("res://scripts/item.gd")
const ORDER_MANAGER_SCRIPT = preload("res://scripts/order_manager.gd")
const RECIPES: Array = [
	preload("res://resources/recipes/latte.tres"),
	preload("res://resources/recipes/chai_latte.tres"),
	preload("res://resources/recipes/matcha_latte.tres"),
	preload("res://resources/recipes/vanilla_coffee.tres"),
]
var lobby: Control
const REACH := 100.0
var hud_label: Label
var hud: Control # order tickets + satisfaction bar (hud.gd), drawn above the world
var world: Node2D # the World.tscn scene: map, collision, spawns, markers
var characters: Dictionary = {}
var role_map: Dictionary = {}
var phase := "lobby"
var stations: Array = []
var order_manager: Node
const SABOTAGE_COOLDOWN := 18.0
var sabotage_cooldown := 0.0
var event_message := ""
var event_timer := 0.0
var customers: Node2D # customer_manager.gd (#27), created when the first round starts

func _ready() -> void:
	NetworkManager.message_received.connect(_network_message)
	NetworkManager.disconnected.connect(_reset_round)
	_build_world()
	lobby = LOBBY_SCRIPT.new()
	lobby.connect("create_requested", _reset_round)
	add_child(lobby)
	order_manager = ORDER_MANAGER_SCRIPT.new()
	add_child(order_manager)
	hud.order_manager = order_manager
	order_manager.shift_ended.connect(_shift_ended)
	for r in RECIPES:
		order_manager.menu.append(r.display_name)
	set_process(true)

func _build_world() -> void:
	world = WORLD_SCENE.instantiate()
	add_child(world)
	# The scene has grey placeholder boxes where cows and tickets go; the game draws the real ones.
	world.get_node("Markers/OrderRail").hide()
	world.get_node("Customers").hide()
	_build_stations()
	# Top right: status line above the satisfaction bar (the tickets use the top left).
	hud_label = Label.new()
	hud_label.position = Vector2(448, 8)
	hud_label.custom_minimum_size = Vector2(480, 0)
	hud_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_label.add_theme_font_size_override("font_size", 16)
	hud_label.text = ""
	add_child(hud_label)
	hud = HUD_SCRIPT.new()
	hud.rail = world.get_order_rail_rect()
	add_child(hud)

func _add_station(kind: int, label: String, pos: Vector2, size: Vector2, tint: Color, extra: String = "") -> void:
	var st := Node2D.new()
	st.set_script(WORKSTATION_SCRIPT)
	st.call("setup", kind, label, pos, size, tint)
	if kind == WORKSTATION_SCRIPT.Kind.SUPPLY:
		st.supply_id = extra
	if kind == WORKSTATION_SCRIPT.Kind.MIX:
		st.recipes = RECIPES
		st.set_art(MIXER_ART)
	world.add_child(st)
	stations.append(st)

## Stations sit on the markers in World.tscn (Stations/...), so moving a marker in the editor
## moves the station. Each entry: [marker name, kind, supply id, name shown (optional)].
## Markers not listed here (Grinder, Blender, Ice, Cups, Register, Pastry) stay grey scenery.
func _build_stations() -> void:
	var K = WORKSTATION_SCRIPT.Kind
	var entries := [
		["Coffee", K.SUPPLY, "coffee"],
		["Matcha", K.SUPPLY, "matcha"],
		["Chai", K.SUPPLY, "chai"],
		["Milk", K.SUPPLY, "milk"],
		["Syrups", K.SUPPLY, "vanilla", "VANILLA"],
		["MixDrink", K.MIX, ""],
		["MixDrink2", K.MIX, ""],
		["CounterA", K.COUNTER, ""],
		["CounterB", K.COUNTER, ""],
		["Serve", K.SERVE, ""],
		["Trash", K.TRASH, ""],
		["Steamer", K.STEAM, ""],
	]
	for e in entries:
		var marker: Node2D = world.get_node("Stations/" + str(e[0]))
		var box: ColorRect = marker.get_node("Box")
		var shown_name: String = str(e[3]) if e.size() > 3 else str((marker.get_node("Label") as Label).text)
		var station_size: Vector2 = Vector2(48, 48) if e[1] == K.SUPPLY else box.size
		_add_station(e[1], shown_name, marker.global_position, station_size, box.color, str(e[2]))
		marker.hide() # the real station draws itself in its place

## A new room is being made, or the connection is gone: clear the old round.
func _reset_round() -> void:
	for player in characters.values():
		player.queue_free()
	characters.clear()
	role_map.clear()
	phase = "lobby"
	hud_label.text = ""

func _network_message(msg: Dictionary) -> void:
	match str(msg.get("type", "")):
		"player_joined":
			var id := str(msg.get("playerId", ""))
			_spawn_player(id, int(msg.get("number", 1)))
		"player_left":
			var id := str(msg.get("playerId", ""))
			if characters.has(id):
				characters[id].queue_free()
				characters.erase(id)
		"game_started":
			_start_round()
		"input":
			var id := str(msg.get("playerId", ""))
			if characters.has(id):
				var p = characters[id]
				p.direction = Vector2(float(msg.get("x", 0.0)), float(msg.get("y", 0.0))).limit_length(1.0)
				p.held_action = msg.get("action", false) == true
				p.held_sabotage = msg.get("sabotage", false) == true

## Customers spawn wanting the generic "drink" (customer_manager.gd placeholder).
## Give each one a real menu item right away so its speech bubble never says "drink".
func _on_customer_spawned(customer: Node) -> void:
	if "recipe" in customer and not order_manager.menu.is_empty():
		customer.recipe = order_manager.menu.pick_random()

func _spawn_player(id: String, number: int) -> void:
	if id.is_empty() or number < 1 or number > 4 or characters.has(id):
		return
	var p = CharacterBody2D.new()
	p.set_script(PLAYER_SCRIPT)
	p.call("configure", number, false)
	p.position = world.get_spawn_position(number)
	world.add_child(p)
	characters[id] = p

func _start_round() -> void:
	phase = "playing"
	sabotage_cooldown = 0.0
	if customers == null:
		customers = preload("res://scripts/customer_manager.gd").new()
		var layout: Dictionary = world.get_customer_layout()
		customers.set_layout(layout["door"], layout["lane_x"], layout["line"], layout["pickup"])
		world.add_child(customers)
		# Above the map's visuals, under the stations and players.
		world.move_child(customers, world.get_node("Visuals").get_index() + 1)
		customers.child_entered_tree.connect(_on_customer_spawned)
	order_manager.start_shift(180.0)
	for st in stations:
		st.state = WORKSTATION_SCRIPT.State.IDLE
		st.contents.clear()
		st.recipe = null
		st.held = null
		st.items.clear()
	customers.order_manager = order_manager
	customers.start_shift(order_manager.shift_length)
	var ids: Array = characters.keys()
	if ids.is_empty():
		return
	ids.shuffle()
	var impostor_id: String = str(ids[0])
	for id in characters.keys():
		var p = characters[id]
		var is_impostor: bool = str(id) == impostor_id
		role_map[id] = "impostor" if is_impostor else "barista"
		p.impostor = is_impostor
		p.carried = null
		p.position = world.get_spawn_position(p.player_number)
	NetworkManager.send_message({"type":"assign_roles", "roles":role_map})
	announce("Round started! Make drinks. One player is the impostor.")

func _process(delta: float) -> void:
	if phase != "playing":
		return
	event_timer = maxf(0.0, event_timer - delta)
	if not order_manager.paused:
		sabotage_cooldown = maxf(0.0, sabotage_cooldown - delta)
		for st in stations:
			st.tick(delta)
	for id in characters.keys():
		var p = characters[id]
		if p.held_action and not p.last_action and not order_manager.paused:
			_interact(p)
		if p.held_sabotage and not p.last_sabotage and p.impostor and not order_manager.paused:
			_sabotage(str(id), p)
		p.last_action = p.held_action
		p.last_sabotage = p.held_sabotage
	hud_label.text = "Drinks served: %d   |   Satisfaction: %d%%   |   Time: %ds   |   %s" % [order_manager.served, order_manager.satisfaction, maxi(0, ceili(order_manager.time_left)), event_message if event_timer > 0 else ""]

func _nearest_station(at: Vector2, carried = null):
	var best = null
	var distance := REACH
	for st in stations:
		var d: float = at.distance_to(st.position)
		# Holding a drink next to SERVE: serving beats a closer TRASH.
		if carried != null and carried.kind == ItemScript.Kind.DRINK \
				and st.kind == WORKSTATION_SCRIPT.Kind.SERVE and d < REACH:
			return st
		if d < distance:
			best = st
			distance = d
	return best

func _interact(p) -> void:
	var station = _nearest_station(p.position, p.carried)
	if station == null:
		announce("P%d: Move closer to a station." % p.player_number)
		return
	station.interact(p, self)

## Called by the SERVE station when a player hands in a drink.
func serve_drink(p, drink) -> void:
	if order_manager.serve(drink.recipe):
		announce("P%d served a %s! Satisfaction up." % [p.player_number, drink.label])
	else:
		announce("P%d served a drink nobody ordered! Satisfaction down." % p.player_number)

## Impostor-only feedback stays private (no public "recharging" hint that would give them away):
## the impostor's phone gets the cooldown and shows it on the Sabotage button.
func _sabotage(id: String, p) -> void:
	if sabotage_cooldown > 0.0:
		_send_cooldown(id)
		return
	if _nearest_station(p.position) == null:
		return
	sabotage_cooldown = SABOTAGE_COOLDOWN
	order_manager.change_satisfaction(-20)
	_send_cooldown(id)
	announce("A station was sabotaged! Satisfaction -20.")

func _send_cooldown(id: String) -> void:
	NetworkManager.send_message({"type":"to_player", "playerId":id,
		"msg":{"type":"sabotage_cooldown", "seconds":sabotage_cooldown, "total":SABOTAGE_COOLDOWN}})

func announce(message: String) -> void:
	event_message = message
	event_timer = 4.0
	NetworkManager.send_message({"type":"game_event", "event":message})

func _shift_ended(won: bool) -> void:
	phase = "finished"
	customers.stop_shift()
	var ending := "BARISTAS WIN" if won else "IMPOSTOR WINS"
	hud_label.text = "%s — %d drinks served. Restart Godot to create another room." % [ending, order_manager.served]
	NetworkManager.send_message({"type":"game_event", "event":ending})
