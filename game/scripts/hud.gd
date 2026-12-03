extends Control
## Order tickets (top left) and the satisfaction bar, drawn above the World scene.
## main.gd sets `order_manager` and `rail` (World.get_order_rail_rect()) after creating this.
const TICKET_SIZE := Vector2(96, 60)
const TICKET_GAP := 6.0
const TICKET_FONT := 16
const TICKET_MIN_FONT := 9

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
		var font_px := _fit_font(font, name_text, rect.size.x - 12.0)
		draw_string(font, rect.position + Vector2(6, 30), name_text, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 12.0, font_px, Color("1c2636"))
		var bar_rect := Rect2(rect.position + Vector2(6, rect.size.y - 14), Vector2((rect.size.x - 12.0) * frac, 8))
		draw_rect(bar_rect, Color("e0524d") if frac < 0.3 else Color("5bbf6a"))
	if orders.size() > shown:
		var more_at := rail.position + Vector2(shown * (TICKET_SIZE.x + TICKET_GAP), 34)
		draw_string(font, more_at, "+%d" % (orders.size() - shown), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)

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
