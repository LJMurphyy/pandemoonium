extends Control
## Milestone 2: 2-4 local phone controllers, movement and playable drink loop.
## The lobby screens (create room, roster, start) live in lobby.gd; this script runs the round.
const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const LOBBY_SCRIPT = preload("res://scripts/lobby.gd")
const VICTORY_SCRIPT = preload("res://scripts/victory.gd")
const STARTS := [Vector2(330, 400), Vector2(410, 400), Vector2(490, 400), Vector2(570, 400)]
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
const MEETING_SECONDS := 30.0
const RESULT_SECONDS := 5.0
const BELL_POSITION := Vector2(480, 408) # Matches World.tscn Markers/MeetingBell.
const BELL_REACH := 65.0
const MEETING_INITIAL_COOLDOWN := 20.0
const MEETING_COOLDOWN := 30.0
const MEETING_LIMIT := 2
var bell_cooldown := 0.0
var bell_calls := 0
var bell_release_required: Dictionary = {}
var bell_visual: Node2D
var meeting_state := "idle"
var meeting_id := 0
var meeting_left := 0.0
var meeting_voters: Dictionary = {}
var meeting_names: Dictionary = {} # player id -> name shown on ballots and results
var meeting_votes: Dictionary = {}
var meeting_used: Dictionary = {}
var eliminated: Dictionary = {}
var connected_players: Dictionary = {}
var meeting_result := ""
var meeting_caller := ""
var meeting_won := false
var meeting_overlay: Label
var meeting_sync := 0.0
const TABLES := [
	{"name":"INGREDIENTS", "rect":Rect2(40, 268, 250, 74)},
	{"name":"SYRUPS", "rect":Rect2(50, 433, 160, 74)},
]
const REACH := 100.0
var hud_label: Label
var world: Node2D
var characters: Dictionary = {}
var role_map: Dictionary = {}
var phase := "lobby"
var stations: Array = []
var order_manager: Node
const SABOTAGE_COOLDOWN := 18.0
var sabotage_cooldown := 0.0
var event_message := ""
var event_timer := 0.0
var victory: Control # victory.gd: results screen at the end of a shift
var shift_number := 0
var drinks_by_number: Dictionary = {} # player number -> drinks served this shift
var sabotage_count := 0
var customers: Node2D # customer_manager.gd (#27), created when the first round starts

func _ready() -> void:
	NetworkManager.message_received.connect(_network_message)
	NetworkManager.disconnected.connect(_reset_round)
	_build_world()
	lobby = LOBBY_SCRIPT.new()
	lobby.connect("create_requested", _reset_round)
	add_child(lobby)
	victory = VICTORY_SCRIPT.new()
	victory.ui = lobby # shares the lobby's fonts and widget helpers
	victory.connect("play_again", _back_to_lobby)
	add_child(victory)
	order_manager = ORDER_MANAGER_SCRIPT.new()
	add_child(order_manager)
	order_manager.shift_ended.connect(_shift_ended)
	for r in RECIPES:
		order_manager.menu.append(r.display_name)
	set_process(true)
	meeting_overlay = Label.new()
	meeting_overlay.position = Vector2(100, 270)
	meeting_overlay.size = Vector2(760, 300)
	meeting_overlay.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meeting_overlay.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	meeting_overlay.add_theme_font_size_override("font_size", 28)
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.08, 0.12, 0.96)
	shade.position = Vector2(60, 220)
	shade.size = Vector2(840, 400)
	layer.add_child(shade)
	shade.add_child(meeting_overlay)
	meeting_overlay.position = Vector2(40, 50)
	shade.hide()

func _build_world() -> void:
	world = Node2D.new()
	add_child(world)
	# Collision demo: a solid service counter between the stations and walking area.
	var counter := StaticBody2D.new()
	counter.position = Vector2(480, 525)
	counter.collision_layer = 2
	counter.collision_mask = 0
	var counter_shape := CollisionShape2D.new()
	var counter_rect := RectangleShape2D.new()
	counter_rect.size = Vector2(200, 38)
	counter_shape.shape = counter_rect
	counter.add_child(counter_shape)
	world.add_child(counter)
	_build_stations()
	bell_visual = preload("res://scripts/meeting_bell.gd").new()
	bell_visual.position = BELL_POSITION
	world.add_child(bell_visual)
	hud_label = Label.new()
	hud_label.position = Vector2(20, 660)
	hud_label.add_theme_font_size_override("font_size", 18)
	hud_label.text = ""
	add_child(hud_label)

func _add_station(kind: int, label: String, pos: Vector2, size: Vector2, tint: Color, extra: String = "") -> void:
	var st := Node2D.new()
	st.set_script(WORKSTATION_SCRIPT)
	st.call("setup", kind, label, pos, size, tint)
	if kind == WORKSTATION_SCRIPT.Kind.SUPPLY:
		st.supply_id = extra
	if kind == WORKSTATION_SCRIPT.Kind.MIX:
		st.recipes = RECIPES
	world.add_child(st)
	stations.append(st)

## Layout placeholder; move to Grace's World.tscn spots (#23) when ready.
func _build_stations() -> void:
	var K = WORKSTATION_SCRIPT.Kind
	var dot := Vector2(56, 56)
	# Ingredients table (see TABLES): coffee, matcha, milk
	_add_station(K.SUPPLY, "COFFEE", Vector2(85, 305), dot, Color("a9744f"), "coffee")
	_add_station(K.SUPPLY, "MATCHA", Vector2(165, 305), dot, Color("8fbf6a"), "matcha")
	_add_station(K.SUPPLY, "MILK", Vector2(245, 305), dot, Color("e8eef2"), "milk")
	# Syrups table: chai, vanilla
	_add_station(K.SUPPLY, "CHAI", Vector2(90, 470), dot, Color("c98a4b"), "chai")
	_add_station(K.SUPPLY, "VANILLA", Vector2(170, 470), dot, Color("f3e5ab"), "vanilla")
	# The two mixers sit side by side
	_add_station(K.MIX, "MIX DRINK", Vector2(400, 305), Vector2(130, 80), Color("81d1da"))
	_add_station(K.MIX, "MIX DRINK", Vector2(535, 305), Vector2(130, 80), Color("81d1da"))
	_add_station(K.COUNTER, "COUNTER", Vector2(700, 305), Vector2(110, 80), Color("8a9bb0"))
	_add_station(K.SERVE, "SERVE", Vector2(825, 305), Vector2(90, 80), Color("b9a2f4"))
	_add_station(K.TRASH, "TRASH", Vector2(905, 305), Vector2(56, 80), Color("6b6f76"))
	_add_station(K.STEAM, "STEAMER", Vector2(300, 470), Vector2(110, 80), Color("f0c9a0"))
	_add_station(K.COUNTER, "COUNTER", Vector2(700, 570), Vector2(120, 70), Color("8a9bb0"))

## A new room is being made, or the connection is gone: clear the old round.
func _reset_round() -> void:
	for player in characters.values():
		player.queue_free()
	characters.clear()
	role_map.clear()
	meeting_state = "idle"
	bell_calls = 0
	bell_cooldown = 0.0
	bell_release_required.clear()
	meeting_used.clear()
	eliminated.clear()
	connected_players.clear()
	meeting_votes.clear()
	meeting_voters.clear()
	if is_instance_valid(meeting_overlay):
		meeting_overlay.get_parent().hide()
	if is_instance_valid(order_manager):
		order_manager.running = false
		order_manager.set_paused(false)
	if is_instance_valid(customers):
		customers.clear()
	phase = "lobby"
	shift_number = 0
	victory.visible = false
	hud_label.text = ""
	queue_redraw()

func _network_message(msg: Dictionary) -> void:
	match str(msg.get("type", "")):
		"player_joined":
			var id := str(msg.get("playerId", ""))
			connected_players[id] = int(msg.get("number", 1))
			bell_release_required[id] = true
			if not eliminated.has(id):
				_spawn_player(id, int(msg.get("number", 1)))
				if characters.has(id):
					characters[id].display_name = str(msg.get("name", ""))
				if phase == "playing" and characters.has(id):
					characters[id].impostor = role_map.get(id) == "impostor"
					if meeting_state != "idle":
						characters[id].set_physics_process(false)
			if phase != "lobby":
				_send_meeting(id)
		"player_left":
			var id := str(msg.get("playerId", ""))
			connected_players.erase(id)
			if characters.has(id):
				characters[id].queue_free()
				characters.erase(id)
		"game_started":
			_start_round()
		"vote":
			_cast_vote(str(msg.get("playerId", "")), msg.get("target"), int(msg.get("meetingId", -1)))
		"input":
			if phase != "playing" or meeting_state != "idle":
				return
			var id := str(msg.get("playerId", ""))
			if characters.has(id):
				var p = characters[id]
				p.direction = Vector2(float(msg.get("x", 0.0)), float(msg.get("y", 0.0))).limit_length(1.0)
				var pressed: bool = msg.get("action", false) == true
				if not pressed:
					bell_release_required.erase(id)
				p.held_action = pressed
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
	p.position = STARTS[number - 1]
	world.add_child(p)
	characters[id] = p

func _start_round() -> void:
	phase = "playing"
	bell_calls = 0
	bell_cooldown = MEETING_INITIAL_COOLDOWN
	bell_release_required.clear()
	meeting_state = "idle"
	meeting_used.clear()
	eliminated.clear()
	sabotage_cooldown = 0.0
	shift_number += 1
	drinks_by_number.clear()
	sabotage_count = 0
	victory.visible = false
	if customers == null:
		customers = preload("res://scripts/customer_manager.gd").new()
		world.add_child(customers)
		world.move_child(customers, 0) # draw customers under the players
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
		p.position = STARTS[p.player_number - 1]
		p.direction = Vector2.ZERO
		p.held_action = false
		p.last_action = false
		p.held_sabotage = false
		p.last_sabotage = false
		p.set_physics_process(true)
		bell_release_required[id] = true
	NetworkManager.send_message({"type":"assign_roles", "roles":role_map})
	announce("Round started! Make drinks. One player is the impostor.")
	_sync_meeting()

func _process(delta: float) -> void:
	if is_instance_valid(bell_visual):
		bell_visual.visible = phase == "playing"
		bell_visual.call("update_status", bell_cooldown, bell_calls, MEETING_LIMIT, meeting_state != "idle")
	if meeting_state != "idle":
		_tick_meeting(delta)
		queue_redraw()
		return
	if phase != "playing":
		queue_redraw()
		return
	bell_cooldown = maxf(0.0, bell_cooldown - delta)
	event_timer = maxf(0.0, event_timer - delta)
	if not order_manager.paused:
		sabotage_cooldown = maxf(0.0, sabotage_cooldown - delta)
		for st in stations:
			st.tick(delta)
	for id in characters.keys():
		var p = characters[id]
		if p.held_action and not p.last_action and not order_manager.paused:
			if p.position.distance_to(BELL_POSITION) <= BELL_REACH:
				if not bell_release_required.has(id):
					bell_release_required[id] = true
					_call_meeting(str(id))
				if meeting_state != "idle":
					break
			else:
				_interact(p)
		if p.held_sabotage and not p.last_sabotage and p.impostor and not order_manager.paused:
			_sabotage(str(id), p)
		p.last_action = p.held_action
		p.last_sabotage = p.held_sabotage
	hud_label.text = "Drinks served: %d   |   Satisfaction: %d%%   |   Time: %ds   |   %s" % [order_manager.served, order_manager.satisfaction, maxi(0, ceili(order_manager.time_left)), event_message if event_timer > 0 else ""]
	queue_redraw()

func _call_meeting(id: String) -> void:
	if phase != "playing" or meeting_state != "idle" or not characters.has(id) or not connected_players.has(id) or eliminated.has(id):
		return
	if characters[id].position.distance_to(BELL_POSITION) > BELL_REACH:
		return
	if meeting_used.has(id) or bell_calls >= MEETING_LIMIT or bell_cooldown > 0.0 or characters.size() < 2:
		return
	meeting_used[id] = true
	bell_calls += 1
	meeting_id += 1
	meeting_state = "voting"
	meeting_left = MEETING_SECONDS
	meeting_caller = _player_name(characters[id])
	meeting_voters.clear()
	meeting_votes.clear()
	meeting_won = false
	meeting_names.clear()
	for pid in characters:
		meeting_voters[pid] = characters[pid].player_number
		meeting_names[pid] = _player_name(characters[pid])
	_set_meeting_pause(true)
	meeting_overlay.get_parent().show()
	_sync_meeting()

func _set_meeting_pause(value: bool) -> void:
	order_manager.set_paused(value)
	customers.set_paused(value)
	for p in characters.values():
		p.direction = Vector2.ZERO
		p.velocity = Vector2.ZERO
		p.held_action = false
		p.held_sabotage = false
		p.last_action = false
		p.last_sabotage = false
		p.set_physics_process(not value)

func _cast_vote(id: String, target, ballot_id: int) -> void:
	if meeting_state != "voting" or ballot_id != meeting_id or not meeting_voters.has(id) or meeting_votes.has(id):
		return
	if target != null and not meeting_voters.has(str(target)):
		return
	meeting_votes[id] = "skip" if target == null else str(target)
	_sync_meeting()
	if meeting_votes.size() == meeting_voters.size():
		_resolve_meeting()

func _resolve_meeting() -> void:
	var tally: Dictionary = {}
	for target in meeting_votes.values():
		tally[target] = int(tally.get(target, 0)) + 1
	var winner := ""
	for target in tally:
		if target != "skip" and int(tally[target]) * 2 > meeting_voters.size():
			winner = str(target)
	meeting_result = "No one was voted out."
	if not winner.is_empty():
		eliminated[winner] = true
		meeting_result = "%s was voted out." % meeting_names.get(winner, "P%d" % int(meeting_voters[winner]))
		meeting_won = role_map.get(winner) == "impostor"
		if characters.has(winner):
			characters[winner].queue_free()
			characters.erase(winner)
		if meeting_won:
			meeting_result += " The impostor was caught!"
	meeting_state = "result"
	meeting_left = RESULT_SECONDS
	_sync_meeting()

func _tick_meeting(delta: float) -> void:
	meeting_left = maxf(0.0, meeting_left - delta)
	if meeting_state == "voting":
		meeting_overlay.text = "EMERGENCY MEETING — %s\n\nDiscuss and vote on your phones\n%d / %d voted    |    %ds" % [meeting_caller, meeting_votes.size(), meeting_voters.size(), ceili(meeting_left)]
		if meeting_left <= 0.0:
			_resolve_meeting()
	else:
		meeting_overlay.text = "MEETING RESULT\n\n%s\n\n%ds" % [meeting_result, ceili(meeting_left)]
		if meeting_left <= 0.0:
			meeting_state = "idle"
			meeting_overlay.get_parent().hide()
			if meeting_won:
				order_manager.running = false
				_shift_ended(true)
			else:
				bell_cooldown = MEETING_COOLDOWN
				for id in characters:
					bell_release_required[id] = true
				_set_meeting_pause(false)
			_sync_meeting()
	meeting_sync += delta
	if meeting_sync >= 0.5:
		meeting_sync = 0.0
		_sync_meeting()

## The player's chosen name, or "P2" if they didn't set one.
func _player_name(p) -> String:
	return p.display_name if not p.display_name.is_empty() else "P%d" % p.player_number

func _send_meeting(id: String) -> void:
	var candidates: Array = []
	for pid in meeting_voters:
		candidates.append({"id":pid, "number":meeting_voters[pid], "name":meeting_names.get(pid, "")})
	NetworkManager.send_message({"type":"to_player", "playerId":id, "msg":{
		"type":"meeting_state", "state":meeting_state, "meetingId":meeting_id,
		"seconds":ceili(meeting_left), "candidates":candidates,
		"voted":meeting_votes.has(id), "eligible":meeting_voters.has(id) and not eliminated.has(id),
		"canCall":false, # Meetings are started only through map interaction.
		"eliminated":eliminated.has(id), "finished":phase == "finished", "result":meeting_result}})

func _sync_meeting() -> void:
	for id in connected_players:
		_send_meeting(str(id))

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
		drinks_by_number[p.player_number] = int(drinks_by_number.get(p.player_number, 0)) + 1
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
	sabotage_count += 1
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
	for p in characters.values():
		p.direction = Vector2.ZERO
		p.set_physics_process(false)
	customers.stop_shift()
	_sync_meeting()
	var ending := "BARISTAS WIN" if won else "IMPOSTOR WINS"
	hud_label.text = ""
	NetworkManager.send_message({"type":"game_event", "event":ending})
	var players: Array = []
	for p in characters.values():
		players.append({"number": p.player_number, "impostor": p.impostor,
			"stat": sabotage_count if p.impostor else int(drinks_by_number.get(p.player_number, 0))})
	victory.show_result({"won": won, "shift": shift_number, "length": order_manager.shift_length,
		"drinks": order_manager.served, "sabotages": sabotage_count, "players": players})

## Results screen (Play Again): everyone back to the ready-up screen
## in the same room; the next round starts from there like the first one.
func _back_to_lobby() -> void:
	NetworkManager.send_message({"type":"end_round"})
	phase = "lobby"
	victory.visible = false
	lobby.return_to_room()

func _draw() -> void:
	var bg := Color("182c3b")
	draw_rect(Rect2(0, 205, 960, 440), bg)
	draw_rect(Rect2(380, 506, 200, 38), Color("4b6681"))
	for t in TABLES:
		draw_rect(t["rect"], Color("6a4f3a"))
		draw_rect(t["rect"], Color("2f2118"), false, 3.0)
		draw_string(ThemeDB.fallback_font, t["rect"].position + Vector2(6, -6), t["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	_draw_orders()
	_draw_satisfaction_bar()
	draw_string(ThemeDB.fallback_font, Vector2(25, 625), "Move: joystick   |   Interact: combine 2 ingredients in the mixer -> serve the ticket", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)

func _draw_satisfaction_bar() -> void:
	var f := clampf(order_manager.satisfaction / 100.0, 0.0, 1.0)
	var bar := Rect2(20, 692, 300, 16)
	draw_rect(bar, Color("0f1a24"))
	draw_rect(Rect2(bar.position + Vector2(2, 2), Vector2((bar.size.x - 4) * f, bar.size.y - 4)), Color("e06666").lerp(Color("7bd389"), f))
	draw_rect(bar, Color("203144"), false, 2.0)
	draw_string(ThemeDB.fallback_font, bar.position + Vector2(bar.size.x + 10, 13), "SATISFACTION %d%%" % order_manager.satisfaction, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)

func _draw_orders() -> void:
	var x := 20.0
	for order in order_manager.orders:
		var frac: float = clampf(order["left"] / order["patience"], 0.0, 1.0)
		var rect := Rect2(x, 215, 110, 46)
		draw_rect(rect, Color("f4ecd8"))
		draw_rect(Rect2(x, 255, 110.0 * frac, 6), Color("e0524d") if frac < 0.3 else Color("5bbf6a"))
		draw_string(ThemeDB.fallback_font, Vector2(x + 8, 240), str(order["recipe"]), HORIZONTAL_ALIGNMENT_LEFT, 96, 16, Color("1c2636"))
		x += 118.0
