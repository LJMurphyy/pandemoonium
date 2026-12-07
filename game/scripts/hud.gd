extends Control
## Order tickets (top left) and the satisfaction bar, drawn above the World scene.
## main.gd sets `order_manager` and `rail` (World.get_order_rail_rect()) after creating this.
const TICKET_SIZE := Vector2(96, 60)
const TICKET_GAP := 6.0
const TICKET_FONT := 16
const TICKET_MIN_FONT := 8

var order_manager: Node = null
var rail := Rect2(16, 12, 410, 72)
var bar := Rect2(448, 58, 300, 16)
## Short controls reminder, drawn on the blue wall under the service counter.
var help_text := "Move: joystick   |   Interact: combine 2 ingredients in the mixer -> serve the ticket"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if order_manager != null:
		_draw_orders()
		_draw_satisfaction_bar()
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

func _draw_satisfaction_bar() -> void:
	var f := clampf(order_manager.satisfaction / 100.0, 0.0, 1.0)
	draw_rect(bar, Color("0f1a24"))
	draw_rect(Rect2(bar.position + Vector2(2, 2), Vector2((bar.size.x - 4) * f, bar.size.y - 4)), Color("e06666").lerp(Color("7bd389"), f))
	draw_rect(bar, Color("203144"), false, 2.0)
	draw_string(ThemeDB.fallback_font, bar.position + Vector2(bar.size.x + 10, 13), "SATISFACTION %d%%" % order_manager.satisfaction, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
