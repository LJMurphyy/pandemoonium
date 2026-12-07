extends Control
## Order tickets (top left), points (bottom left) and the shift clock + drinks served (top right),
## drawn above the World scene. Follows the HUD board of the "PandeMOOnium Lobby" design.
## main.gd sets `order_manager`, `ui` (lobby.gd, for fonts) and `rail` (World.get_order_rail_rect()),
## then calls build().
const TICKET_SIZE := Vector2(132, 108)
const TICKET_GAP := 6.0
const NAME_FONT := 13   # same size on every card; TICKET_SIZE.x is wide enough for the longest name
const TEMP_FONT := 11
const DRINK_BOX := 34.0 # the finished-drink picture
const ItemScript = preload("res://scripts/item.gd")
const INK := Color("1c2636")
const PAPER := Color("f7f0dc")
const HOT_COL := Color("d9534f")
const COLD_COL := Color("4a90d9")
## main.gd hands over the menu (same recipe resources the mixer uses).
var recipe_resources: Array = []

const PANEL := Color(0.122, 0.149, 0.141, 0.94) # chalkboard black-green, like the CoHo menu boards
const WOOD_BORDER := Color("c48a47") # honey-wood frame
const CREAM := Color("FFF6E8")
const MUTED := Color("A9B8D6")
const GAIN := Color("6FCF7A")
const LOSS := Color("FF8A80")

var order_manager: Node = null
var ui # lobby.gd: fonts
var rail := Rect2(16, 12, 410, 72)
var points_box: PanelContainer
var points_label: Label
var time_label: Label
var served_label: Label
var status_box: PanelContainer

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

## The points pill (bottom left) and the clock / drinks panel (top right).
func build() -> void:
	points_box = PanelContainer.new()
	points_box.add_theme_stylebox_override("panel", _panel_style(22, 18))
	points_box.position = Vector2(14, 630)
	points_box.custom_minimum_size.y = 70
	add_child(points_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	points_box.add_child(row)
	points_label = ui._label("0", ui.f_title, 44, CREAM)
	points_label.pivot_offset = Vector2(0, 40)
	row.add_child(points_label)
	var spaced := FontVariation.new()
	spaced.base_font = ui.f_bold
	spaced.spacing_glyph = 2
	var pts: Label = ui._label("PTS", spaced, 14, MUTED)
	pts.size_flags_vertical = Control.SIZE_SHRINK_END
	pts.custom_minimum_size.y = 34
	row.add_child(pts)

	status_box = PanelContainer.new()
	status_box.add_theme_stylebox_override("panel", _panel_style(16, 0))
	status_box.custom_minimum_size.y = 68
	add_child(status_box)
	var status := HBoxContainer.new()
	status.add_theme_constant_override("separation", 12)
	status_box.add_child(status)
	status.add_child(ui._pic(load("res://assets/sprites/hud/clock.png"), Vector2(28, 30)))
	time_label = ui._label("3:00", ui.f_mono, 26, CREAM)
	time_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status.add_child(time_label)
	var divider := ColorRect.new()
	divider.color = Color("3A4659")
	divider.custom_minimum_size = Vector2(2, 36)
	divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status.add_child(divider)
	status.add_child(_coffee_badge())
	served_label = ui._label("0", ui.f_title, 28, CREAM)
	served_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status.add_child(served_label)
	order_manager.points_changed.connect(_on_points_changed)
	set_status_visible(false)

## The served-drinks icon: the paper to-go cup (items/cups.png, cropped to the cup).
func _coffee_badge() -> Control:
	var tex: Texture2D = load("res://assets/sprites/items/cups.png")
	var crop := AtlasTexture.new()
	crop.atlas = tex
	crop.region = Rect2(tex.get_image().get_used_rect())
	var cup: TextureRect = ui._pic(crop, Vector2(30, 42))
	cup.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return cup

func _panel_style(pad_h: int, radius_override: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PANEL
	s.set_corner_radius_all(18 if radius_override == 0 else radius_override)
	s.corner_detail = 10
	s.set_border_width_all(4)
	s.border_color = WOOD_BORDER
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	return s

## Shown only while a round is being played.
func set_status_visible(on: bool) -> void:
	if points_box:
		points_box.visible = on
		status_box.visible = on

func _process(_delta: float) -> void:
	queue_redraw()
	if order_manager == null or status_box == null or not status_box.visible:
		return
	var secs := maxi(0, ceili(order_manager.time_left))
	time_label.text = "%d:%02d" % [secs / 60, secs % 60]
	served_label.text = str(order_manager.served)
	status_box.reset_size()
	status_box.position = Vector2(size.x - status_box.size.x - 14, 14)

## New total: update the number, give it a little bump, and float "+10" / "-10" off it.
func _on_points_changed(value: int, delta: int) -> void:
	points_label.text = str(value)
	points_box.reset_size()
	if delta == 0:
		return
	var bump := points_label.create_tween()
	bump.tween_property(points_label, "scale", Vector2(1.18, 1.18), 0.08)
	bump.tween_property(points_label, "scale", Vector2.ONE, 0.25)
	var floater: Label = ui._label(("+%d" if delta > 0 else "\u2212%d") % absi(delta), ui.f_title, 24, GAIN if delta > 0 else LOSS)
	floater.position = points_box.position + Vector2(points_box.size.x + 8, 18)
	add_child(floater)
	var t := floater.create_tween().set_parallel()
	t.tween_property(floater, "position:y", floater.position.y - 26, 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(floater, "modulate:a", 0.0, 0.5).set_delay(0.6)
	t.chain().tween_callback(floater.queue_free)

func _draw() -> void:
	if order_manager != null:
		_draw_orders()

func _draw_orders() -> void:
	var font := ThemeDB.fallback_font
	var slots := maxi(1, int((rail.size.x + TICKET_GAP) / (TICKET_SIZE.x + TICKET_GAP)))
	var orders: Array = order_manager.orders
	var shown := mini(orders.size(), slots)
	for i in shown:
		var order: Dictionary = orders[i]
		var frac: float = clampf(order["left"] / order["patience"], 0.0, 1.0)
		var rect := Rect2(rail.position + Vector2(i * (TICKET_SIZE.x + TICKET_GAP), 0), TICKET_SIZE)
		var cold := bool(order.get("cold", false))
		_draw_ticket(font, rect, str(order["recipe"]), cold)
		var track := Rect2(rect.position + Vector2(10, rect.size.y - 9), Vector2(rect.size.x - 20, 5))
		_pill(track, Color("d9cdb0"))
		if frac > 0.02:
			_pill(Rect2(track.position, Vector2(track.size.x * frac, track.size.y)), Color("e0524d") if frac < 0.3 else Color("5bbf6a"))
	if orders.size() > shown:
		var more_at := rail.position + Vector2(shown * (TICKET_SIZE.x + TICKET_GAP), 34)
		draw_string(font, more_at, "+%d" % (orders.size() - shown), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)

## One order ticket: rounded card, name strip (red = hot, blue = iced), HOT/ICED under the name,
## the finished drink, then the ingredients for that temperature in a row joined by "+".
func _draw_ticket(font: Font, rect: Rect2, recipe_name: String, cold: bool) -> void:
	var accent := COLD_COL if cold else HOT_COL
	# soft drop shadow + card body
	_round(Rect2(rect.position + Vector2(0, 2), rect.size), Color(0, 0, 0, 0.25), 7)
	_round(rect, PAPER, 7, INK, 2)
	# name strip (top corners rounded, tinted by temperature)
	var strip := Rect2(rect.position + Vector2(2, 2), Vector2(rect.size.x - 4, 21))
	var sb := StyleBoxFlat.new()
	sb.bg_color = accent
	sb.corner_radius_top_left = 5
	sb.corner_radius_top_right = 5
	draw_style_box(sb, strip)
	var name_text := recipe_name.to_upper()
	var name_w := font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_FONT).x
	draw_string(font, Vector2(rect.position.x + (rect.size.x - name_w) / 2.0, strip.position.y + 15), name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_FONT, Color.WHITE)
	# HOT / ICED under the title
	var temp_text := "ICED" if cold else "HOT"
	var temp_w := font.get_string_size(temp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, TEMP_FONT).x
	draw_string(font, Vector2(rect.position.x + (rect.size.x - temp_w) / 2.0, strip.position.y + strip.size.y + 13), temp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, TEMP_FONT, accent.darkened(0.15))
	var recipe: Resource = _recipe_for(recipe_name)
	if recipe == null:
		return
	# the finished drink (iced drinks use the iced_* sprite, see item.gd)
	ItemScript.drink(recipe, cold).draw_at(self, rect.position + Vector2(rect.size.x / 2.0, 71), DRINK_BOX)
	# ingredients for this temperature
	var ingredients: Array = recipe.ingredients_for(cold)
	var n := ingredients.size()
	if n == 0:
		return
	var box := 22.0
	var sep := 14.0 if n <= 3 else 10.0
	var total := n * box + (n - 1) * sep
	var x := rect.position.x + (rect.size.x - total) / 2.0
	var bottom := rect.position.y + 94.0
	for i in n:
		ItemScript.from_id(ingredients[i]).draw_at(self, Vector2(x + box / 2.0, bottom), box)
		if i < n - 1:
			var mid := Vector2(x + box + sep / 2.0, bottom - box / 2.0)
			draw_line(mid - Vector2(2.5, 0), mid + Vector2(2.5, 0), INK, 1.5)
			draw_line(mid - Vector2(0, 2.5), mid + Vector2(0, 2.5), INK, 1.5)
		x += box + sep

func _round(r: Rect2, fill: Color, radius: int, border := Color.TRANSPARENT, border_w := 0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.set_corner_radius_all(radius)
	if border_w > 0:
		sb.border_color = border
		sb.set_border_width_all(border_w)
	draw_style_box(sb, r)

func _pill(r: Rect2, fill: Color) -> void:
	_round(r, fill, int(r.size.y / 2.0))

func _recipe_for(recipe_name: String) -> Resource:
	for r in recipe_resources:
		if r.display_name == recipe_name:
			return r
	return null
