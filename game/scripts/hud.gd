extends Control
## Order tickets (top left), points (bottom left) and the shift clock + drinks served (top right),
## drawn above the World scene. Follows the HUD board of the "PandeMOOnium Lobby" design.
## main.gd sets `order_manager`, `ui` (lobby.gd, for fonts) and `rail` (World.get_order_rail_rect()),
## then calls build().
const TICKET_SIZE := Vector2(96, 60)
const TICKET_GAP := 6.0
const TICKET_FONT := 16
const TICKET_MIN_FONT := 8

const PANEL := Color(0.078, 0.11, 0.157, 0.86) # rgba(20, 28, 40, .86)
const INK := Color("1C2636")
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
## Short controls reminder, drawn on the blue wall under the service counter.
var help_text := "Move: joystick   |   Interact: combine 2 ingredients in the mixer -> serve the ticket"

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

## The coffee beans (items/coffee.png sits small in a big empty canvas: crop to the beans)
## on a cream circle, so they read against the dark panel.
func _coffee_badge() -> Control:
	var tex: Texture2D = load("res://assets/sprites/items/coffee.png")
	var crop := AtlasTexture.new()
	crop.atlas = tex
	crop.region = Rect2(tex.get_image().get_used_rect())
	var badge := PanelContainer.new()
	var circle := StyleBoxFlat.new()
	circle.bg_color = CREAM
	circle.set_corner_radius_all(19)
	circle.set_content_margin_all(5)
	badge.add_theme_stylebox_override("panel", circle)
	badge.custom_minimum_size = Vector2(38, 38)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_child(ui._pic(crop, Vector2(28, 28)))
	return badge

func _panel_style(pad_h: int, radius_override: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PANEL
	s.set_corner_radius_all(18 if radius_override == 0 else radius_override)
	s.corner_detail = 10
	s.set_border_width_all(3)
	s.border_color = INK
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
	draw_string(ThemeDB.fallback_font, Vector2(25, 606), help_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)

func _draw_orders() -> void:
	var font := ThemeDB.fallback_font
	var slots := maxi(1, int((rail.size.x + TICKET_GAP) / (TICKET_SIZE.x + TICKET_GAP)))
	var orders: Array = order_manager.orders
	var shown := mini(orders.size(), slots)
	for i in shown:
		var order: Dictionary = orders[i]
		var frac: float = clampf(order["left"] / order["patience"], 0.0, 1.0)
		var rect := Rect2(rail.position + Vector2(i * (TICKET_SIZE.x + TICKET_GAP), 0), TICKET_SIZE)
		draw_rect(rect, Color("f4ecd8"))
		draw_rect(rect, Color("1c2636"), false, 2.0)
		var name_text := str(order["recipe"])
		_draw_recipe_ticket(name_text, rect, font)
		var bar_rect := Rect2(rect.position + Vector2(6, rect.size.y - 14), Vector2((rect.size.x - 12.0) * frac, 8))
		draw_rect(bar_rect, Color("e0524d") if frac < 0.3 else Color("5bbf6a"))
	if orders.size() > shown:
		var more_at := rail.position + Vector2(shown * (TICKET_SIZE.x + TICKET_GAP), 34)
		draw_string(font, more_at, "+%d" % (orders.size() - shown), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)

# Use the same recipe resources and artwork as the mixer.
const TICKET_ITEM_SCRIPT = preload("res://scripts/item.gd")
var recipe_resources: Array = []
var _ticket_drinks: Dictionary = {}
var _ticket_ingredients: Dictionary = {}

func _draw_recipe_ticket(recipe_name: String, ticket: Rect2, font: Font) -> void:
	var recipe: Resource = null
	for candidate in recipe_resources:
		if candidate.display_name == recipe_name:
			recipe = candidate
			break
	var ink := Color("1c2636")
	if recipe == null:
		draw_string(font, ticket.position + Vector2(5, 30), recipe_name, HORIZONTAL_ALIGNMENT_CENTER, ticket.size.x - 10.0, _fit_font(font, recipe_name, ticket.size.x - 10.0), ink)
		return
	if not _ticket_drinks.has(recipe_name):
		_ticket_drinks[recipe_name] = TICKET_ITEM_SCRIPT.drink(recipe)
	# Finished drink at the top left; title beside it.
	_ticket_drinks[recipe_name].draw_at(self, ticket.position + Vector2(16, 25), 22.0)
	var name_width := ticket.size.x - 34.0
	var font_px := mini(12, _fit_font(font, recipe_name, name_width))
	draw_string(font, ticket.position + Vector2(31, 16), recipe_name, HORIZONTAL_ALIGNMENT_LEFT, name_width, font_px, ink)
	# Ingredient row fits inside the existing 96 x 60 ticket.
	var ingredients: Array = recipe.ingredients
	if ingredients.is_empty():
		return
	var step := minf(25.0, (ticket.size.x - 10.0) / ingredients.size())
	var icon_size := minf(18.0, step - 4.0)
	var first_x := (ticket.size.x - step * ingredients.size()) / 2.0 + step / 2.0
	for i in ingredients.size():
		var ingredient_id := str(ingredients[i])
		var x := first_x + i * step
		if not _ticket_ingredients.has(ingredient_id) and TICKET_ITEM_SCRIPT.INGREDIENTS.has(ingredient_id):
			_ticket_ingredients[ingredient_id] = TICKET_ITEM_SCRIPT.from_id(ingredient_id)
		if _ticket_ingredients.has(ingredient_id):
			_ticket_ingredients[ingredient_id].draw_at(self, ticket.position + Vector2(x, 44), icon_size)
		else:
			draw_string(font, ticket.position + Vector2(x - 5, 40), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ink)
		if i < ingredients.size() - 1:
			draw_string(font, ticket.position + Vector2(x + step / 2.0 - 3, 39), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, ink)

## Biggest font size (down to TICKET_MIN_FONT) that keeps the text inside `width`.
func _fit_font(font: Font, text: String, width: float) -> int:
	var px := TICKET_FONT
	while px > TICKET_MIN_FONT and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	return px
