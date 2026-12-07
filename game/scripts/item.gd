extends RefCounted
## what the player can carry. players hold one at a time.
enum Kind { INGREDIENT, DRINK }

# every ingredient's label and colour, the steamer and the mixer use this
const INGREDIENTS := {
	"coffee": {"label": "Coffee", "color": Color("a9744f")},
	"matcha": {"label": "Matcha", "color": Color("8fbf6a")},
	"milk": {"label": "Milk", "color": Color("e8eef2")},
	"chai": {"label": "Chai", "color": Color("c98a4b")},
	"vanilla": {"label": "Vanilla", "color": Color("f3e5ab")},
	"ice": {"label": "Ice", "color": Color("cfe8f5")},
	"steamed_milk": {"label": "Steamed Milk", "color": Color("fff1d6")},
}

var kind: int = Kind.INGREDIENT
var id := ""            # ingredient id ("coffee") or recipe name for drinks
var label := ""
var color := Color.WHITE
var recipe: Resource = null  # set for finished drinks
var cold := false            # finished drinks: made the iced way (milk + ice) instead of hot

static func ingredient(ingredient_id: String, display: String, tint: Color):
	var it = load("res://scripts/item.gd").new()
	it.kind = Kind.INGREDIENT
	it.id = ingredient_id
	it.label = display
	it.color = tint
	return it

# make an ingredient from its id
static func from_id(ingredient_id: String):
	var info: Dictionary = INGREDIENTS[ingredient_id]
	return ingredient(ingredient_id, info["label"], info["color"])

static func drink(r: Resource, is_cold := false):
	var it = load("res://scripts/item.gd").new()
	it.kind = Kind.DRINK
	it.id = r.display_name
	it.label = r.display_name
	it.color = r.color
	it.recipe = r
	it.cold = is_cold
	return it

#r emembers each sprite after the first look-up, so drawing every frame stays cheap
static var _icons := {}

# sprite for this item from assets/sprites/items/<id>.png
# returns null if there's no art for it yet, so callers can fall back to the coloured circle
func get_icon() -> Texture2D:
	var key := id.to_lower().replace(" ", "_")
	if kind == Kind.DRINK and cold:
		key = "iced_" + key # cold drinks have their own art (drinks/iced_<name>.svg)
	if not _icons.has(key):
		var path := "res://assets/sprites/items/%s.png" % key
		if kind == Kind.DRINK:
			var drink_path := "res://assets/sprites/drinks/%s.svg" % key
			if ResourceLoader.exists(drink_path):
				path = drink_path
		_icons[key] = load(path) if ResourceLoader.exists(path) else null
	return _icons[key]

# the visible part of each sprite
static var _icon_rects := {}

# draws this item onto `canvas` (call it from that node's _draw): the visible part of its
# sprite fitted into a box_px square, with its bottom centre on `at`
# items without art are drawn as the old coloured circle
func draw_at(canvas: CanvasItem, at: Vector2, box_px := 22.0) -> void:
	var icon := get_icon()
	if icon == null:
		canvas.draw_circle(at - Vector2(0, 10), 10, color)
		return
	canvas.draw_texture_rect_region(icon, drawn_rect(at, box_px), _icon_rects[icon])

# where draw_at puts the visible part of the sprite (same arguments as draw_at)
func drawn_rect(at: Vector2, box_px := 22.0) -> Rect2:
	var icon := get_icon()
	if icon == null:
		return Rect2(at - Vector2(box_px / 2.0, box_px), Vector2(box_px, box_px))
	if not _icon_rects.has(icon):
		var img := icon.get_image()
		_icon_rects[icon] = Rect2(img.get_used_rect()) if img != null and not img.is_empty() else Rect2(Vector2.ZERO, icon.get_size())
	var src: Rect2 = _icon_rects[icon]
	var dest_size := src.size * 1.3 * (box_px / maxf(src.size.x, src.size.y))
	return Rect2(at - Vector2(dest_size.x / 2.0, dest_size.y), dest_size)
