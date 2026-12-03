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
	"steamed_milk": {"label": "Steamed Milk", "color": Color("fff1d6")},
}

var kind: int = Kind.INGREDIENT
var id := ""            # ingredient id ("coffee") or recipe name for drinks
var label := ""
var color := Color.WHITE
var recipe: Resource = null  # set for finished drinks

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

static func drink(r: Resource):
	var it = load("res://scripts/item.gd").new()
	it.kind = Kind.DRINK
	it.id = r.display_name
	it.label = r.display_name
	it.color = r.color
	it.recipe = r
	return it
