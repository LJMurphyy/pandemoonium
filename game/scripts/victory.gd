extends Control
## End-of-shift results screen ("Baristas Win!" / "Impostor Wins!"), following the
## "Victory" boards of the PandeMOOnium Lobby design. Built in code like lobby.gd and
## reuses the lobby's fonts and widget helpers (passed in as `ui`).
## Main calls show_result(); Play Again emits play_again, Back to lobby emits back_to_lobby.

signal play_again
signal back_to_lobby

const PLAYER_COLORS := [Color("ffbd69"), Color("72d6ba"), Color("8eafff"), Color("ff8ab0")]
const CREAM := Color("FFF6E8")
const RED := Color("FF6B5B")
const GOLD := Color("FFC531")
const GOLD_LEDGE := Color("C98F00")
const NAVY := Color("0A1F44")
const THEMES := {
	"baristas": {"bg": Color("0B2350"), "panel": Color("16397A"), "shadow": Color("04112B"), "accent": GOLD,
		"muted": Color("A9B8D6"), "line": Color("2E5296"), "ray": Color(1.0, 0.77, 0.19, 0.08)},
	"impostor": {"bg": Color("2B0F2E"), "panel": Color("451A47"), "shadow": Color("12040F"), "accent": RED,
		"muted": Color("D9B3D3"), "line": Color("6A2D66"), "ray": Color(1.0, 0.42, 0.36, 0.09)},
}
const CONFETTI_COLORS := [Color("ffbd69"), Color("72d6ba"), Color("8eafff"), Color("ff8ab0"), GOLD, CREAM]
const COW_FRAMES := ["cow_walk_1", "cow_walk_2"] # the winners' dance
const COW_DIR := "res://assets/sprites/player/default/"
const COW_SIZE := Vector2(123, 141)
const CARD_WIDTH := 212.0
const STAR_PATH := "res://assets/sprites/hud/star.png"
const STAR_POINTS := [50, 150, 250] # same as order_manager.gd # four cards fill the 960 px base width exactly
const CROWN_SVG := """<svg xmlns="http://www.w3.org/2000/svg" width="58" height="40" viewBox="0 0 58 40"><path d="M5 34 L3 9 L17 20 L29 4 L41 20 L55 9 L53 34 Z" fill="#FFC531" stroke="#3A2300" stroke-width="3.5" stroke-linejoin="round"/><circle cx="29" cy="24" r="4" fill="#FF8AB0"/><rect x="5" y="31" width="48" height="6" rx="3" fill="#C98F00"/></svg>"""

var ui # lobby.gd instance: fonts and _label/_box/_button helpers
var cow_tex := {} # frame name -> cropped AtlasTexture
var cow_mask := {} # frame name -> mask texture (full size; shader UVs are in full-texture space)
var recolor_shader: Shader
var dancers: Array[TextureRect] = []
var dance_frame := 0
var dance_timer := 0.0
var music: AudioStreamPlayer # win music, looped while the results are up
var music_tween: Tween
## Music levels are normalized: each track's volume_db brings it to about -21 dBFS (measured
## loudness), so lobby, round and win music all sound equally loud. Re-measure if a track changes.
const MUSIC_DB := {true: -8.5, false: -6.0} # impostor_win -12.5 dBFS, baristas_win -14.9 dBFS
const WIN_MUSIC := {true: "res://assets/audio/impostor_win.mp3", false: "res://assets/audio/baristas_win.mp3"}


## Spinning sunburst behind the title.
class Rays extends Node2D:
	var color := Color.WHITE
	func _draw() -> void:
		for i in 20:
			var a := deg_to_rad(i * 18.0)
			var b := deg_to_rad(i * 18.0 + 9.0)
			draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a) * 900.0, Vector2.from_angle(b) * 900.0]), color)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	music = AudioStreamPlayer.new()
	add_child(music)
	visibility_changed.connect(func(): if not visible: _fade_out_music())
	recolor_shader = load("res://shaders/player_recolor.gdshader")
	# Crop every frame to the same box (the union of their used areas) so the dance doesn't jitter.
	var used := Rect2i()
	var full := {}
	for frame_name in ["cow_idle"] + COW_FRAMES:
		var tex: Texture2D = load(COW_DIR + frame_name + ".png")
		full[frame_name] = tex
		cow_mask[frame_name] = load(COW_DIR + frame_name + "_mask.png")
		var r := tex.get_image().get_used_rect()
		used = r if used.size == Vector2i.ZERO else used.merge(r)
	for frame_name in full:
		var crop := AtlasTexture.new()
		crop.atlas = full[frame_name]
		crop.region = Rect2(used)
		cow_tex[frame_name] = crop


func _process(delta: float) -> void:
	if not visible or dancers.is_empty():
		return
	dance_timer += delta
	if dance_timer >= 0.22: # two walk frames, 0.44 s per loop like the design
		dance_timer = 0.0
		dance_frame = 1 - dance_frame
		var frame_name: String = COW_FRAMES[dance_frame]
		for cow in dancers:
			cow.texture = cow_tex[frame_name]
			(cow.material as ShaderMaterial).set_shader_parameter("mask", cow_mask[frame_name])


## result = {won: bool, shift: int, length: float, drinks: int, sabotages: int, points: int, stars: int,
##           players: [{number: int, impostor: bool, voted_out: bool, stat: int}]}
func show_result(result: Dictionary) -> void:
	for child in get_children():
		if child != music:
			child.queue_free()
	dancers.clear()
	var impostor_won: bool = not result.get("won", true)
	var t: Dictionary = THEMES["impostor" if impostor_won else "baristas"]
	var players: Array = result.get("players", [])
	players.sort_custom(func(a, b): return a["number"] < b["number"])
	var impostor_number := 0
	for p in players:
		if p["impostor"]:
			impostor_number = p["number"]
	# Crown: the barista who served the most drinks, whoever won (ties go to the lower
	# player number; no crown if nobody served anything).
	var mvp := -1
	var best := 0
	for p in players:
		if not bool(p["impostor"]) and int(p["stat"]) > best:
			best = int(p["stat"])
			mvp = p["number"]

	var bg := ColorRect.new()
	bg.color = t["bg"]
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var rays := Rays.new()
	rays.color = t["ray"]
	rays.position = Vector2(size.x / 2.0, 280) # design: 1400 px disc centred at (480, 280)
	resized.connect(func(): if is_instance_valid(rays): rays.position.x = size.x / 2.0)
	rays.modulate.a = 0.0
	add_child(rays)
	_tween(rays, "modulate:a", 1.0, 1.0, 0.0)
	var spin := rays.create_tween().set_loops()
	spin.tween_property(rays, "rotation", TAU, 48.0).from(0.0)
	add_child(_confetti(8 + int(result.get("stars", 0)) * 8))

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [["left", 32], ["top", 24], ["right", 32], ["bottom", 24]]:
		margin.add_theme_constant_override("margin_" + side[0], side[1])
	add_child(margin)
	var col: VBoxContainer = ui._vbox(0)
	margin.add_child(col)

	# Header: logo + "Shift complete" pill (40 px tall)
	var header: HBoxContainer = ui._hbox(16)
	header.custom_minimum_size.y = 40
	col.add_child(header)
	var logo: Label = ui._label("PandeMOOnium", ui.f_title, 30, CREAM, 4)
	logo.add_theme_color_override("font_shadow_color", t["shadow"])
	logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	logo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(logo)
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", ui._pad(ui._box(t["panel"], 19), 16, 0))
	pill.custom_minimum_size.y = 38
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pill_label: Label = ui._label("Shift complete", ui.f_semi, 17, t["muted"])
	pill_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pill.add_child(pill_label)
	header.add_child(pill)

	# Kicker, title, subtitle
	var kicker_font: FontVariation = ui.f_bold.duplicate() # keeps the 700 weight
	kicker_font.spacing_glyph = 3 # letter-spacing .16em at 17 px
	var kicker: Label = ui._centered(ui._label("THE SABOTEUR GOT AWAY" if impostor_won else "THE SABOTEUR WAS EXPOSED", kicker_font, 17, t["accent"]))
	col.add_child(kicker)
	var title: Label = ui._centered(ui._label("Impostor Wins!" if impostor_won else "Baristas Win!", ui.f_title, 78, t["accent"], 7))
	title.add_theme_color_override("font_shadow_color", t["shadow"])
	col.add_child(title)
	var saboteur := "Player %d" % impostor_number if impostor_number > 0 else "The saboteur"
	var subtitle: Label = ui._centered(ui._label(
		("%s sabotaged the whole shift and nobody caught on." % saboteur) if impostor_won
		else ("The team voted out %s, the saboteur." % saboteur), ui.f_semi, 20, CREAM))
	col.add_child(_spaced(subtitle, 8))

	# Stars: 50 / 150 / 250, the middle one bigger; each has a dark base, earned ones pop in on top.
	var points := int(result.get("points", 0))
	var stars_row: HBoxContainer = ui._hbox(26)
	stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_spaced(stars_row, 14))
	var star_tex: Texture2D = load(STAR_PATH)
	for i in 3:
		var at: int = STAR_POINTS[i]
		var earned := points >= at
		var star_size := 112.0 if i == 1 else 96.0
		var slot: VBoxContainer = ui._vbox(4)
		slot.alignment = BoxContainer.ALIGNMENT_END
		stars_row.add_child(slot)
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(star_size, star_size)
		holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		slot.add_child(holder)
		var base: TextureRect = ui._pic(star_tex, Vector2(star_size, star_size))
		base.size = Vector2(star_size, star_size)
		base.material = _gray_material(0.42)
		base.modulate.a = 0.85
		holder.add_child(base)
		_slot_in(holder, 0.9 + i * 0.1)
		if earned:
			var gold: TextureRect = ui._pic(star_tex, Vector2(star_size, star_size))
			gold.size = Vector2(star_size, star_size)
			gold.pivot_offset = gold.size / 2.0
			holder.add_child(gold)
			_earn(gold, 1.5 + i * 0.45)
		var at_label: Label = ui._centered(ui._label(str(at), ui.f_mono, 15, Color("FFD23F") if earned else t["muted"]))
		slot.add_child(at_label)

	# Score: counts up from 0 (starts at 1.0 s, 1.3 s ease-out).
	var score_row: HBoxContainer = ui._hbox(8)
	score_row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_spaced(score_row, 6))
	var score_label: Label = ui._label("0", ui.f_title, 40, CREAM)
	score_row.add_child(score_label)
	var pts_label: Label = ui._label("pts", ui.f_title, 22, t["muted"])
	pts_label.size_flags_vertical = Control.SIZE_SHRINK_END
	pts_label.custom_minimum_size.y = 34
	score_row.add_child(pts_label)
	score_row.modulate.a = 0.0
	_tween(score_row, "modulate:a", 1.0, 0.4, 0.9)
	var count := score_label.create_tween()
	count.tween_interval(1.0)
	count.tween_method(func(k: float): score_label.text = str(roundi(points * (1.0 - pow(1.0 - k, 3.0)))), 0.0, 1.0, 1.3)

	# Player cards: 4 columns, 186 px tall.
	var cards: HBoxContainer = ui._hbox(14)
	cards.custom_minimum_size.y = 186
	col.add_child(_spaced(cards, 14))
	var card_list: Array[Control] = []
	for p in players:
		card_list.append(_card(cards, p, impostor_won, int(p["number"]) == mvp, t))

	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(fill)

	# Footer: Back to lobby + Play Again, right-aligned.
	var footer: HBoxContainer = ui._hbox(14)
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.custom_minimum_size.y = 70
	col.add_child(footer)
	var back: Button = ui._button("Back to lobby", ui.f_semi, 20, CREAM, ui._pad(ui._bordered(ui._box(Color.TRANSPARENT, 20), 4, t["line"]), 24, 0), Vector2(0, 60))
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func(): back_to_lobby.emit())
	footer.add_child(back)
	var again: Button = ui._button("Play Again", ui.f_title, 34, NAVY, ui._ledge(ui._box(GOLD, 22), 8, GOLD_LEDGE), Vector2(250, 70))
	again.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	again.pressed.connect(func(): play_again.emit())
	footer.add_child(again)

	set_meta("impostor_won", impostor_won) # for tests
	set_meta("cards", card_list.size())
	visible = true
	_play_music(impostor_won)
	# Intro timeline (design): rays 0 s, kicker .15 s, title .3 s, subtitle .75 s, stars from .9 s
	# (earned ones 1.5 s, .45 s apart), score 1.0 s, cards 2.9 s (.1 s apart), stamp 3.2 s,
	# footer 3.4 s, Play Again glows from 4 s.
	for node in [kicker, subtitle, footer]:
		node.modulate.a = 0.0
	_tween(kicker, "modulate:a", 1.0, 0.45, 0.15)
	_pop(title, 0.3)
	_tween(subtitle, "modulate:a", 1.0, 0.45, 0.75)
	for i in card_list.size():
		_slide_up(card_list[i], 2.9 + i * 0.1)
	_tween(footer, "modulate:a", 1.0, 0.45, 3.4)
	await get_tree().create_timer(4.0).timeout
	if is_instance_valid(again):
		again.pivot_offset = again.size / 2.0
		var pulse := again.create_tween().set_loops()
		pulse.tween_property(again, "scale", Vector2(1.04, 1.04), 0.65).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(again, "scale", Vector2.ONE, 0.65).set_trans(Tween.TRANS_SINE)


## Wraps `node` with `top` px of space above it (the design's margin-top).
func _spaced(node: Control, top: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_top", top)
	m.add_child(node)
	return m


## The design's `filter: grayscale(1) brightness(b)`.
func _gray_material(brightness: float) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = "shader_type canvas_item; uniform float brightness = 1.0; void fragment() { float g = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114)) * brightness; COLOR = vec4(vec3(g), COLOR.a); }"
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("brightness", brightness)
	return m


## Star slot appears: fade + grow from 60 % (.3 s).
func _slot_in(node: Control, delay: float) -> void:
	node.modulate.a = 0.0
	var tw := node.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(node, "modulate:a", 1.0, 0.3)


## Earned star: fade + grow from 60 % (.35 s).
func _earn(node: Control, delay: float) -> void:
	node.modulate.a = 0.0
	node.scale = Vector2(0.6, 0.6)
	var tw := node.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(node, "modulate:a", 1.0, 0.35)
	tw.parallel().tween_property(node, "scale", Vector2.ONE, 0.35).set_ease(Tween.EASE_OUT)


func _card(parent: Control, p: Dictionary, impostor_won: bool, is_mvp: bool, t: Dictionary) -> Control:
	var n := int(p["number"])
	var color: Color = PLAYER_COLORS[clampi(n - 1, 0, 3)]
	var is_imp: bool = p["impostor"]
	var winner := is_imp == impostor_won
	# Holder (sized by the row) > slide (what animates) > panel + crown + stamp.
	var holder := Control.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.custom_minimum_size.y = 186
	parent.add_child(holder)
	var slide := Control.new()
	slide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(slide)
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style: StyleBoxFlat = ui._bordered(ui._box(t["panel"], 20), 4, RED if is_imp else color)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	slide.add_child(panel)
	var body: VBoxContainer = ui._vbox(6)
	body.alignment = BoxContainer.ALIGNMENT_END
	panel.add_child(body)

	# Cow (92 x 106): winners dance, losers stand still in grey.
	var cow_box := Control.new()
	cow_box.custom_minimum_size = Vector2(92, 106)
	cow_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(cow_box)
	var cow := TextureRect.new()
	cow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	cow.size = Vector2(92, 106)
	var frame: String = COW_FRAMES[0] if winner else "cow_idle"
	cow.texture = cow_tex[frame]
	var mat := ShaderMaterial.new()
	mat.shader = recolor_shader
	mat.set_shader_parameter("mask", cow_mask[frame])
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("grayscale", 0.0 if winner else 1.0)
	cow.material = mat
	if not winner:
		cow.modulate = Color(0.75, 0.75, 0.75)
	cow_box.add_child(cow)
	if winner:
		dancers.append(cow)
		get_tree().create_timer(n * 0.11).timeout.connect(func():
			if not is_instance_valid(cow):
				return
			var hop := cow.create_tween().set_loops()
			hop.tween_property(cow, "position:y", -10.0, 0.154).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			hop.tween_property(cow, "position:y", 0.0, 0.286).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN))

	body.add_child(ui._centered(ui._label("Player %d" % n, ui.f_bold, 20, CREAM)))

	# Crown on the barista who served the most drinks.
	if is_mvp:
		var crown: TextureRect = ui._pic(ui._svg(CROWN_SVG), Vector2(58, 40))
		crown.size = Vector2(58, 40)
		slide.add_child(crown)
		slide.resized.connect(func(): crown.position = Vector2(slide.size.x / 2.0 - 29.0, -26.0))
		_pop(crown, 3.3, 0.0)
	# Stamp on the impostor: EXPOSED! (voted out) or UNDETECTED (got away).
	if is_imp:
		var stamp_color := GOLD if impostor_won else RED
		var stamp := PanelContainer.new()
		var st: StyleBoxFlat = ui._pad(ui._bordered(ui._box(Color(0.04, 0.024, 0.047, 0.55), 12), 5, stamp_color), 12, 2)
		stamp.add_theme_stylebox_override("panel", st)
		stamp.add_child(ui._label("UNDETECTED" if impostor_won else "EXPOSED!", ui.f_title, 24, stamp_color))
		slide.add_child(stamp)
		slide.resized.connect(func():
			stamp.reset_size()
			stamp.pivot_offset = stamp.size / 2.0
			stamp.position = Vector2(slide.size.x / 2.0, slide.size.y * 0.42) - stamp.size / 2.0)
		_pop(stamp, 3.2, deg_to_rad(-12.0), 2.4, deg_to_rad(-12.0)) # slams down from big
	return slide


func _confetti(amount: int) -> CPUParticles2D:
	var c := CPUParticles2D.new()
	c.amount = amount
	c.lifetime = 4.6
	c.preprocess = 0.0
	c.position = Vector2(480, -30)
	c.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	c.emission_rect_extents = Vector2(520, 4)
	c.direction = Vector2(0, 1)
	c.spread = 20.0
	c.gravity = Vector2(0, 60)
	c.initial_velocity_min = 90.0
	c.initial_velocity_max = 150.0
	c.angular_velocity_min = -180.0
	c.angular_velocity_max = 180.0
	c.angle_min = 0.0
	c.angle_max = 360.0
	c.scale_amount_min = 8.0
	c.scale_amount_max = 16.0
	var ramp := Gradient.new()
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	ramp.offsets = PackedFloat32Array()
	ramp.colors = PackedColorArray()
	for i in CONFETTI_COLORS.size():
		ramp.add_point(float(i) / CONFETTI_COLORS.size(), CONFETTI_COLORS[i])
	c.color_initial_ramp = ramp
	c.emitting = false
	get_tree().create_timer(0.3).timeout.connect(func(): if is_instance_valid(c): c.emitting = true)
	return c


func _tween(node: Node, prop: String, to: Variant, time: float, delay: float) -> void:
	node.create_tween().tween_property(node, prop, to, time).set_delay(delay).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Scale in with a little overshoot (title, crown, stamp).
func _pop(node: Control, delay: float, end_rotation := deg_to_rad(-2.0), start_scale := 0.3, start_rotation := deg_to_rad(-8.0)) -> void:
	node.modulate.a = 0.0
	node.scale = Vector2(start_scale, start_scale)
	var tw := node.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func():
		node.pivot_offset = node.size / 2.0
		node.modulate.a = 1.0)
	tw.tween_property(node, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(node, "rotation", end_rotation, 0.6).from(start_rotation)


func _slide_up(node: Control, delay: float) -> void:
	node.modulate.a = 0.0
	node.position.y = 120.0
	var tw := node.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(node, "modulate:a", 1.0, 0.3)
	tw.parallel().tween_property(node, "position:y", 0.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Loop the winning side's track; it fades out when the screen hides (Play Again).
func _play_music(impostor_won: bool) -> void:
	var stream: AudioStreamMP3 = load(WIN_MUSIC[impostor_won])
	stream.loop = true
	if music_tween:
		music_tween.kill()
	music.stream = stream
	music.volume_db = MUSIC_DB[impostor_won]
	music.play()


func _fade_out_music() -> void:
	if music == null or not music.playing:
		return
	if music_tween:
		music_tween.kill()
	music_tween = create_tween()
	music_tween.tween_property(music, "volume_db", -40.0, 0.8)
	music_tween.tween_callback(music.stop)
