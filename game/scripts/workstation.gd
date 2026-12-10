@tool
extends Node2D
## A café station. Place WorkStation.tscn (scenes/map/) in World.tscn and set Kind, Supply Id
## and Art in the Inspector; main.gd finds every station under World/Stations. Stations are
## driven by main.gd: `interact(player, game)` and `tick(delta)`. Counter spaces are made in code
## (one per free counter tile, see world.gd get_counter_spots()).
## @tool only so the editor draws the art; nothing game-related runs in the editor.
const ArtScale = preload("res://scripts/map/art_scale.gd")
const ItemScript = preload("res://scripts/item.gd")
const SERVE_VISUAL_ART = preload("res://assets/sprites/stations/serve_tray.svg")
var _mixer_icon_items: Dictionary = {}

enum Kind { SUPPLY, COUNTER, MIX, SERVE, TRASH, STEAM }
enum State { IDLE, WORKING, DONE }

@export var kind: Kind = Kind.COUNTER:
	set(value):
		kind = value
		queue_redraw()
@export var station_name := ""
## Footprint on the map in px (48 = one tile). Counter tiles under it can't hold items.
@export var size := Vector2(48, 48):
	set(value):
		size = value
		queue_redraw()
## SUPPLY: which ingredient it hands out (an id from item.gd INGREDIENTS).
@export var supply_id := ""
## Machine art: a 192 x 288 artboard whose bottom 192 px is the tile it stands on
## (docs/STYLE_GUIDE.md). Drawn at 0.25 in ART_RECT. Without art, a tinted box is drawn.
@export var art: Texture2D = null:
	set(value):
		art = value
		queue_redraw()
@export var tint := Color.WHITE
var state: int = State.IDLE
var recipes: Array = []          # MIX: every drink it can make
var recipe: Resource = null      # MIX: the drink currently being made
var mix_cold := false            # MIX: that drink is the cold version
var contents: Array[String] = [] # MIX: ingredients added so far
var held = null                  # MIX/STEAM: the finished output waiting to be taken
var items: Array = []            # COUNTER: everything set down here
var capacity := 3                # COUNTER: how many items fit (counter tiles hold 1)
var stand_rects: Array[Rect2] = [] # COUNTER tile: the floor tiles a player must stand on to use it
var outline_rect := Rect2(-24, -24, 48, 48) # COUNTER tile: the area it covers (relative to the tile centre); the item sits in its middle
var reach_extra := 0.0           # targeting: extra px this station can be reached from
## SERVE: drinks waiting on the counter for the customer who ordered them, one per spot.
## Each entry is null or {"drink": item, "customer": customer}. main.gd fills and empties it.
var drink_spots: Array = [null, null]
var work_left := 0.0
## The highlight on the tile a player is about to use (see _draw_highlight()).
const HIGHLIGHT_RIM := Color("8C9BAE")   # light grey-blue, the countertop's shine (as on main)
const HIGHLIGHT_RIM_ALPHA := 0.7
const HIGHLIGHT_LIGHTEN := 0.08          # how much of that goes over the countertop inside the rim
## COUNTER: the countertop to highlight, relative to this node: {"rect", "radii": [tl, tr, br, bl]}
## (main.gd sets it from world.gd counter_top_shape()).
var highlight_shape := {}
var highlighted := false:        # a player is currently targeting this station (main.gd sets it)
	set(value):
		if value != highlighted:
			highlighted = value
			queue_redraw()
## Sabotage: seconds this station stays jammed. While jammed it turns red, refuses every press,
## and anything it's making pauses (nothing is lost); it picks up where it left off afterwards.
var jam_left := 0.0
var jam_total := 1.0
const JAM_RED := Color(0.9, 0.18, 0.18, 0.55) # drawn over a jammed station
const JAM_PUFFS := 6          # steam puffs rising from a jammed station
const JAM_PUFF_SECONDS := 1.4 # how long one puff takes to rise and fade
var _jam_time := 0.0          # drives the steam animation, only runs while jammed
## Where station art is drawn: its 192 x 288 artboard, bottom tile centred on the station (sized in art_scale.gd).
const ART_RECT := ArtScale.STATION_ART_RECT
## Mixer wobble while it runs, and steam puffs over the steamer (see _draw).
const JIGGLE_DEG := 2.0
const JIGGLE_HZ := 2.0
const STEAM_PUFFS := 3
const STEAM_PERIOD := 1.6
## Visible part of each art texture inside ART_RECT (cached; the PNGs have empty margins).
static var _bounds_cache := {}

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if (kind == Kind.MIX or kind == Kind.STEAM) and not Engine.is_editor_hint():
		whir = AudioStreamPlayer.new()
		whir.stream = MIX_SOUND if kind == Kind.MIX else STEAM_SOUND
		whir.volume_db = MIX_DB if kind == Kind.MIX else STEAM_DB
		add_child(whir)

## MIX / STEAM: the machine's sound (assets/audio/mixer.wav and steamer.wav, each the same 3 s the
## job takes). It plays only while someone holds the button, from the point the job has got to,
## and pauses when they let go.
const MIX_SOUND := preload("res://assets/audio/mixer.wav")
const STEAM_SOUND := preload("res://assets/audio/steamer.wav")
const MIX_DB := -4.0
const STEAM_DB := -4.0
const WHIR_LET_GO := 0.08 # no hold for this long = they let go: pause the sound
var whir: AudioStreamPlayer
var _whir_idle := 0.0

func _process(delta: float) -> void:
	if whir == null or not whir.playing or whir.stream_paused:
		return
	_whir_idle += delta
	if _whir_idle > WHIR_LET_GO or state != State.WORKING:
		whir.stream_paused = true

## Keep the motor going for this frame of holding, in step with the drink.
func _whir() -> void:
	if whir == null:
		return
	_whir_idle = 0.0
	var at := clampf(1.0 - work_left / maxf(work_total(), 0.01), 0.0, 1.0) * whir.stream.get_length()
	if not whir.playing:
		whir.play(at)
	elif whir.stream_paused:
		whir.stream_paused = false
		whir.seek(at)

func _whir_stop() -> void:
	if whir != null:
		whir.stop()
		whir.stream_paused = false

## For stations made in code (counter spaces).
func setup(p_kind: int, p_name: String, pos: Vector2, p_size: Vector2, p_tint: Color) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	kind = p_kind
	station_name = p_name
	position = pos
	size = p_size
	tint = p_tint

## Draw this sprite instead of the tinted box. Art is drawn at 4x and shown at 0.25 scale,
## with the counter tile it sits on centered on the station.
func set_art(texture: Texture2D) -> void:
	art = texture
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	queue_redraw()

## Sabotage: jam this station for `seconds`.
func jam(seconds: float) -> void:
	jam_total = maxf(0.1, seconds)
	jam_left = jam_total
	queue_redraw()

func is_jammed() -> bool:
	return jam_left > 0.0

func tick(delta: float) -> void:
	if jam_left > 0.0:
		jam_left = maxf(0.0, jam_left - delta)
		_jam_time += delta
		queue_redraw()
		return # paused while jammed
	# (the mixer and the steamer only move while someone holds the button, see mix_progress)
	queue_redraw()

## Called when a player presses INTERACT within reach. Mutates player.carried.
func interact(player, game) -> void:
	if is_jammed():
		game.announce("P%d: this station is jammed." % player.player_number)
		return
	match kind:
		Kind.SUPPLY:
			if player.carried == null:
				player.carried = ItemScript.from_id(supply_id)
				game.announce("P%d grabbed %s." % [player.player_number, station_name.to_lower()])
			else:
				game.announce("P%d: hands full." % player.player_number)
		Kind.COUNTER:
			if player.carried != null and items.size() < capacity:
				items.append(player.carried)
				player.carried = null
			elif player.carried == null and not items.is_empty():
				player.carried = items.pop_back()
			elif player.carried != null:
				game.announce("P%d: counter is full." % player.player_number)
			else:
				game.announce("P%d: the counter is empty." % player.player_number)
		Kind.TRASH:
			if player.carried != null:
				game.announce("P%d trashed %s." % [player.player_number, player.carried.label])
				player.carried = null
			else:
				game.announce("P%d: nothing to throw away." % player.player_number)
		Kind.MIX:
			_interact_mix(player, game)
		Kind.STEAM:
			_interact_steam(player, game)
		Kind.SERVE:
			if player.carried != null and player.carried.kind == ItemScript.Kind.DRINK:
				if free_drink_spot() == -1:
					game.announce("P%d: the serve counter is full. Wait for a customer to take a drink." % player.player_number)
					return
				var drink = player.carried
				player.carried = null
				game.serve_drink(player, drink, self)
			elif player.carried != null:
				game.announce("P%d: that's not a drink." % player.player_number)
			else:
				game.announce("P%d: nothing to serve." % player.player_number)
	queue_redraw()

## COUNTER tile: is `pos` on one of the floor tiles next to it?
func can_use_from(pos: Vector2) -> bool:
	for r in stand_rects:
		if r.has_point(pos):
			return true
	return false

## SERVE: first empty drink spot, or -1 if the counter is full.
func free_drink_spot() -> int:
	return drink_spots.find(null)

## SERVE: where drink spot `i` is drawn (relative to the station).
func drink_spot_offset(i: int) -> Vector2:
	return Vector2((i - (drink_spots.size() - 1) / 2.0) * 48.0, 0)

## SERVE: put a drink on spot `i` for `customer` to pick up.
func put_drink(i: int, drink, customer) -> void:
	drink_spots[i] = {"drink": drink, "customer": customer}
	queue_redraw()

## SERVE: take the drink off spot `i` (the customer picked it up). Returns the drink or null.
func take_drink(i: int):
	if i < 0 or i >= drink_spots.size() or drink_spots[i] == null:
		return null
	var drink = drink_spots[i]["drink"]
	drink_spots[i] = null
	queue_redraw()
	return drink

func _interact_steam(player, game) -> void:
	match state:
		State.IDLE:
			var loaded := not contents.is_empty()
			if player.carried != null and player.carried.id == "milk" and not loaded:
				# milk goes in and waits: a hold (main.gd) starts the steaming
				contents.append("milk")
				player.carried = null
			elif player.carried != null and player.carried.id == "milk":
				game.announce("P%d: the steamer already has milk." % player.player_number)
			elif player.carried != null:
				game.announce("P%d: the steamer only takes milk." % player.player_number)
			elif loaded:
				player.carried = ItemScript.from_id(contents.pop_back()) # a tap takes the milk back out
			else:
				game.announce("P%d: the steamer needs milk." % player.player_number)
		State.WORKING:
			game.announce("P%d: the steamer is still working." % player.player_number)
		State.DONE:
			if player.carried == null:
				player.carried = held
				held = null
				contents.clear()
				state = State.IDLE
			else:
				game.announce("P%d: hands full. Put that down first." % player.player_number)

func _interact_mix(player, game) -> void:
	match state:
		State.IDLE:
			var c = player.carried
			if c == null:
				if contents.is_empty():
					game.announce("P%d: the mixer is empty. Add an ingredient." % player.player_number)
				else:
					# Take the last ingredient back out, so a wrong one can't block the mixer.
					player.carried = ItemScript.from_id(contents.pop_back())
					game.announce("P%d took the %s back out." % [player.player_number, player.carried.label.to_lower()])
				return
			if c.kind != ItemScript.Kind.INGREDIENT:
				game.announce("P%d: drinks can't go in the mixer." % player.player_number)
				return
			if contents.has(c.id) or _matching_recipe(contents + [c.id], false) == null:
				if c.id == "milk":
					game.announce("P%d: Steam the milk first!" % player.player_number)
				else:
					game.announce("P%d: that doesn't go in any recipe with what's in the mixer." % player.player_number)
				return
			contents.append(c.id)
			player.carried = null
		State.WORKING:
			game.announce("P%d: the mixer is still working." % player.player_number)
		State.DONE:
			if player.carried == null:
				player.carried = held
				held = null
				contents.clear()
				state = State.IDLE
				recipe = null
				game.announce("P%d took the %s." % [player.player_number, player.carried.label])
			else:
				game.announce("P%d: hands full. Put that down first." % player.player_number)

const STEAM_SECONDS := 3.0
const HOLD_BAR_Y := 10.0 # top edge of the hold bar, relative to the station (raise = more negative)

## MIX / STEAM: something is loaded and nobody has started it yet (a full recipe, or milk).
func can_start() -> bool:
	if is_jammed() or state != State.IDLE or contents.is_empty():
		return false
	if kind == Kind.STEAM:
		return contents.has("milk")
	return kind == Kind.MIX and _matching_recipe(contents, true) != null

## MIX / STEAM: can a player hold the button here? (loaded and waiting, or half done)
func can_hold() -> bool:
	return (kind == Kind.MIX or kind == Kind.STEAM) and not is_jammed() and (can_start() or state == State.WORKING)

## How long the whole job takes while the button is held.
func work_total() -> float:
	return recipe.work_seconds if kind == Kind.MIX and recipe != null else STEAM_SECONDS

## Begin the drink in the mixer, or the milk in the steamer. It only moves while the button is held.
func begin_mixing() -> void:
	if kind == Kind.STEAM:
		work_left = STEAM_SECONDS
	else:
		recipe = _matching_recipe(contents, true)
		mix_cold = recipe.is_cold_mix(contents)
		work_left = recipe.work_seconds
	state = State.WORKING
	queue_redraw()

## Add `delta` seconds of holding. Returns true on the frame the job is finished.
## Let go and it just stays where it is, hold again to carry on.
func mix_progress(delta: float) -> bool:
	if (kind != Kind.MIX and kind != Kind.STEAM) or state != State.WORKING or is_jammed():
		return false
	work_left -= delta
	queue_redraw()
	if work_left > 0.0:
		_whir()
		return false
	work_left = 0.0
	_whir_stop() # done: the ding (main.gd) takes over
	state = State.DONE
	held = ItemScript.from_id("steamed_milk") if kind == Kind.STEAM else ItemScript.drink(recipe, mix_cold)
	return true

## A recipe whose hot or cold ingredients are exactly `have` (exact) or a superset of it (partial).
func _matching_recipe(have: Array, exact: bool):
	for r in recipes:
		if r.fits(have, exact):
			return r
	return null

func _draw() -> void:
	_draw_highlight()
	if kind == Kind.SUPPLY:
		if art != null:
			_draw_art()
		else:
			# Small round ingredient pot that sits on a table.
			draw_circle(Vector2.ZERO, size.x / 2.0 - 4, tint)
			draw_arc(Vector2.ZERO, size.x / 2.0 - 4, 0, TAU, 24, Color("203144"), 2.0)
			draw_string(ThemeDB.fallback_font, Vector2(-size.x / 2.0, 4), station_name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, Color("1c2636"))
		if is_jammed():
			draw_circle(Vector2.ZERO, size.x / 2.0 - 4, JAM_RED)
			_draw_jam_bar(Rect2(-size.x / 2.0 + 4, size.x / 2.0, size.x - 8, 5))
			_draw_jam_steam(-30.0 if art != null else -size.y / 2.0)
		return
	var has_art := art != null
	var rect := Rect2(-size / 2.0, size)
	if has_art:
		_draw_art()
	elif kind == Kind.SERVE:
		draw_texture_rect(SERVE_VISUAL_ART, rect, false)
	elif kind == Kind.TRASH:
		_draw_trash_opening(rect)
	elif kind != Kind.COUNTER: # counters are painted tiles now, only their items are drawn
		draw_rect(rect, tint)
		draw_rect(rect, Color("203144"), false, 3.0)
	if is_jammed():
		draw_rect(art_bounds() if has_art else rect, JAM_RED)
	# No name or status text on stations: the art, contents, progress bars and jam overlay say it all.
	var bar_y := 42.0 if has_art else size.y / 2.0 - 16.0
	match kind:
		Kind.MIX:
			_draw_mixer_contents()
			_draw_hold_bar_if_needed(has_art, bar_y)
		Kind.STEAM:
			_draw_mixer_contents() # the milk waiting inside, then the steamed milk
			_draw_hold_bar_if_needed(has_art, bar_y)
		Kind.SERVE:
			for i in drink_spots.size():
				var at := drink_spot_offset(i) + Vector2(0, 6)
				if drink_spots[i] != null:
					drink_spots[i]["drink"].draw_at(self, at + Vector2(0, 10))
		Kind.COUNTER:
			# the item sits in the middle of the outlined area
			for i in range(items.size()):
				var shift := (i - (items.size() - 1) / 2.0) * 26.0
				var h: float = items[i].drawn_rect(Vector2.ZERO, 26.0).size.y
				items[i].draw_at(self, outline_rect.get_center() + Vector2(shift, h / 2.0), 26.0)
	if is_jammed():
		var bar_w := 40.0 if has_art else size.x - 16.0
		_draw_jam_bar(Rect2(-bar_w / 2.0, bar_y if has_art else size.y / 2.0 + 3.0, bar_w, 6))
		_draw_jam_steam(-40.0 if has_art else -size.y / 2.0)
	if held != null:
		held.draw_at(self, Vector2(size.x / 2.0 - 16, 10))

# Live ingredients, drawn with the same item textures as players and order tickets.
func _draw_mixer_contents() -> void:
	if contents.is_empty() and held == null:
		return
	var count := 1 if state == State.DONE and held != null else contents.size()
	var step := minf(23.0, 78.0 / maxf(1.0, float(count)))
	var width := step * count + 8.0
	var panel := Rect2(-width / 2.0, -73, width, 25)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("f4ecd8")
	style.border_color = Color("26313d")
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	draw_style_box(style, panel)
	if state == State.DONE and held != null:
		held.draw_at(self, Vector2(0, -50), 21.0)
		return
	for i in contents.size():
		var id: String = contents[i]
		if not _mixer_icon_items.has(id):
			if not ItemScript.INGREDIENTS.has(id):
				continue
			_mixer_icon_items[id] = ItemScript.from_id(id)
		var x := (float(i) - (float(count) - 1.0) / 2.0) * step
		_mixer_icon_items[id].draw_at(self, Vector2(x, -50), minf(21.0, step - 2.0))

## Mixer and steamer: show the hold bar whenever there is something to hold for.
func _draw_hold_bar_if_needed(has_art: bool, bar_y: float) -> void:
	if not can_hold():
		return
	var frac := 0.0
	if state == State.WORKING:
		frac = clampf(1.0 - work_left / work_total(), 0.0, 1.0)
	# across the middle of the machine itself (art stations draw from y -48 to +24), so it is easy to spot
	_draw_hold_bar(Rect2(-24.0, HOLD_BAR_Y if has_art else bar_y, 48.0, 12.0), frac)

## MIX: the chunky hold-to-mix progress bar: dark rounded track, white outline, bright fill
## that goes from yellow to green as it fills.
func _draw_hold_bar(r: Rect2, frac: float) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color("1c2636")
	track.set_corner_radius_all(6)
	track.border_color = Color.WHITE
	track.set_border_width_all(2)
	draw_style_box(track, r)
	if frac > 0.0:
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color("ffd54a").lerp(Color("5bd36a"), frac)
		fill.set_corner_radius_all(4)
		var inner := r.grow(-3.0)
		draw_style_box(fill, Rect2(inner.position, Vector2(maxf(inner.size.y, inner.size.x * frac), inner.size.y)))

## Trash is an opening in the counter, like Overcooked: a dark hole with a metal rim, set into the tile.
func _draw_trash_opening(rect: Rect2) -> void:
	_draw_opening(rect, Color("6b7280"), Color("15171b"))

func _draw_opening(rect: Rect2, rim_color: Color, hole_color: Color) -> void:
	var rim := StyleBoxFlat.new()
	rim.bg_color = rim_color
	rim.set_corner_radius_all(8)
	rim.border_color = Color("2a2420")
	rim.set_border_width_all(3)
	draw_style_box(rim, rect.grow(-3))
	var hole := StyleBoxFlat.new()
	hole.bg_color = hole_color
	hole.set_corner_radius_all(6)
	draw_style_box(hole, rect.grow(-10))
	draw_rect(Rect2(rect.position + Vector2(14, 12), Vector2(rect.size.x - 28, 3)), Color(1, 1, 1, 0.08))

## Highlight on what a player is about to use: a counter spot's countertop, or a glow around a station.
func _draw_highlight() -> void:
	if not highlighted:
		return
	if kind == Kind.COUNTER:
		# Traces the countertop exactly (its rect and rounded corners), never past it: the granite
		# a shade lighter, inside a light grey-blue rim.
		var rect: Rect2 = highlight_shape.get("rect", outline_rect.grow(-3.0))
		var radii: Array = highlight_shape.get("radii", [0.0, 0.0, 0.0, 0.0])
		_highlight_box(rect, radii, 0.0, Color(HIGHLIGHT_RIM, HIGHLIGHT_LIGHTEN), Color(HIGHLIGHT_RIM, HIGHLIGHT_RIM_ALPHA))
		return
	var glow := Color(1.0, 0.9, 0.4)
	if kind == Kind.SUPPLY and art == null: # supplies with art glow around it, like the mixer
		var radius := size.x / 2.0 - 4
		for i in 6:
			var t := float(i) / 5.0
			draw_circle(Vector2.ZERO, radius + 2.0 + 8.0 * t, Color(glow, 0.16 * (1.0 - t) + 0.02))
		return
	# With art, hug the visible pixels of the sprite (the png has empty margins around the mixer).
	var r := art_bounds() if art != null else Rect2(-size / 2.0, size)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(glow, 0.0)
	box.set_corner_radius_all(8)
	box.shadow_color = Color(glow, 0.55)
	box.shadow_size = 8
	draw_style_box(box, r.grow(1))

## Sabotage: puffs of steam rise from the top of a jammed station, each one growing and fading as it
## goes. `top_y` is where they start (relative to the station). Drawn from time alone, no particles.
func _draw_jam_steam(top_y: float) -> void:
	for i in JAM_PUFFS:
		var phase := fposmod(_jam_time / JAM_PUFF_SECONDS + float(i) / JAM_PUFFS, 1.0) # 0 = just born, 1 = gone
		var sway := sin(_jam_time * 2.5 + float(i) * 2.1) * 4.0 * phase
		var at := Vector2((float(i) - (JAM_PUFFS - 1) / 2.0) * 4.0 + sway, top_y - phase * 34.0)
		var radius := 3.0 + phase * 7.0
		var fade := clampf(1.0 - phase, 0.0, 1.0)
		draw_circle(at, radius + 1.5, Color(0.55, 0.6, 0.7, 0.35 * fade)) # soft edge so it reads on light floors
		draw_circle(at, radius, Color(1.0, 1.0, 1.0, 0.85 * fade))
## `rect` shrunk by `inset` (its corner radii shrink with it), filled and/or with a 2 px border.
func _highlight_box(rect: Rect2, radii: Array, inset: float, fill: Color, border: Color) -> void:
	var box := StyleBoxFlat.new()
	box.draw_center = fill.a > 0.0
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(2 if border.a > 0.0 else 0)
	box.corner_radius_top_left = maxi(0, roundi(radii[0] - inset))
	box.corner_radius_top_right = maxi(0, roundi(radii[1] - inset))
	box.corner_radius_bottom_right = maxi(0, roundi(radii[2] - inset))
	box.corner_radius_bottom_left = maxi(0, roundi(radii[3] - inset))
	box.corner_detail = 12
	box.anti_aliasing = true
	draw_style_box(box, rect.grow(-inset))

## Countdown for a jammed station: full when it's just been jammed, empty when it works again.
func _draw_jam_bar(r: Rect2) -> void:
	draw_rect(r, Color("1c2636"))
	draw_rect(Rect2(r.position, Vector2(r.size.x * jam_left / jam_total, r.size.y)), Color("ff6b6b"))

## The art (no shadow). A working mixer wobbles; a working steamer puffs steam.
func _draw_art() -> void:
	var bounds := art_bounds()
	var working := state == State.WORKING and not Engine.is_editor_hint()
	if working and kind == Kind.MIX:
		var pivot := Vector2(bounds.get_center().x, bounds.end.y)
		var angle := deg_to_rad(JIGGLE_DEG) * sin(Time.get_ticks_msec() / 1000.0 * TAU * JIGGLE_HZ)
		draw_set_transform(pivot, angle, Vector2.ONE)
		draw_texture_rect(art, Rect2(ART_RECT.position - pivot, ART_RECT.size), false)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect(art, ART_RECT, false)
	if working and kind == Kind.STEAM:
		_draw_steam(Vector2(bounds.get_center().x, bounds.position.y))

func _draw_steam(top: Vector2) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for i in STEAM_PUFFS:
		var k := fposmod(t / STEAM_PERIOD + float(i) / STEAM_PUFFS, 1.0) # 0..1 through one puff's life
		var at := top + Vector2((i - 1) * 5.0, -k * 18.0)
		var alpha := sin(k * PI) * 0.85
		draw_circle(at, 4.0 + 3.0 * k, Color(1.0, 0.97, 0.92, alpha))

## The visible pixels of `art` inside ART_RECT, so highlights, shadows and jam overlays hug the
## machine instead of its empty artboard.
func art_bounds() -> Rect2:
	if art == null:
		return ART_RECT
	if not _bounds_cache.has(art):
		var used := Rect2(Vector2.ZERO, art.get_size())
		var img := art.get_image()
		if img != null:
			used = Rect2(img.get_used_rect())
		var k := ART_RECT.size / art.get_size()
		_bounds_cache[art] = Rect2(ART_RECT.position + used.position * k, used.size * k)
	return _bounds_cache[art]
