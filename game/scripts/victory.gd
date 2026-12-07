extends Control
## End-of-shift results screen ("Baristas Win!" / "Impostor Wins!"), following the
## "Victory" boards of the PandeMOOnium Lobby design. Built in code like lobby.gd and
## reuses the lobby's fonts and widget helpers (passed in as `ui`).
## Main calls show_result(); Play Again emits play_again.

signal play_again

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
const STAR_PATH := "res://assets/sprites/hud/star.png" # four cards fill the 960 px base width exactly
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
	rays.position = Vector2(size.x / 2.0, 180) # centred behind the title, at any window width
	resized.connect(func(): if is_instance_valid(rays): rays.position.x = size.x / 2.0)
	rays.modulate.a = 0.0
	add_child(rays)
	_tween(rays, "modulate:a", 1.0, 1.0, 0.0)
	var spin := rays.create_tween().set_loops()
	spin.tween_property(rays, "rotation", TAU, 48.0).from(0.0)
	add_child(_confetti(14 if impostor_won else 34))

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [["left", 32], ["top", 26], ["right", 32], ["bottom", 28]]:
		margin.add_theme_constant_override("margin_" + side[0], side[1])
	add_child(margin)
	var col: VBoxContainer = ui._vbox(8)
	margin.add_child(col)

	# Header: logo + shift pill
	var header: HBoxContainer = ui._hbox(16)
	header.custom_minimum_size.y = 44
	col.add_child(header)
	var logo: Label = ui._label("PandeMOOnium", ui.f_title, 32, CREAM, 4)
	logo.add_theme_color_override("font_shadow_color", t["shadow"])
	logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(logo)
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", ui._pad(ui._box(t["panel"], 20), 16, 6))
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var length := int(result.get("length", 180.0))
	pill.add_child(ui._label("Shift %d · %d:%02d" % [int(result.get("shift", 1)), length / 60, length % 60], ui.f_semi, 17, t["muted"]))
	header.add_child(pill)

	# Result text
	var over: Label = ui._centered(ui._label("SHIFT OVER", ui.f_caps, 18, t["accent"]))
	col.add_child(over)
	var title: Label = ui._centered(ui._label("Impostor Wins!" if impostor_won else "Baristas Win!", ui.f_title, 76, t["accent"], 7))
	title.add_theme_color_override("font_shadow_color", t["shadow"])
	col.add_child(title)
	var who := "Player %d was the saboteur." % impostor_number if impostor_number > 0 else ""
	var subtitle: Label = ui._centered(ui._label(("The espresso machines never stood a chance. " if impostor_won else "The CoHo survived the rush. ") + who, ui.f_semi, 22, CREAM))
	col.add_child(subtitle)

	# Stars: 1 / 2 / 3 at 50 / 150 / 250 points; the ones not earned stay dark.
	var stars_row: HBoxContainer = ui._hbox(10)
	stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(stars_row)
	var earned := int(result.get("stars", 0))
	var star_tex: Texture2D = load(STAR_PATH)
	var star_pics: Array[Control] = []
	for i in 3:
		var star: TextureRect = ui._pic(star_tex, Vector2(46, 44))
		if i >= earned:
			star.modulate = Color(0.25, 0.27, 0.35, 0.8)
		stars_row.add_child(star)
		star_pics.append(star)
	var points_label: Label = ui._label("%d points" % int(result.get("points", 0)), ui.f_title, 30, CREAM)
	points_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gap := Control.new()
	gap.custom_minimum_size.x = 8
	stars_row.add_child(gap)
	stars_row.add_child(points_label)

	# Player cards: fixed width, centred, so 2-4 players look the same at any window width.
	# The top margin leaves room for the MVP crown above the cards.
	var cards_margin := MarginContainer.new()
	cards_margin.add_theme_constant_override("margin_top", 26)
	cards_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(cards_margin)
	var cards: HBoxContainer = ui._hbox(16)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_margin.add_child(cards)
	var card_list: Array[Control] = []
	for p in players:
		card_list.append(_card(cards, p, impostor_won, int(p["number"]) == mvp, t))

	# Footer: totals + buttons
	var footer: HBoxContainer = ui._hbox(20)
	footer.custom_minimum_size.y = 80
	col.add_child(footer)
	var totals: Label = ui._label("%d drinks served · %d %s" % [int(result.get("drinks", 0)), int(result.get("sabotages", 0)),
		"machines jammed" if impostor_won else "jams survived"], ui.f_semi, 19, t["muted"])
	totals.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	totals.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(totals)
	var again: Button = ui._button("Play Again", ui.f_title, 36, NAVY, ui._ledge(ui._box(GOLD, 22), 8, GOLD_LEDGE), Vector2(260, 76))
	again.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	again.pressed.connect(func(): play_again.emit())
	footer.add_child(again)

	set_meta("impostor_won", impostor_won) # for tests
	set_meta("cards", card_list.size())
	visible = true
	_play_music(impostor_won)
	# Intro timeline (design): rays 0 s, SHIFT OVER 0.2 s, title 0.4 s, subtitle 0.9 s,
	# cards from 1.1 s (0.12 s apart), crown + stamp 2.1 s, footer 2.3 s, Play Again pulses from 3 s.
	for node in [over, subtitle, footer, points_label]:
		node.modulate.a = 0.0
	_tween(over, "modulate:a", 1.0, 0.4, 0.2)
	_pop(title, 0.4)
	_tween(subtitle, "modulate:a", 1.0, 0.5, 0.9)
	for i in star_pics.size(): # earned stars pop in one by one
		_pop(star_pics[i], 1.0 + i * 0.25, 0.0)
	_tween(points_label, "modulate:a", 1.0, 0.4, 1.0)
	for i in card_list.size():
		_slide_up(card_list[i], 1.1 + i * 0.12)
	_tween(footer, "modulate:a", 1.0, 0.5, 2.3)
	await get_tree().create_timer(3.0).timeout
	if is_instance_valid(again):
		again.pivot_offset = again.size / 2.0
		var pulse := again.create_tween().set_loops()
		pulse.tween_property(again, "scale", Vector2(1.04, 1.04), 0.65).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(again, "scale", Vector2.ONE, 0.65).set_trans(Tween.TRANS_SINE)


func _card(parent: Control, p: Dictionary, impostor_won: bool, is_mvp: bool, t: Dictionary) -> Control:
	var n := int(p["number"])
	var color: Color = PLAYER_COLORS[clampi(n - 1, 0, 3)]
	var is_imp: bool = p["impostor"]
	var winner := is_imp == impostor_won
	# Holder (sized by the row) > slide (what animates) > panel + crown + stamp.
	var holder := Control.new()
	holder.custom_minimum_size.x = CARD_WIDTH
	parent.add_child(holder)
	var slide := Control.new()
	slide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(slide)
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style: StyleBoxFlat = ui._bordered(ui._box(t["panel"], 24), 4, RED if is_imp else color)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 14
	style.content_margin_bottom = 16
	if is_mvp: # gold glow
		style.shadow_color = Color(1.0, 0.77, 0.19, 0.35)
		style.shadow_size = 10
	panel.add_theme_stylebox_override("panel", style)
	slide.add_child(panel)
	var body: VBoxContainer = ui._vbox(8)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(body)

	# Cow: winners dance (walk frames + hop), losers stand still; baristas go grey when the impostor wins.
	var cow_box := Control.new()
	cow_box.custom_minimum_size = COW_SIZE
	cow_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(cow_box)
	var cow := TextureRect.new()
	cow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	cow.size = COW_SIZE
	var frame: String = COW_FRAMES[0] if winner else "cow_idle"
	cow.texture = cow_tex[frame]
	var mat := ShaderMaterial.new()
	mat.shader = recolor_shader
	mat.set_shader_parameter("mask", cow_mask[frame])
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("grayscale", 1.0 if impostor_won and not winner else 0.0)
	cow.material = mat
	if impostor_won and not winner:
		cow.modulate = Color(0.75, 0.75, 0.75)
	cow_box.add_child(cow)
	if winner:
		dancers.append(cow)
		# Hop every 0.44 s, each player starting 0.11 s after the previous one.
		get_tree().create_timer(n * 0.11).timeout.connect(func():
			if not is_instance_valid(cow):
				return
			var hop := cow.create_tween().set_loops()
			hop.tween_property(cow, "position:y", -16.0, 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			hop.tween_property(cow, "position:y", 0.0, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			hop.tween_interval(0.09))

	var name_label: Label = ui._centered(ui._label("Player %d" % n, ui.f_bold, 24, CREAM))
	body.add_child(name_label)
	var chip := PanelContainer.new()
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chip.custom_minimum_size.y = 32
	chip.add_theme_stylebox_override("panel", ui._pad(ui._box(RED if is_imp else color, 16), 12, 0))
	var chip_label: Label = ui._label("IMPOSTOR" if is_imp else "BARISTA", ui.f_caps, 15, Color("1A0606") if is_imp else NAVY)
	chip_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_child(chip_label)
	body.add_child(chip)
	var stat: Label = ui._centered(ui._label("%d %s" % [int(p["stat"]), "sabotages" if is_imp else "drinks"], ui.f_semi, 18, t["muted"]))
	body.add_child(stat)

	if is_mvp:
		var crown: TextureRect = ui._pic(ui._svg(CROWN_SVG), Vector2(58, 40))
		crown.size = Vector2(58, 40)
		slide.add_child(crown)
		slide.resized.connect(func(): crown.position = Vector2(slide.size.x / 2.0 - 29.0, -26.0))
		_pop(crown, 2.1, 0.0)
	if is_imp and not impostor_won:
		var stamp := PanelContainer.new()
		var st: StyleBoxFlat = ui._pad(ui._bordered(ui._box(Color(0.08, 0.02, 0.02, 0.55), 12), 5, RED), 14, 4)
		stamp.add_theme_stylebox_override("panel", st)
		stamp.add_child(ui._label("CAUGHT!", ui.f_title, 34, RED))
		slide.add_child(stamp)
		stamp.rotation = deg_to_rad(-14.0)
		slide.resized.connect(func():
			stamp.reset_size()
			stamp.pivot_offset = stamp.size / 2.0
			stamp.position = Vector2(slide.size.x, slide.size.y * 0.84) / 2.0 - stamp.size / 2.0)
		_pop(stamp, 2.1, deg_to_rad(-14.0), 2.6, deg_to_rad(-14.0)) # slams down from big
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
