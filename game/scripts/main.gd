extends Control
## Milestone 2: 2-4 local phone controllers, movement and playable drink loop.
## The lobby screens (create room, roster, start) live in lobby.gd; this script runs the round.
const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const LOBBY_SCRIPT = preload("res://scripts/lobby.gd")
const WORLD_SCENE = preload("res://scenes/World.tscn")
const HUD_SCRIPT = preload("res://scripts/hud.gd")
const VICTORY_SCRIPT = preload("res://scripts/victory.gd")
const WORKSTATION_SCRIPT = preload("res://scripts/workstation.gd")
const ItemScript = preload("res://scripts/item.gd")
const ORDER_MANAGER_SCRIPT = preload("res://scripts/order_manager.gd")
const TARGETING = preload("res://scripts/targeting.gd")
## How long a press with no station in range is remembered. Keep it short (under ~0.25 s),
## or presses go off after the player has changed their mind.
const BUFFER_SECONDS := 0.15
const RECIPES: Array = [
	preload("res://resources/recipes/latte.tres"),
	preload("res://resources/recipes/chai_latte.tres"),
	preload("res://resources/recipes/matcha_latte.tres"),
	preload("res://resources/recipes/vanilla_coffee.tres"),
]
var lobby: Control
const MEETING_SECONDS := 30.0
const RESULT_SECONDS := 8.0 # long enough for the result animation (meeting_screen.gd)
var bell_position := Vector2.ZERO # from World.tscn Markers/MeetingBell (set in _build_world)
const BELL_REACH := 65.0
const MEETING_INITIAL_COOLDOWN := 20.0
const MEETING_COOLDOWN := 30.0
const MEETING_LIMIT := 2
var bell_cooldown := 0.0
var bell_calls := 0
var bell_visual: Node2D
var bell_sfx: AudioStreamPlayer # mixer- or steamer-finished ding (assets/audio/bell.mp3)
var meeting_music: AudioStreamPlayer # plays through an emergency meeting (assets/audio/emergency_meeting.mp3)
var meeting_music_tween: Tween
var round_music: AudioStreamPlayer # in-round music (assets/audio/round_bgm.mp3)
var round_music_tween: Tween
## Music levels are normalized: each track's volume_db brings it to about -21 dBFS (measured
## loudness), so lobby, round and win music all sound equally loud. Re-measure if a track changes.
const ROUND_MUSIC_DB := -2.0 # round_bgm.mp3 measures -18.9 dBFS (quiet start, builds up)
const MEETING_MUSIC_DB := -60.0 # round music fades to this, then pauses through a meeting
const EMERGENCY_MUSIC_DB := 4.0 # emergency_meeting.mp3 measures -25.4 dBFS
const GONG_DB := 0.0 # undertaker_gong.mp3 measures -19.7 dBFS, a touch over the music on purpose
var meeting_state := "idle"
var meeting_id := 0
var meeting_left := 0.0
var meeting_hold := 0.0 # the voting countdown waits this long, while the alert plays
var meeting_voters: Dictionary = {}
var meeting_names: Dictionary = {} # player id -> name shown on ballots and results
var meeting_votes: Dictionary = {}
var meeting_used: Dictionary = {}
var eliminated: Dictionary = {}
var connected_players: Dictionary = {}
var meeting_result := ""
var meeting_caller := ""
var impostor_caught := false # voted out at some meeting this shift; only revealed on the results screen
var meeting_screen: Control # meeting_screen.gd: the alert, the voting board and the result
var gong_sfx: AudioStreamPlayer # the meeting bell (assets/audio/undertaker_gong.mp3)
var meeting_sync := 0.0
## Solo test mode (debug builds only): see _input(). TEMPORARY dev tool, remove before release.
const SOLO_ID := "solo"
var solo := false
var hud: Control # order tickets, points, clock (hud.gd), drawn above the world
var world: Node2D # the World.tscn scene: map, collision, spawns, markers
var characters: Dictionary = {}
var player_names: Dictionary = {} # player id -> the name they typed on their phone (from the server)
var role_map: Dictionary = {}
var phase := "lobby"
var tutorial: Control
var tutorial_armed := false
var tutorial_down := false
var release_gate: Dictionary = {}
var stations: Array = []
var station_users: Dictionary = {} # mixer/steamer -> id of the player who started it (their phone rumbles)
var order_manager: Node
## Sabotage jams the impostor's targeted station: it turns red and can't be used for
## JAM_SECONDS (anything it's making pauses). No points lost directly and no announcement:
## the red station is the only clue, so players have to notice it and work out who was near.
const JAM_SECONDS := 4.0
const SABOTAGE_COOLDOWN := 10.0 # tested solo: 8-12 s felt right
const SERVE_LINGER := 2.5 # seconds a served drink sits on the counter before its customer walks over
## Solo test mode can change these with [ ] and - = to try out different times.
var jam_seconds := JAM_SECONDS
var sabotage_cooldown_total := SABOTAGE_COOLDOWN
var sabotage_cooldown := 0.0
var event_message := "" # last announcement (sent to phones as game_event)
var victory: Control # victory.gd: results screen at the end of a shift
var shift_number := 0
var drinks_by_number: Dictionary = {} # player number -> drinks served this shift
var round_roster: Dictionary = {} # id -> {number, impostor} for everyone who started the shift (voted-out players too)
var sabotage_count := 0
var customers: Node2D # customer_manager.gd (#27), created when the first round starts

func _ready() -> void:
	NetworkManager.message_received.connect(_network_message)
	NetworkManager.disconnected.connect(_reset_round)
	_build_world()
	lobby = LOBBY_SCRIPT.new()
	lobby.connect("create_requested", _reset_round)
	add_child(lobby)
	bell_sfx = AudioStreamPlayer.new()
	bell_sfx.stream = load("res://assets/audio/bell.mp3")
	bell_sfx.max_polyphony = 3 # two machines can finish together
	bell_sfx.volume_db = 6.0 # bell.mp3 is a quiet recording (peak -9.4 dBFS); this sits it just above the music
	add_child(bell_sfx)
	gong_sfx = AudioStreamPlayer.new()
	gong_sfx.stream = load("res://assets/audio/undertaker_gong.mp3")
	gong_sfx.volume_db = GONG_DB
	add_child(gong_sfx)
	meeting_music = AudioStreamPlayer.new()
	meeting_music.stream = load("res://assets/audio/emergency_meeting.mp3")
	add_child(meeting_music)
	var round_stream: AudioStreamMP3 = load("res://assets/audio/round_bgm.mp3")
	round_stream.loop = true
	round_music = AudioStreamPlayer.new()
	round_music.stream = round_stream
	add_child(round_music)
	victory = VICTORY_SCRIPT.new()
	victory.ui = lobby # shares the lobby's fonts and widget helpers
	victory.connect("play_again", _back_to_lobby)
	add_child(victory)
	order_manager = ORDER_MANAGER_SCRIPT.new()
	add_child(order_manager)
	hud.order_manager = order_manager
	hud.recipe_resources = RECIPES
	hud.ui = lobby
	hud.build()
	# The shift always runs to the end of the timer. Baristas win only if they voted the
	# impostor out at some point; otherwise the impostor got away with it.
	order_manager.shift_ended.connect(func(): _shift_ended(impostor_caught))
	for r in RECIPES:
		order_manager.menu.append(r.display_name)
		order_manager.recipes[r.display_name] = r
	set_process(true)
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	meeting_screen = preload("res://scripts/meeting_screen.gd").new()
	layer.add_child(meeting_screen)
	var tutorial_layer := CanvasLayer.new()
	tutorial_layer.layer = 20
	add_child(tutorial_layer)
	tutorial = preload("res://scripts/tutorial.gd").new()
	tutorial.recipes = RECIPES
	tutorial_layer.add_child(tutorial)

func _build_world() -> void:
	world = WORLD_SCENE.instantiate()
	add_child(world)
	# The scene has grey placeholder boxes where cows and tickets go; the game draws the real ones.
	world.get_node("Markers/OrderRail").hide()
	world.get_node("Customers").hide()
	_build_stations()
	bell_position = world.get_meeting_bell_position()
	world.get_node("Markers/MeetingBell").hide() # meeting_bell.gd draws the real bell in its place
	bell_visual = preload("res://scripts/meeting_bell.gd").new()
	bell_visual.position = bell_position
	world.add_child(bell_visual)
	# Announcements, right-aligned under the clock panel (the tickets use the top left).
	hud = HUD_SCRIPT.new()
	hud.rail = world.get_order_rail_rect()
	add_child(hud)

## Code-made stations (the counter spaces); everything else is placed in World.tscn.
func _add_station(kind: int, label: String, pos: Vector2, size: Vector2, tint: Color) -> Node2D:
	var st := Node2D.new()
	st.set_script(WORKSTATION_SCRIPT)
	st.call("setup", kind, label, pos, size, tint)
	world.add_child(st)
	stations.append(st)
	return st

## Stations are WorkStation.tscn instances placed in World.tscn under Stations (kind, ingredient
## and art are set in the Inspector), so adding or moving one needs no code here. Counter space
## comes from the painted counter tiles: see world.gd get_counter_spots().
func _build_stations() -> void:
	var K = WORKSTATION_SCRIPT.Kind
	for st in world.get_stations():
		if st.kind == K.MIX:
			st.recipes = RECIPES
		stations.append(st)
	for spot in world.get_counter_spots():
		var tile := _add_station(K.COUNTER, "", spot["rect"].get_center(), spot["rect"].size, Color.WHITE)
		tile.capacity = 1
		tile.stand_rects.assign(spot["stand"])
		tile.outline_rect = spot["outline"]
		tile.highlight_shape = spot["top"]
		tile.reach_extra = 20.0 # a player can be at the far edge of the neighbouring tile

## The player's body (collider) sits 10 px above the node origin, see player.gd. Pressed against
## a wall below them, the origin ends up a few px inside that wall's tile, but the body is not.
const PLAYER_BODY_OFFSET := Vector2(0, -10)

## A new room is being made, or the connection is gone: clear the old round.
func _reset_round() -> void:
	if is_instance_valid(tutorial):
		tutorial.hide()
	release_gate.clear()
	_fade_round_music(-80.0, 0.0)
	_meeting_music(false)
	for player in characters.values():
		player.queue_free()
	characters.clear()
	role_map.clear()
	meeting_state = "idle"
	bell_calls = 0
	bell_cooldown = 0.0
	meeting_used.clear()
	eliminated.clear()
	connected_players.clear()
	solo = false
	_clear_targets()
	meeting_votes.clear()
	meeting_voters.clear()
	if is_instance_valid(meeting_screen):
		meeting_screen.close()
	if is_instance_valid(order_manager):
		order_manager.running = false
		order_manager.set_paused(false)
	if is_instance_valid(customers):
		customers.clear()
	phase = "lobby"
	if is_instance_valid(order_manager):
		order_manager.orders.clear()
	_reset_stations()
	sabotage_cooldown = 0.0
	shift_number = 0
	victory.visible = false
	hud.set_status_visible(false)

# every station back to empty and ready.
func _reset_stations() -> void:
	for st in stations:
		st.state = WORKSTATION_SCRIPT.State.IDLE
		st.contents.clear()
		st.recipe = null
		st.held = null
		st.items.clear()
		st.drink_spots.fill(null)
		st.jam_left = 0.0
		st.queue_redraw()

func _network_message(msg: Dictionary) -> void:
	match str(msg.get("type", "")):
		"player_joined":
			var id := str(msg.get("playerId", ""))
			connected_players[id] = int(msg.get("number", 1))
			if phase == "tutorial" and int(connected_players[id]) == 1:
				tutorial_armed = false
				tutorial_down = false
			if phase == "playing":
				release_gate[id] = true
			if not eliminated.has(id):
				_spawn_player(id, int(msg.get("number", 1)))
				_remember_name(id, str(msg.get("name", "")))
				if phase == "playing" and characters.has(id):
					characters[id].impostor = role_map.get(id) == "impostor"
					if meeting_state != "idle":
						characters[id].set_physics_process(false)
			if phase != "lobby":
				_send_meeting(id)
		"players": # the roster, with everyone's names
			for entry in msg.get("players", []):
				if entry is Dictionary:
					_remember_name(str(entry.get("id", "")), str(entry.get("name", "")))
		"player_left":
			var id := str(msg.get("playerId", ""))
			if phase == "tutorial" and int(connected_players.get(id, 0)) == 1:
				tutorial_armed = false
				tutorial_down = false
			connected_players.erase(id)
			release_gate.erase(id)
			if characters.has(id):
				characters[id].queue_free()
				characters.erase(id)
			if meeting_state == "voting" and meeting_voters.has(id):
				meeting_voters.erase(id)
				meeting_votes.erase(id)
				meeting_names.erase(id)
				for voter in meeting_votes.keys():
					if meeting_votes[voter] == id:
						meeting_votes.erase(voter)
				if meeting_voters.is_empty() or meeting_votes.size() == meeting_voters.size():
					_resolve_meeting()
				else:
					_sync_meeting()
		"game_started":
			if phase == "lobby":
				_begin_tutorial()
		"vote":
			_cast_vote(str(msg.get("playerId", "")), msg.get("target"), int(msg.get("meetingId", -1)))
		"input":
			var id := str(msg.get("playerId", ""))
			if phase == "tutorial":
				if int(connected_players.get(id, 0)) == 1:
					_tutorial_button(bool(msg.get("action", false)))
				return
			if phase != "playing" or meeting_state != "idle":
				return
			if release_gate.has(id):
				if not bool(msg.get("action", false)) and not bool(msg.get("sabotage", false)):
					release_gate.erase(id)
				else:
					return
			if characters.has(id):
				characters[id].apply_input(msg)

## Customers spawn wanting the generic "drink" (customer_manager.gd placeholder).
## Give each one a real menu item right away (it shows on their ticket).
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
	p.bounds = world.get_play_bounds()
	world.add_child(p)
	characters[id] = p
	p.display_name = str(player_names.get(id, ""))

func _begin_tutorial() -> void:
	phase = "tutorial"
	meeting_state = "idle"
	eliminated.clear()
	meeting_voters.clear()
	meeting_votes.clear()
	meeting_names.clear()
	meeting_result = ""
	_sync_meeting() # clear last-round voting/finished overlays on phones
	tutorial.page = 0
	tutorial.keyboard = solo
	tutorial.owner_present = solo or 1 in connected_players.values()
	tutorial_armed = false
	tutorial_down = false
	tutorial.show()
	tutorial.queue_redraw()
	for p in characters.values():
		p.direction = Vector2.ZERO
		p.clear_presses()
		p.set_physics_process(false)

func _tutorial_button(down: bool) -> void:
	# Require release before the first slide, and advance once per full tap.
	if not tutorial_armed:
		if not down:
			tutorial_armed = true
		return
	if down:
		tutorial_down = true
	elif tutorial_down:
		tutorial_down = false
		if tutorial.page + 1 >= tutorial.SLIDES.size():
			tutorial.hide()
			_start_round()
		else:
			tutorial.page += 1
			tutorial.queue_redraw()

func _start_round() -> void:
	if characters.is_empty():
		return
	release_gate.clear()
	for id in connected_players:
		release_gate[id] = true
	phase = "playing"
	round_music.volume_db = -40.0
	round_music.stream_paused = false # a meeting may have paused it last round
	round_music.play() # from the top each round
	_fade_round_music(ROUND_MUSIC_DB, 1.5)
	station_users.clear()
	bell_calls = 0
	bell_cooldown = MEETING_INITIAL_COOLDOWN
	meeting_state = "idle"
	meeting_used.clear()
	eliminated.clear()
	sabotage_cooldown = 0.0
	shift_number += 1
	drinks_by_number.clear()
	impostor_caught = false
	sabotage_count = 0
	victory.visible = false
	hud.set_status_visible(true)
	if customers == null:
		customers = preload("res://scripts/customer_manager.gd").new()
		var layout: Dictionary = world.get_customer_layout()
		# Customers pick drinks up right in front of the Serve counter's drink spots.
		var serve: Node2D = _serve_station()
		if serve != null:
			var pickup: Array = []
			for i in serve.drink_spots.size():
				pickup.append(Vector2(serve.position.x + serve.drink_spot_offset(i).x, layout["front_y"]))
			layout["pickup"] = pickup
		customers.set_layout(layout)
		customers.y_sort_enabled = true # cows sort with the tables and props in the customer area
		world.add_child(customers)
		customers.child_entered_tree.connect(_on_customer_spawned)
		customers.drink_collected.connect(_on_drink_collected)
	order_manager.start_shift(180.0)
	_reset_stations()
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
		p.clear_presses() # old presses don't go off when round starts
		p.direction = Vector2.ZERO
		p.velocity = Vector2.ZERO
		p.held_action = false
		p.held_sabotage = false
		p.set_physics_process(true) # _shift_ended turned it off
		p.position = world.get_spawn_position(p.player_number)
	round_roster.clear()
	for id in characters.keys():
		round_roster[id] = {"number": characters[id].player_number, "impostor": characters[id].impostor}
	NetworkManager.send_message({"type":"assign_roles", "roles":role_map})
	announce("Round started! Make drinks. One player is the impostor.")
	_sync_meeting()

func _process(delta: float) -> void:
	if phase == "tutorial":
		var present := solo or 1 in connected_players.values()
		if tutorial.owner_present != present:
			tutorial.owner_present = present
			tutorial.queue_redraw()
		if solo:
			_tutorial_button(Input.is_physical_key_pressed(KEY_SPACE))
		return
	if is_instance_valid(bell_visual):
		bell_visual.visible = phase == "playing"
		bell_visual.call("update_status", bell_cooldown, bell_calls, MEETING_LIMIT, meeting_state != "idle" or characters.size() < 2 or connected_players.size() < 2)
	if meeting_state != "idle":
		_tick_meeting(delta)
		queue_redraw()
		return
	if phase != "playing":
		return
	bell_cooldown = maxf(0.0, bell_cooldown - delta)
	if solo:
		_read_solo_keys()
	if not order_manager.paused:
		sabotage_cooldown = maxf(0.0, sabotage_cooldown - delta)
		for st in stations:
			var was: int = st.state
			st.tick(delta)
			if was == WORKSTATION_SCRIPT.State.WORKING and st.state != was and st.kind in [WORKSTATION_SCRIPT.Kind.MIX, WORKSTATION_SCRIPT.Kind.STEAM]:
				bell_sfx.play() # ding: a drink is ready in the mixer, or the milk in the steamer
			if was == WORKSTATION_SCRIPT.State.WORKING and st.state != was:
				_haptic(station_users.get(st, ""), "done") # stop the rumble, little success tap
				station_users.erase(st)
		# A jammed Serve counter also stops customers taking drinks off it until it works again.
		var serve: Node2D = _serve_station()
		if is_instance_valid(customers) and serve != null:
			customers.pickups_paused = serve.is_jammed()
	_update_targets()
	for id in characters.keys():
		var p = characters[id]
		# take both presses every frame so none are saved for later
		var action_pressed: bool = p.take_action_press()
		var sabotage_pressed: bool = p.take_sabotage_press()
		if order_manager.paused:
			continue
		# Emergency bell: in reach and closer than any station = this press rings it.
		if action_pressed and _bell_ready(str(id)) and _bell_wins(p):
			_call_meeting(str(id))
			if meeting_state != "idle":
				break # everyone's frozen for the meeting
			action_pressed = false
		# Input buffer: a press with no target is remembered for BUFFER_SECONDS instead of
		# thrown away, and happens as soon as a station comes in range (Celeste's jump buffering).
		_tick_hold(str(id), p, delta)
		if action_pressed:
			if p.target != null:
				if not _begin_hold(p):
					_interact(str(id), p)
			else:
				p.buffer_press(BUFFER_SECONDS)
		match p.tick_buffer(delta, p.target != null):
			"fire":
				_interact(str(id), p)
			"expired":
				announce("P%d: Move closer to a station." % p.player_number)
		if sabotage_pressed and p.impostor:
			_sabotage(str(id), p)

## The bell takes a press when the player is within reach of it and it's closer than their
## targeted station (so a station right next to the bell still works).
func _bell_ready(id: String) -> bool:
	return phase == "playing" and meeting_state == "idle" and characters.has(id) and connected_players.has(id) and not eliminated.has(id) and not meeting_used.has(id) and bell_calls < MEETING_LIMIT and bell_cooldown <= 0.0 and characters.size() >= 2 and connected_players.size() >= 2

func _bell_wins(p) -> bool:
	var offset: Vector2 = bell_position - (p.position + PLAYER_BODY_OFFSET)
	var d := offset.length()
	if d > BELL_REACH:
		return false
	if p.target == null:
		return true
	var station_offset: Vector2 = p.target.position - (p.position + PLAYER_BODY_OFFSET)
	var bell_score := d - 20.0 * maxf(0.0, p.facing.dot(offset.normalized()))
	var station_score := station_offset.length() - 15.0 * maxf(0.0, p.facing.dot(station_offset.normalized()))
	return bell_score <= station_score

func _call_meeting(id: String) -> void:
	# Solo test (F9): the keyboard player can ring it alone, as often as they like.
	var testing := solo and id == SOLO_ID
	if testing:
		if phase != "playing" or meeting_state != "idle" or not characters.has(id) or eliminated.has(id) or bell_cooldown > 0.0:
			return
	elif not _bell_ready(id):
		return
	if (characters[id].position + PLAYER_BODY_OFFSET).distance_to(bell_position) > BELL_REACH:
		return
	meeting_used[id] = true
	bell_calls += 1
	meeting_id += 1
	meeting_state = "voting"
	meeting_left = MEETING_SECONDS
	meeting_hold = meeting_screen.INTRO_SECONDS
	meeting_caller = _player_name(characters[id])
	meeting_voters.clear()
	meeting_votes.clear()
	meeting_names.clear()
	for pid in characters:
		if not connected_players.has(pid) or eliminated.has(pid):
			continue
		meeting_voters[pid] = characters[pid].player_number
		meeting_names[pid] = _player_name(characters[pid])
	_set_meeting_pause(true)
	meeting_screen.open(id, meeting_voters, meeting_names, MEETING_SECONDS)
	gong_sfx.play()
	_sync_meeting()

func _set_meeting_pause(value: bool) -> void:
	if phase == "playing":
		_pause_round_music(value)
	_meeting_music(value)
	_pause_rumbles(value)
	order_manager.set_paused(value)
	customers.set_paused(value)
	if not value:
		for id in connected_players:
			release_gate[id] = true
	for p in characters.values():
		p.direction = Vector2.ZERO
		p.velocity = Vector2.ZERO
		p.held_action = false
		p.held_sabotage = false
		p.clear_presses()
		p.set_physics_process(not value)

func _cast_vote(id: String, target, ballot_id: int) -> void:
	if meeting_state != "voting" or ballot_id != meeting_id or not connected_players.has(id) or not meeting_voters.has(id) or meeting_votes.has(id):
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
		meeting_result = "%s was voted out." % meeting_names.get(winner, "Player %d" % int(meeting_voters[winner]))
		# Nobody is told whether that was the impostor: the results screen reveals it.
		if role_map.get(winner) == "impostor":
			impostor_caught = true
		if characters.has(winner):
			characters[winner].queue_free()
			characters.erase(winner)
	meeting_state = "result"
	meeting_left = RESULT_SECONDS
	meeting_screen.show_result(meeting_votes, winner, RESULT_SECONDS)
	_sync_meeting()

func _tick_meeting(delta: float) -> void:
	if meeting_state == "voting" and meeting_hold > 0.0:
		meeting_hold -= delta # the alert is still on: the 30 s start once the board shows
	else:
		meeting_left = maxf(0.0, meeting_left - delta)
	if meeting_state == "voting":
		meeting_screen.update(meeting_votes, meeting_left)
		if meeting_left <= 0.0:
			_resolve_meeting()
	elif meeting_left <= 0.0:
		meeting_state = "idle"
		meeting_screen.close()
		bell_cooldown = MEETING_COOLDOWN
		_set_meeting_pause(false)
		_sync_meeting()
	meeting_sync += delta
	if meeting_sync >= 0.5:
		meeting_sync = 0.0
		_sync_meeting()

## The player's chosen name, or "Player 2" if there isn't one (solo test).
func _player_name(p) -> String:
	if not p.display_name.is_empty():
		return p.display_name
	for id in characters:
		if characters[id] == p and not str(player_names.get(id, "")).is_empty():
			return player_names[id]
	return "Player %d" % p.player_number

## Keep a player's name, and put it on their cow if it's spawned.
func _remember_name(id: String, player_name: String) -> void:
	if id.is_empty() or player_name.is_empty():
		return
	player_names[id] = player_name
	if characters.has(id):
		characters[id].display_name = player_name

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

## Pick each player's target station (targeting.gd).
## Runs before presses are handled, so a press always goes to the current target.
func _update_targets() -> void:
	for p in characters.values():
		# Holding a drink: SERVE wins whenever it's in range (so you never trash a finished drink).
		var preferred: Array = []
		if p.carried != null and p.carried.kind == ItemScript.Kind.DRINK:
			preferred = stations.filter(func(st): return st.kind == WORKSTATION_SCRIPT.Kind.SERVE)
		# a counter tile can only be used from the floor tile next to it
		var reachable: Array = stations.filter(func(st): return st.kind != WORKSTATION_SCRIPT.Kind.COUNTER or st.can_use_from(p.position + PLAYER_BODY_OFFSET))
		p.target = TARGETING.pick_target(p.position, p.facing, reachable, p.target, preferred)
	_refresh_highlights()

## Glow every station someone is targeting.
func _refresh_highlights() -> void:
	var targeted: Array = []
	var bell := false
	for p in characters.values():
		if phase == "playing" and meeting_state == "idle" and _bell_wins(p):
			bell = true # the press goes to the bell, not their station
		elif p.target != null:
			targeted.append(p.target)
	for st in stations:
		st.highlighted = targeted.has(st)
	if is_instance_valid(bell_visual):
		bell_visual.highlighted = bell

func _clear_targets() -> void:
	for p in characters.values():
		p.target = null
		p.hold_target = null
		p.hold_time = 0.0
		p.hold_rumbling = false
	_refresh_highlights()

## Solo test mode: a TEMPORARY dev tool so one person can test without phones, the server or a
## second player. Remove it before the release build.
## Only works in debug builds (running from the Godot editor); release exports ignore F9.
## Press F9 in the lobby to start a round with one keyboard player:
## arrows/WASD move, Space = INTERACT, Q = sabotage (the only player is always the impostor).
## Space at the bell calls a meeting (no cooldown, as often as you like); vote with 1-4, or 0 to skip.
## Press F9 again to stop and go back to the lobby.
## Tuning sabotage while in solo: [ and ] change how long a station stays jammed,
## - and = change the sabotage cooldown. Changes last until the game is closed.
func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if not OS.is_debug_build():
		return
	match event.physical_keycode:
		KEY_F9:
			if solo:
				_end_solo()
			elif phase == "lobby":
				_start_solo()
		KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
			if solo:
				jam_seconds = clampf(jam_seconds + (1.0 if event.physical_keycode == KEY_BRACKETRIGHT else -1.0), 1.0, 30.0)
				_announce_tuning()
		KEY_MINUS, KEY_EQUAL:
			if solo:
				sabotage_cooldown_total = clampf(sabotage_cooldown_total + (2.0 if event.physical_keycode == KEY_EQUAL else -2.0), 2.0, 60.0)
				sabotage_cooldown = minf(sabotage_cooldown, sabotage_cooldown_total)
				_announce_tuning()
		KEY_0, KEY_1, KEY_2, KEY_3, KEY_4: # solo meeting: 1-4 votes for that player, 0 skips
			if solo and meeting_state == "voting":
				var number := int(event.physical_keycode - KEY_0)
				var target = null
				for pid in meeting_voters:
					if int(meeting_voters[pid]) == number:
						target = pid
				if number == 0 or target != null:
					_cast_vote(SOLO_ID, target, meeting_id)
		KEY_F10, KEY_F11: # jump straight to the Baristas Win / Impostor Wins screen
			if solo and phase == "playing":
				order_manager.running = false
				_shift_ended(event.physical_keycode == KEY_F10)

func _announce_tuning() -> void:
	announce("Tuning: jam %ds ([ ])  |  sabotage cooldown %ds (- =)" % [int(jam_seconds), int(sabotage_cooldown_total)])

func _start_solo() -> void:
	solo = true
	lobby.visible = false
	lobby._fade_music(false)
	_spawn_player(SOLO_ID, 1)
	_begin_tutorial()
	bell_cooldown = 0.0 # the bell works right away when testing
	announce("Solo: WASD move, Space interact (and ring the bell), Q sabotage, 1 or 0 vote/skip in a meeting, [ ] jam time, - = cooldown, F10/F11 win screens, F9 quit.")

func _end_solo() -> void:
	if is_instance_valid(tutorial):
		tutorial.hide()
	solo = false
	_fade_round_music(-80.0, 0.8)
	order_manager.running = false
	order_manager.orders.clear()
	if is_instance_valid(customers):
		customers.clear()
	_reset_stations()
	_clear_targets()
	if characters.has(SOLO_ID):
		characters[SOLO_ID].queue_free()
		characters.erase(SOLO_ID)
	phase = "lobby"
	victory.visible = false
	hud.set_status_visible(false)
	lobby.visible = true
	lobby._fade_music(true)

## Keyboard -> the same input a phone sends, so presses go through apply_input()
## (quick taps, the input buffer and targeting all behave exactly like on a phone).
func _read_solo_keys() -> void:
	var p = characters.get(SOLO_ID)
	if p == null:
		return
	var right := float(Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D))
	var left := float(Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A))
	var down := float(Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S))
	var up := float(Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W))
	p.apply_input({"x": right - left, "y": down - up,
		"action": Input.is_physical_key_pressed(KEY_SPACE),
		"sabotage": Input.is_physical_key_pressed(KEY_Q)})

## Mixing is HOLD-to-mix, like chopping in Overcooked: hold INTERACT next to a mixer that has a full
## recipe in it and the progress bar fills. Let go and it pauses where it is, hold again to carry
## on. A quick tap (under TAP_SECONDS) on a waiting mixer takes the last ingredient back out
## instead, so a wrong ingredient is easy to fix. Phones send "button held" with every input,
## and the keyboard test uses Space.
const TAP_SECONDS := 0.2

## An empty-handed press on a mixer that can be held starts a hold instead of acting right away.
func _begin_hold(p) -> bool:
	var st = p.target
	if st == null or p.carried != null or not st.can_hold():
		return false
	p.hold_target = st
	p.hold_time = 0.0
	p.hold_rumbling = false
	return true

## Stop holding. The mixer keeps its progress. `quiet` skips the rumble-stop (the "done" tap
## already stops it).
## The mixer rumbles firmly, the steamer softly.
func _hold_rumble(st) -> String:
	return "rumble" if st.kind == WORKSTATION_SCRIPT.Kind.MIX else "rumble_soft"

func _end_hold(id: String, p, quiet := false) -> void:
	if p.hold_rumbling and not quiet:
		_haptic(id, "rumble_stop")
	p.hold_target = null
	p.hold_time = 0.0
	p.hold_rumbling = false

func _tick_hold(id: String, p, delta: float) -> void:
	var st = p.hold_target
	if st == null:
		return
	if not is_instance_valid(st) or p.target != st or p.carried != null or not st.can_hold():
		_end_hold(id, p) # walked away, or something changed: cancel
		return
	if not p.held_action:
		var was_tap: bool = st.state == WORKSTATION_SCRIPT.State.IDLE and p.hold_time < TAP_SECONDS
		_end_hold(id, p)
		if was_tap:
			_interact(id, p) # a tap, not a hold: take the last ingredient back out
		return
	p.hold_time += delta
	if st.state == WORKSTATION_SCRIPT.State.IDLE:
		if p.hold_time < TAP_SECONDS:
			return
		st.begin_mixing()
	if not p.hold_rumbling:
		p.hold_rumbling = true
		_haptic(id, _hold_rumble(st), st.work_left) # the phone rumbles for as long as they hold
	if st.mix_progress(delta):
		bell_sfx.play() # ding: a drink is ready in the mixer, or the milk in the steamer
		_haptic(id, "done")
		_end_hold(id, p, true)

func _interact(id: String, p) -> void:
	var station = p.target
	if station == null:
		announce("P%d: Move closer to a station." % p.player_number)
		return
	var machine: bool = station.kind == WORKSTATION_SCRIPT.Kind.MIX or station.kind == WORKSTATION_SCRIPT.Kind.STEAM
	var before := [p.carried, station.state, station.contents.size()]
	station.interact(p, self)
	if before == [p.carried, station.state, station.contents.size()]:
		return # nothing happened, no haptic
	if machine and station.state == WORKSTATION_SCRIPT.State.WORKING:
		# Started mixing/steaming: this phone rumbles until it's done (the steamer more softly).
		station_users[station] = id
		var kind := "rumble" if station.kind == WORKSTATION_SCRIPT.Kind.MIX else "rumble_soft"
		_haptic(id, kind, station.work_left)
	else:
		_haptic(id, "click") # picked up, put down, added an ingredient, took the drink

## A haptic on one phone. The phone page maps `kind` (click, rumble, rumble_soft, done, rumble_stop, light, medium,
## heavy, success, warning, ...) to native haptics in the iOS app, or a vibrate on Android.
## `seconds` is how long a rumble lasts.
func _haptic(id: String, kind: String, seconds := 0.0) -> void:
	if id.is_empty():
		return
	NetworkManager.send_message({"type":"to_player", "playerId":id, "msg":{"type":"haptic", "kind":kind, "seconds":seconds}})

## Meetings freeze the machines: stop their rumbles, and pick them back up after.
func _pause_rumbles(paused: bool) -> void:
	for st in station_users.keys():
		if paused:
			_haptic(station_users[st], "rumble_stop")
		elif st.state == WORKSTATION_SCRIPT.State.WORKING:
			_haptic(station_users[st], "rumble" if st.kind == WORKSTATION_SCRIPT.Kind.MIX else "rumble_soft", st.work_left)
	# players holding a mixer: their rumble stops for the meeting and carries on after
	for id in characters.keys():
		var p = characters[id]
		if p.hold_rumbling:
			if paused:
				_haptic(str(id), "rumble_stop")
			elif is_instance_valid(p.hold_target):
				_haptic(str(id), _hold_rumble(p.hold_target), p.hold_target.work_left)

## Called by the SERVE station when a player puts a drink down (it has checked there's a free
## drink spot). The serve counts right away; the drink then waits on the counter until the
## customer who ordered it walks up and takes it. A drink nobody ordered is thrown away.
func serve_drink(p, drink, station = null) -> void:
	var order: Dictionary = order_manager.serve_order(drink.recipe, drink.cold)
	if order.is_empty():
		announce("P%d served a drink nobody ordered." % p.player_number)
		return
	drinks_by_number[p.player_number] = int(drinks_by_number.get(p.player_number, 0)) + 1
	announce("P%d served a %s! +%d" % [p.player_number, drink.label, order_manager.SERVED_POINTS])
	var customer = order["customer"]
	if station == null or not is_instance_valid(customer) or not is_instance_valid(customers):
		return
	var slot: int = station.free_drink_spot()
	if slot == -1:
		return
	station.put_drink(slot, drink, customer)
	# let the drink sit on the counter for a moment before the customer comes to take it
	get_tree().create_timer(SERVE_LINGER).timeout.connect(func():
		if phase == "playing" and is_instance_valid(customer) and is_instance_valid(customers) \
				and is_instance_valid(station) and station.drink_spots[slot] != null \
				and station.drink_spots[slot]["customer"] == customer:
			customers.collect(customer, slot))

## A customer reached the Serve counter: hand them their drink off the counter.
func _on_drink_collected(customer, slot: int) -> void:
	var serve: Node2D = _serve_station()
	if serve == null:
		return
	var drink = serve.take_drink(slot)
	if drink != null:
		customer.carrying = drink

func _serve_station() -> Node2D:
	for st in stations:
		if st.kind == WORKSTATION_SCRIPT.Kind.SERVE:
			return st
	return null

## Impostor-only feedback stays private (no public "recharging" hint that would give them away):
## the impostor's phone gets the cooldown and shows it on the Sabotage button.
## Jams the station the impostor is targeting (see JAM_SECONDS). Quiet on purpose: no announcement.
## Solo mode has no phone to show the cooldown, so it says on screen why nothing happened.
func _sabotage(id: String, p) -> void:
	if sabotage_cooldown > 0.0:
		_send_cooldown(id)
		if solo:
			announce("Sabotage recharging: %ds" % ceili(sabotage_cooldown))
		return
	var station = p.target
	if station == null or station.is_jammed():
		if solo:
			announce("Nothing in range to sabotage." if station == null else "That station is already jammed.")
		return
	station.jam(jam_seconds)
	sabotage_cooldown = sabotage_cooldown_total
	sabotage_count += 1
	_send_cooldown(id)

func _send_cooldown(id: String) -> void:
	NetworkManager.send_message({"type":"to_player", "playerId":id,
		"msg":{"type":"sabotage_cooldown", "seconds":sabotage_cooldown, "total":sabotage_cooldown_total}})

func announce(message: String) -> void:
	event_message = message
	NetworkManager.send_message({"type":"game_event", "event":message})

## Fade the round music to `db` over `seconds`; fading to -80 stops it.
func _fade_round_music(db: float, seconds: float) -> void:
	if round_music == null:
		return
	if round_music_tween:
		round_music_tween.kill()
	if seconds <= 0.0:
		round_music.volume_db = db
		if db <= -80.0:
			round_music.stop()
		return
	round_music_tween = create_tween()
	round_music_tween.tween_property(round_music, "volume_db", db, seconds)
	if db <= -80.0:
		round_music_tween.tween_callback(round_music.stop)

## Emergency meeting music: starts from the top once the meeting room shows, fades out when it ends.
## A meeting: the round music fades out quickly and pauses where it is; when the meeting is
## over it carries on from that spot.
func _pause_round_music(paused: bool) -> void:
	if round_music == null:
		return
	if round_music_tween:
		round_music_tween.kill()
	round_music_tween = create_tween()
	if paused:
		round_music_tween.tween_property(round_music, "volume_db", MEETING_MUSIC_DB, 0.4)
		round_music_tween.tween_callback(func(): round_music.stream_paused = true)
	else:
		round_music.stream_paused = false
		round_music_tween.tween_property(round_music, "volume_db", ROUND_MUSIC_DB, 0.6)

func _meeting_music(on: bool) -> void:
	if meeting_music == null:
		return
	if meeting_music_tween:
		meeting_music_tween.kill()
	if on:
		# after the gong and the alert (meeting_screen.gd), when the meeting room shows
		meeting_music_tween = create_tween()
		meeting_music_tween.tween_interval(meeting_screen.ALERT_SECONDS)
		meeting_music_tween.tween_callback(func():
			meeting_music.volume_db = EMERGENCY_MUSIC_DB
			meeting_music.play())
	elif meeting_music.playing:
		meeting_music_tween = create_tween()
		meeting_music_tween.tween_property(meeting_music, "volume_db", -40.0, 0.8)
		meeting_music_tween.tween_callback(meeting_music.stop)

func _shift_ended(won: bool) -> void:
	phase = "finished"
	_fade_round_music(-80.0, 0.8) # the win music takes over
	_meeting_music(false)
	_pause_rumbles(true)
	station_users.clear()
	_clear_targets()
	for p in characters.values():
		p.direction = Vector2.ZERO
		p.set_physics_process(false)
	customers.stop_shift()
	_sync_meeting()
	var ending := "BARISTAS WIN" if won else "IMPOSTOR WINS"
	hud.set_status_visible(false)
	NetworkManager.send_message({"type":"game_event", "event":ending})
	# Everyone who started the shift gets a card, including anyone voted out.
	var players: Array = []
	for id in round_roster:
		var r: Dictionary = round_roster[id]
		players.append({"number": r["number"], "impostor": r["impostor"], "voted_out": eliminated.has(id),
			"stat": sabotage_count if r["impostor"] else int(drinks_by_number.get(r["number"], 0))})
	victory.show_result({"won": won, "shift": shift_number, "length": order_manager.shift_length,
		"drinks": order_manager.served, "sabotages": sabotage_count, "players": players,
		"points": order_manager.points, "stars": order_manager.stars_for(order_manager.points)})

## Results screen (Play Again): everyone back to the ready-up screen
## in the same room; the next round starts from there like the first one.
func _back_to_lobby() -> void:
	if solo:
		_end_solo()
		return
	NetworkManager.send_message({"type":"end_round"})
	phase = "lobby"
	victory.visible = false
	lobby.return_to_room()
