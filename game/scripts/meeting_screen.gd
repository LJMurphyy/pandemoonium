extends Control
## Emergency meeting on the shared screen, following the "Meeting room" and "Meeting result"
## boards of the PandeMOOnium Lobby design. Built in code like lobby.gd and victory.gd.
##
##   open()        the alert: a red banner over the dimmed café ("<name> rang the bell!"),
##                 then the meeting room: a chalkboard with one polaroid per player
##   update()      who has voted (a tick under their photo) and the time left; phones do the voting
##   show_result() the votes are in: each vote as a numbered pip under who it went to
##   close()
##
## The room's background is assets/sprites/meeting/meeting_room.png: board, frame, floor and one
## taped polaroid per player colour. The polaroids are cut out of it when it loads (POLAROIDS), so
## they can be laid out for any number of players; each player's cow goes in their photo and
## their name on the white strip. All lettering is Lilita One, the PandeMOOnium logo's font.

const Palette = preload("res://scripts/map/cafe_palette.gd")
const BACKGROUND := "res://assets/sprites/meeting/meeting_room.png"
## Inside of the chalkboard, in the background image's own pixels.
const BOARD_PX := Rect2i(64, 56, 1015, 411)
## The polaroids in the background image, for player 1-4 (their photos are the player colours):
## the strip of board each one sits in (cut out at load), the paper's centre and its tilt.
const POLAROIDS := [
	{"area": Rect2i(150, 150, 230, 222), "centre": Vector2(291.25, 262.75), "tilt": -2.7},
	{"area": Rect2i(380, 150, 190, 222), "centre": Vector2(474.5, 262.0), "tilt": 3.1},
	{"area": Rect2i(570, 150, 175, 222), "centre": Vector2(658.0, 262.0), "tilt": 0.0},
	{"area": Rect2i(745, 150, 255, 222), "centre": Vector2(840.75, 262.0), "tilt": -5.4},
]
const PAPER_SIZE := Vector2(153, 186)  # a polaroid, untilted, in image px
const PHOTO_SIZE := Vector2(131, 126)  # its photo
const PHOTO_Y := -17.0                 # photo centre below the paper's centre (negative: above)
const NAME_Y := 69.5                   # centre of the white strip under the photo
const NAME_SIZE := Vector2(140, 40)
## The floor in the background image starts at this row (cows stand on it).
const FLOOR_PX := 530
const BELL_ART := preload("res://assets/sprites/stations/emergency_button.png")
const COW_DIR := "res://assets/sprites/player/default/"
const WALK_FRAMES := ["cow_walk_1", "cow_walk_2"]

## Every word on the meeting screens, in the PandeMOOnium logo's font.
const LOGO_FONT := preload("res://assets/fonts/LilitaOne-Regular.ttf")

const CHALK := Color("F4F1E6")
const PEN := Color("2A2420")
const GOLD := Color("FFC531")
const TICK := Color("9FE3A5")
const CIRCLE := Color("FF8A80")
const ALARM := Color("C8102E")
const ALARM_LIGHT := Color("F6B5B8")
const ALARM_DARK := Color("8E0B1E")
const MAROON := Color("5E0712")
const DIM := Color(0.03, 0.02, 0.02, 0.38)

## How long the alert shows before the meeting room.
const ALERT_SECONDS := 2.9
const ROOM_FADE_SECONDS := 0.35
## From open() until the voting board is fully on screen (main.gd holds the countdown till then).
const INTRO_SECONDS := ALERT_SECONDS + ROOM_FADE_SECONDS
const POLAROID_W := 136.0        # paper width on screen; the cut-out art is scaled to it
const RESULT_POLAROID_W := 120.0
const CREW_COW := Vector2(148, 169)
const CREW_STAND := 12.0 # how far above the floor line the crew's art starts (they stand on the floor)

var cow_tex := {}   # frame -> cropped AtlasTexture
var cow_mask := {}  # frame -> mask
var recolor_shader: Shader
var background: Texture2D
var polaroid_art := []     # player 1-4: {"texture", "offset"} (offset: the cut-out's corner in image px)
var board_rect := Rect2() # the chalkboard's inside, on screen
var floor_y := 0.0

var alert: Control
var room: Control
var board: Control      # the chalkboard contents, rebuilt per stage
var crew: Control
var seconds_label: Label
var timer_ring: Control
var status_labels := {} # player id -> "voted" / "thinking..." label

var voters: Dictionary = {} # id -> player number
var names: Dictionary = {}  # id -> name
var caller_id := ""
var total_seconds := 30.0
var seconds_left := 30.0
var crew_cows := {}         # id -> Control

## Draws whatever its callable draws (rings, squiggles, bells), so shapes need no class of their own.
class Drawn extends Control:
	var painter: Callable
	func _draw() -> void:
		painter.call(self)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	recolor_shader = load("res://shaders/player_recolor.gdshader")
	var used := Rect2i()
	var full := {}
	for frame in ["cow_idle"] + WALK_FRAMES:
		full[frame] = load(COW_DIR + frame + ".png")
		cow_mask[frame] = load(COW_DIR + frame + "_mask.png")
		var r: Rect2i = full[frame].get_image().get_used_rect()
		used = r if used.size == Vector2i.ZERO else used.merge(r)
	for frame in full:
		var crop := AtlasTexture.new()
		crop.atlas = full[frame]
		crop.region = Rect2(used)
		cow_tex[frame] = crop
	var img: Image = (load(BACKGROUND) as Texture2D).get_image()
	img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var board_color := img.get_pixelv(BOARD_PX.position + Vector2i(4, 4))
	for p in POLAROIDS:
		var cut := img.get_region(p["area"])
		for y in cut.get_height():
			for x in cut.get_width():
				if cut.get_pixel(x, y).is_equal_approx(board_color):
					cut.set_pixel(x, y, Color(0, 0, 0, 0))
		var kept := cut.get_used_rect()
		polaroid_art.append({"texture": ImageTexture.create_from_image(cut.get_region(kept)),
			"offset": Vector2(p["area"].position + kept.position)})
		img.fill_rect(p["area"], board_color)
	background = ImageTexture.create_from_image(img)

func _screen_size() -> Vector2:
	return get_viewport_rect().size

## Start a meeting: the alert, then the room. `players` is id -> player number, `player_names` id -> name.
func open(caller: String, players: Dictionary, player_names: Dictionary, seconds: float) -> void:
	_clear()
	caller_id = caller
	voters = players.duplicate()
	names = player_names.duplicate()
	total_seconds = seconds
	seconds_left = seconds
	visible = true
	var k := _screen_size() / Vector2(background.get_size())
	board_rect = Rect2(Vector2(BOARD_PX.position) * k, Vector2(BOARD_PX.size) * k)
	floor_y = FLOOR_PX * k.y
	_build_alert()
	_build_room()
	room.modulate.a = 0.0
	var tw := room.create_tween()
	tw.tween_interval(ALERT_SECONDS)
	tw.tween_property(room, "modulate:a", 1.0, ROOM_FADE_SECONDS)
	tw.tween_callback(func(): if is_instance_valid(alert): alert.queue_free())

## Votes so far (voter id -> target id or "skip") and the time left.
func update(votes: Dictionary, seconds: float) -> void:
	seconds_left = seconds
	if is_instance_valid(seconds_label):
		seconds_label.text = str(ceili(seconds))
		timer_ring.queue_redraw()
	for id in status_labels:
		var l: Label = status_labels[id]
		var done := votes.has(id)
		l.text = "✓" if done else ""
		l.add_theme_color_override("font_color", TICK)

## The votes are in. `fired` is the id voted out, or "" for nobody.
func show_result(votes: Dictionary, fired: String, seconds: float) -> void:
	if is_instance_valid(alert):
		alert.queue_free()
	room.modulate.a = 1.0
	board.queue_free()
	board = _board_root()
	var head := _label("THE VOTES ARE IN", LOGO_FONT, 46, CHALK)
	board.add_child(head)
	_write_in(head, 0.15)
	var cols := HBoxContainer.new()
	cols.alignment = BoxContainer.ALIGNMENT_CENTER
	cols.add_theme_constant_override("separation", 22)
	cols.position = Vector2(0, 82)
	cols.size = Vector2(board.size.x, 200)
	board.add_child(cols)
	var targets: Array = _sorted_ids() + ["skip"]
	var voter_order := _sorted_ids()
	for target in targets:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 10)
		col.alignment = BoxContainer.ALIGNMENT_BEGIN
		cols.add_child(col)
		var card := _skip_card(Vector2(104, 117)) if target == "skip" else _polaroid(target, RESULT_POLAROID_W)
		col.add_child(card)
		if target == fired:
			# the red chalk ring, over the card and its votes
			var ring := Drawn.new()
			ring.painter = func(c: Control): _draw_circled(c)
			ring.position = card.custom_minimum_size / 2.0
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(ring)
			ring.modulate.a = 0.0
			ring.create_tween().tween_property(ring, "modulate:a", 1.0, 0.5).set_delay(2.9)
		var pips := HBoxContainer.new()
		pips.alignment = BoxContainer.ALIGNMENT_CENTER
		pips.add_theme_constant_override("separation", 5)
		pips.custom_minimum_size.y = 30
		col.add_child(pips)
		for i in voter_order.size():
			var voter: String = voter_order[i]
			if votes.get(voter, "") == target:
				var pip := _pip(int(voters[voter]))
				pips.add_child(pip)
				_pop_in(pip, 0.8 + i * 0.5)
		if not fired.is_empty() and target != fired:
			col.create_tween().tween_property(col, "modulate:a", 0.35, 0.4).set_delay(3.0)
	var who := _name(fired) if not fired.is_empty() else ""
	var headline := _label("Nobody gets fired." if fired.is_empty() else "%s is FIRED." % who, LOGO_FONT, 36, CHALK)
	headline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	headline.position = Vector2(0, board.size.y - 56)
	headline.size = Vector2(board.size.x, 40)
	board.add_child(headline)
	_rise(headline, 3.3)
	for id in crew_cows:
		if id == fired:
			_walk_off(crew_cows[id], 3.6)
		elif not fired.is_empty():
			_gasp(crew_cows[id], 6.5 + int(voters[id]) * 0.12)

func close() -> void:
	_clear()
	visible = false

func _clear() -> void:
	for c in get_children():
		c.queue_free()
	status_labels.clear()
	crew_cows.clear()

func _sorted_ids() -> Array:
	var ids := voters.keys()
	ids.sort_custom(func(a, b): return int(voters[a]) < int(voters[b]))
	return ids

func _color(id: String) -> Color:
	return Palette.PLAYER_COLORS[clampi(int(voters.get(id, 1)) - 1, 0, 3)]

func _name(id: String) -> String:
	var n: String = names.get(id, "")
	return n if not n.is_empty() else "Player %d" % int(voters.get(id, 1))

# --- the alert ------------------------------------------------------------------

func _build_alert() -> void:
	alert = Control.new()
	alert.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	alert.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(alert)
	var dim := ColorRect.new()
	dim.color = DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	alert.add_child(dim)
	dim.modulate.a = 0.0
	dim.create_tween().tween_property(dim, "modulate:a", 1.0, 0.25).set_delay(0.1)
	var w := _screen_size().x
	# The banner sweeps in from the left and out to the right: `sweep` clips it, `banner`
	# moves the other way while it leaves so it stays put on screen.
	var sweep := Control.new()
	sweep.clip_contents = true
	sweep.position = Vector2(0, 140)
	sweep.size = Vector2(0, 430)
	alert.add_child(sweep)
	var banner := Control.new()
	banner.size = Vector2(w, 430)
	sweep.add_child(banner)
	var tw := sweep.create_tween()
	tw.tween_interval(0.12)
	tw.tween_property(sweep, "size:x", w, 0.34).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN_OUT)
	tw.tween_interval(ALERT_SECONDS - 0.12 - 0.34 - 0.3)
	tw.tween_property(sweep, "position:x", w, 0.3).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(banner, "position:x", -w, 0.3).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)

	var tilt := deg_to_rad(-4.0)
	var band := Node2D.new()
	band.position = Vector2(w / 2.0, 240)
	band.rotation = tilt
	banner.add_child(band)
	band.add_child(_jagged(Vector2(w + 120, 260), 14.0, 26, 1, ALARM))
	var inner := _jagged(Vector2(w + 120, 160), 18.0, 22, 3, ALARM_LIGHT)
	band.add_child(inner)
	# speed streaks across the light band
	for k in 16:
		var streak := ColorRect.new()
		streak.color = Color(ALARM, 0.55) if k % 3 == 0 else Color(1, 1, 1, 0.85)
		streak.size = Vector2(140 + (k * 61) % 260, 3 + (k % 3) * 2)
		var y := -48.0 + (k * 23) % 90 # inside the light band
		streak.position = Vector2(-w, y)
		band.add_child(streak)
		var run := streak.create_tween().set_loops()
		var dur := 0.55 + ((k * 7) % 5) / 10.0
		run.tween_property(streak, "position:x", w, dur).from(-w / 2.0 - 420.0 + (k * 13 % 10) * 60.0)
	for s in [[-20, 96, 300], [520, 80, 380], [140, 372, 340], [640, 352, 300], [380, 100, 120]]:
		var shard := Polygon2D.new()
		shard.color = ALARM_DARK
		shard.polygon = PackedVector2Array([Vector2(0, 7), Vector2(s[2], 0), Vector2(s[2] * 0.92, 14)])
		shard.position = Vector2(s[0], s[1])
		shard.rotation = tilt
		banner.add_child(shard)

	# the caller at the bell
	var caller := Control.new()
	caller.position = Vector2(w / 2.0 - 180, 0)
	caller.size = Vector2(260, 220)
	banner.add_child(caller)
	var cow := _cow(caller_id, Vector2(166, 190))
	cow.position = Vector2(16, 4)
	caller.add_child(cow)
	var press := cow.create_tween().set_loops()
	press.tween_interval(0.7)
	press.tween_property(cow, "position", Vector2(32, 14), 0.2).set_trans(Tween.TRANS_SINE)
	press.tween_property(cow, "position", Vector2(16, 4), 0.3).set_trans(Tween.TRANS_SINE)
	var desk := Panel.new()
	var desk_style := StyleBoxFlat.new()
	desk_style.bg_color = Palette.COUNTER_TOP
	desk_style.border_color = Palette.INK
	desk_style.set_border_width_all(4)
	desk_style.border_width_bottom = 0
	desk_style.corner_radius_top_left = 6
	desk_style.corner_radius_top_right = 6
	desk.add_theme_stylebox_override("panel", desk_style)
	desk.position = Vector2(0, 126)
	desk.size = Vector2(260, 96)
	caller.add_child(desk)
	var face := ColorRect.new()
	face.color = Palette.COUNTER_FACE
	face.position = Vector2(4, 40)
	face.size = Vector2(252, 56)
	desk.add_child(face)
	# the button itself (its art has empty space below it), standing on the countertop
	var bell_art := AtlasTexture.new()
	bell_art.atlas = BELL_ART
	bell_art.region = Rect2(BELL_ART.get_image().get_used_rect())
	var bell := TextureRect.new()
	bell.texture = bell_art
	bell.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bell.stretch_mode = TextureRect.STRETCH_SCALE
	bell.size = bell_art.region.size * 0.5
	var bell_base := Vector2(174, desk.position.y + 24) # on the top, in front of its back edge
	bell.position = bell_base - Vector2(bell.size.x / 2.0, bell.size.y)
	bell.pivot_offset = Vector2(bell.size.x / 2.0, bell.size.y)
	caller.add_child(bell)
	var hit := bell.create_tween().set_loops()
	hit.tween_interval(0.7)
	hit.tween_property(bell, "scale", Vector2(1.08, 0.86), 0.2)
	hit.tween_property(bell, "scale", Vector2.ONE, 0.3)
	_pop_up(caller, 0.3)

	var title := _label("EMERGENCY\nMEETING", LOGO_FONT, 94, CHALK)
	title.add_theme_constant_override("line_spacing", -26)
	title.add_theme_color_override("font_outline_color", MAROON)
	title.add_theme_constant_override("outline_size", 12)
	title.add_theme_color_override("font_shadow_color", MAROON)
	title.add_theme_constant_override("shadow_offset_y", 8)
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 186)
	title.size = Vector2(w, 200)
	banner.add_child(title)
	_slam(title, 0.45)

	var pill := PanelContainer.new()
	var pill_style := StyleBoxFlat.new()
	pill_style.bg_color = _color(caller_id)
	pill_style.set_corner_radius_all(22)
	pill_style.shadow_color = MAROON
	pill_style.shadow_offset = Vector2(0, 5)
	pill_style.content_margin_left = 20
	pill_style.content_margin_right = 20
	pill_style.content_margin_top = 4
	pill_style.content_margin_bottom = 4
	pill.add_theme_stylebox_override("panel", pill_style)
	var said := _label("%s rang the bell!" % _name(caller_id), LOGO_FONT, 22, Color("1A1014"))
	pill.add_child(said)
	banner.add_child(pill)
	pill.rotation = tilt
	pill.position = Vector2(w - 70 - said.get_combined_minimum_size().x - 40, 372)
	_pop_up(pill, 0.95)

## A band with ragged top and bottom edges, centred on its node.
func _jagged(size: Vector2, depth_pct: float, steps: int, seed: int, color: Color) -> Polygon2D:
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for i in steps + 1:
		var x := size.x * i / steps - size.x / 2.0
		var a := float((i * 37 + seed * 11) % 17) / 17.0
		var b := float((i * 53 + seed * 7) % 19) / 19.0
		top.append(Vector2(x, -size.y / 2.0 + a * depth_pct / 100.0 * size.y))
		bottom.insert(0, Vector2(x, size.y / 2.0 - b * depth_pct / 100.0 * size.y))
	var p := Polygon2D.new()
	p.polygon = top + bottom
	p.color = color
	return p

# --- the meeting room -------------------------------------------------------------

func _build_room() -> void:
	room = Control.new()
	room.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(room)
	move_child(room, 0) # under the alert
	var bg := TextureRect.new()
	bg.texture = background
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	room.add_child(bg)
	board = _board_root()

	var title := _label("EMERGENCY MEETING", LOGO_FONT, 50, CHALK)
	timer_ring = Drawn.new()
	timer_ring.custom_minimum_size = Vector2(84, 84)
	timer_ring.painter = func(c: Control):
		var centre := c.size / 2.0
		c.draw_arc(centre, 34, 0, TAU, 48, Color(CHALK, 0.25), 5.0, true)
		var left := clampf(seconds_left / maxf(total_seconds, 0.01), 0.0, 1.0)
		if left > 0.0:
			c.draw_arc(centre, 34, -PI / 2.0, -PI / 2.0 + TAU * left, 48, GOLD, 5.0, true)
	board.add_child(timer_ring)
	seconds_label = _label("", LOGO_FONT, 36, CHALK)
	seconds_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seconds_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seconds_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	timer_ring.add_child(seconds_label)
	board.add_child(title)
	timer_ring.position = Vector2(board.size.x - 84, 0)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	row.position = Vector2(0, 116)
	row.size = Vector2(board.size.x, 190)
	board.add_child(row)
	for id in _sorted_ids():
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 8)
		col.add_child(_polaroid(id, POLAROID_W))
		var status := _label("", LOGO_FONT, 34, TICK)
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(status)
		status_labels[id] = status
		row.add_child(col)
	var skip_col := VBoxContainer.new()
	skip_col.add_child(_skip_card(Vector2(112, 137)))
	row.add_child(skip_col)

	# the crew, standing in front of the board
	crew = Control.new()
	crew.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crew.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.add_child(crew)
	var ids := _sorted_ids()
	var w := _screen_size().x
	for i in ids.size():
		var holder := Control.new()
		holder.size = CREW_COW
		var slot_w := w / ids.size()
		holder.position = Vector2(slot_w * (i + 0.5) - CREW_COW.x / 2.0, floor_y - CREW_STAND)
		crew.add_child(holder)
		var cow := _cow(ids[i], CREW_COW, i % 2 == 1)
		holder.add_child(cow)
		var bob := cow.create_tween().set_loops()
		bob.tween_interval(i * 0.3)
		bob.tween_property(cow, "position:y", -5.0, 0.6).set_trans(Tween.TRANS_SINE)
		bob.tween_property(cow, "position:y", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
		crew_cows[ids[i]] = holder
	update({}, seconds_left)

## A fresh Control over the inside of the chalkboard, with the design's padding.
func _board_root() -> Control:
	var c := Control.new()
	c.position = board_rect.position + Vector2(26, 14)
	c.size = board_rect.size - Vector2(52, 28)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.add_child(c)
	if is_instance_valid(crew):
		room.move_child(c, crew.get_index()) # stay behind the cows
	return c

## A player's polaroid from the background art, `width` px wide on screen: their cow in the
## photo, their name on the white strip, both tilted with the paper.
func _polaroid(id: String, width: float) -> Control:
	var n := clampi(int(voters.get(id, 1)) - 1, 0, 3)
	var spot: Dictionary = POLAROIDS[n]
	var art: Dictionary = polaroid_art[n]
	var s := width / PAPER_SIZE.x
	var tex: Texture2D = art["texture"]
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(tex.get_size()) * s
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper := TextureRect.new()
	paper.texture = tex
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	paper.size = holder.custom_minimum_size
	holder.add_child(paper)
	var centre: Vector2 = (spot["centre"] - art["offset"]) * s
	var tilt := deg_to_rad(spot["tilt"])
	var photo := _tilted(holder, centre + Vector2(0, PHOTO_Y * s).rotated(tilt), PHOTO_SIZE * s, tilt)
	photo.clip_contents = true
	var cow_w := photo.size.x * 0.8
	var cow := _cow(id, Vector2(cow_w, cow_w * 1.5))
	cow.position = Vector2((photo.size.x - cow_w) / 2.0, photo.size.y * 0.06)
	photo.add_child(cow)
	var strip := _tilted(holder, centre + Vector2(0, NAME_Y * s).rotated(tilt), NAME_SIZE * s, tilt)
	var label := _label(_name(id), LOGO_FONT, 20 if width >= POLAROID_W else 18, PEN)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	strip.add_child(label)
	return holder

## A box of `size` centred on `centre` and turned by `tilt` radians, added to `parent`.
func _tilted(parent: Control, centre: Vector2, size: Vector2, tilt: float) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = size
	c.position = centre - size / 2.0
	c.pivot_offset = size / 2.0
	c.rotation = tilt
	parent.add_child(c)
	return c

func _skip_card(size: Vector2) -> Control:
	var card := Drawn.new()
	card.custom_minimum_size = size
	card.painter = func(c: Control):
		var r := Rect2(Vector2(2, 2), c.size - Vector2(4, 4))
		var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for i in 4:
			c.draw_dashed_line(corners[i], corners[(i + 1) % 4], Color(CHALK, 0.7), 3.0, 9.0)
	card.pivot_offset = size / 2.0
	card.rotation = deg_to_rad(1.5)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", -4)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.add_child(box)
	var skip := _label("SKIP", LOGO_FONT, 34, CHALK)
	skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(skip)
	return card

## A numbered circle in the voter's colour.
func _pip(number: int) -> Control:
	var color: Color = Palette.PLAYER_COLORS[clampi(number - 1, 0, 3)]
	var pip := Drawn.new()
	pip.custom_minimum_size = Vector2(30, 30)
	pip.painter = func(c: Control): c.draw_arc(c.size / 2.0, 13.5, 0, TAU, 32, color, 3.0, true)
	var n := _label(str(number), LOGO_FONT, 17, color)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pip.add_child(n)
	pip.pivot_offset = Vector2(15, 15)
	return pip

## The red chalk ring around whoever got voted out (drawn around the control's origin).
func _draw_circled(c: Control) -> void:
	var pts := PackedVector2Array()
	for i in 49:
		var a := -PI / 2.0 + TAU * i / 48.0 * 1.04
		pts.append(Vector2(cos(a) * 92, sin(a) * 104 + sin(a * 3.0) * 2.0))
	c.draw_polyline(pts, CIRCLE, 5.0, true)

# --- cows ---------------------------------------------------------------------

func _cow(id: String, size: Vector2, flip := false, frame := "cow_idle") -> TextureRect:
	var cow := TextureRect.new()
	cow.texture = cow_tex[frame]
	cow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	cow.size = size
	cow.flip_h = flip
	var mat := ShaderMaterial.new()
	mat.shader = recolor_shader
	mat.set_shader_parameter("mask", cow_mask[frame])
	mat.set_shader_parameter("tint", _color(id))
	cow.material = mat
	return cow

## The fired player's cow turns and walks off to the right.
func _walk_off(holder: Control, delay: float) -> void:
	var cow: TextureRect = holder.get_child(0)
	var tw := holder.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func():
		holder.get_parent().move_child(holder, -1) # in front of the others as it passes them
		cow.flip_h = false
		var step := cow.create_tween().set_loops()
		for frame in WALK_FRAMES:
			step.tween_callback(func():
				cow.texture = cow_tex[frame]
				(cow.material as ShaderMaterial).set_shader_parameter("mask", cow_mask[frame]))
			step.tween_interval(0.22))
	tw.tween_property(holder, "position:x", holder.position.x + 1000.0, 2.4)

func _gasp(holder: Control, delay: float) -> void:
	var bubble := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("FFF6E8")
	style.set_corner_radius_all(12)
	style.content_margin_left = 12
	style.content_margin_right = 12
	bubble.add_theme_stylebox_override("panel", style)
	bubble.add_child(_label("!", LOGO_FONT, 28, Color("1A1014")))
	bubble.position = Vector2(holder.size.x / 2.0 - 18, -34)
	holder.add_child(bubble)
	bubble.modulate.a = 0.0
	var tw := bubble.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(bubble, "modulate:a", 1.0, 0.3)
	tw.tween_interval(1.0)
	tw.tween_property(bubble, "modulate:a", 0.0, 0.3)

# --- text and motion ------------------------------------------------------------

func _label(text: String, font: Font, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _pop_up(node: Control, delay: float) -> void:
	node.modulate.a = 0.0
	var y := node.position.y
	var tw := node.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(node, "modulate:a", 1.0, 0.15)
	tw.parallel().tween_property(node, "position:y", y, 0.35).from(y + 70.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _slam(node: Control, delay: float) -> void:
	node.pivot_offset = node.size / 2.0
	node.rotation = deg_to_rad(-4.0)
	node.modulate.a = 0.0
	var tw := node.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(node, "modulate:a", 1.0, 0.1)
	tw.parallel().tween_property(node, "scale", Vector2.ONE, 0.4).from(Vector2(1.7, 1.7)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _pop_in(node: Control, delay: float) -> void:
	node.scale = Vector2.ZERO
	var tw := node.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(node, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _rise(node: Control, delay: float) -> void:
	node.modulate.a = 0.0
	var y := node.position.y
	var tw := node.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(node, "modulate:a", 1.0, 0.4)
	tw.parallel().tween_property(node, "position:y", y, 0.4).from(y + 14.0)

## Chalk being written: the text is revealed left to right.
func _write_in(node: Label, delay: float) -> void:
	node.visible_ratio = 0.0
	node.create_tween().tween_property(node, "visible_ratio", 1.0, 0.7).set_delay(delay)
