extends Control
## Order tickets (top left) and the satisfaction bar, drawn above the World scene.
## main.gd sets `order_manager` and `rail` (World.get_order_rail_rect()) after creating this.
const TICKET_SIZE := Vector2(132, 78)
const TICKET_GAP := 6.0
const NAME_FONT := 13   # same size on every card; TICKET_SIZE.x is wide enough for the longest name
const TEMP_FONT := 11
const ItemScript = preload("res://scripts/item.gd")
## Ingredients that are a prepared version of a plain one: drawn with the plain sprite plus a
## ring, so the ticket shows "this is modified" (e.g. steamed milk = milk with an orange ring).
const MODIFIED := {"steamed_milk": "milk"}
const MODIFIED_RING := Color("f28c28")
const INK := Color("1c2636")
const PAPER := Color("f7f0dc")
const HOT_COL := Color("d9534f")
const COLD_COL := Color("4a90d9")
var _recipes := {}  # recipe name -> Recipe resource, loaded on first use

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
		var cold := bool(order.get("cold", false))
		_draw_ticket(font, rect, str(order["recipe"]), cold)
		var track := Rect2(rect.position + Vector2(10, rect.size.y - 9), Vector2(rect.size.x - 20, 5))
		_pill(track, Color("d9cdb0"))
		if frac > 0.02:
			_pill(Rect2(track.position, Vector2(track.size.x * frac, track.size.y)), Color("e0524d") if frac < 0.3 else Color("5bbf6a"))
	if orders.size() > shown:
		var more_at := rail.position + Vector2(shown * (TICKET_SIZE.x + TICKET_GAP), 34)
		draw_string(font, more_at, "+%d" % (orders.size() - shown), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)

## One order ticket: rounded card, coloured name strip with the temperature next to the name,
## then the ingredients in a row joined by "+". Steamed milk is the milk sprite with an orange ring.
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
	# ingredients
	var recipe: Resource = _recipe_for(recipe_name)
	var ingredients: Array = recipe.ingredients_for(cold) if recipe != null else []
	var n := ingredients.size()
	if n == 0:
		return
	var box := 24.0
	var sep := 14.0 if n <= 3 else 10.0
	var total := n * box + (n - 1) * sep
	var x := rect.position.x + (rect.size.x - total) / 2.0
	var bottom := rect.position.y + 63.0
	for i in n:
		var id: String = ingredients[i]
		var at := Vector2(x + box / 2.0, bottom)
		var item = ItemScript.from_id(MODIFIED.get(id, id))
		if MODIFIED.has(id):
			_glow(item.drawn_rect(at, box))
		item.draw_at(self, at, box)
		if i < n - 1:
			var mid := Vector2(x + box + sep / 2.0, bottom - box / 2.0)
			draw_line(mid - Vector2(2.5, 0), mid + Vector2(2.5, 0), INK, 1.5)
			draw_line(mid - Vector2(0, 2.5), mid + Vector2(0, 2.5), INK, 1.5)
		x += box + sep

## Soft orange glow around a prepared ingredient, the same look as a highlighted station.
func _glow(r: Rect2) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(MODIFIED_RING, 0.0)
	sb.set_corner_radius_all(6)
	sb.shadow_color = Color(MODIFIED_RING, 0.7)
	sb.shadow_size = 7
	draw_style_box(sb, r.grow(1))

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
	if _recipes.is_empty():
		for file in DirAccess.get_files_at("res://resources/recipes"):
			if file.ends_with(".tres"):
				var r: Resource = load("res://resources/recipes/" + file)
				if r != null:
					_recipes[r.display_name] = r
	return _recipes.get(recipe_name)

func _draw_satisfaction_bar() -> void:
	var f := clampf(order_manager.satisfaction / 100.0, 0.0, 1.0)
	draw_rect(bar, Color("0f1a24"))
	draw_rect(Rect2(bar.position + Vector2(2, 2), Vector2((bar.size.x - 4) * f, bar.size.y - 4)), Color("e06666").lerp(Color("7bd389"), f))
	draw_rect(bar, Color("203144"), false, 2.0)
	draw_string(ThemeDB.fallback_font, bar.position + Vector2(bar.size.x + 10, 13), "SATISFACTION %d%%" % order_manager.satisfaction, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
