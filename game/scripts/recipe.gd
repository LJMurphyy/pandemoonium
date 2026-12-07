extends Resource
## A drink recipe (#29). Add new ones as .tres files in res://resources/recipes/.
@export var display_name := ""
## The HOT version. (Kept under the old name `ingredients` so older code keeps working.)
@export var ingredients: Array[String] = []
## The COLD version: plain milk instead of steamed, plus ice. Empty = no cold version.
@export var cold_ingredients: Array[String] = []
@export var work_seconds := 3.0
@export var patience_seconds := 45.0
@export var color := Color.WHITE

func ingredients_for(cold: bool) -> Array[String]:
	return cold_ingredients if cold else ingredients

## True when `have` is part of (or all of) the hot or cold list; `exact` = must be all of it.
func fits(have: Array, exact: bool) -> bool:
	for list in [ingredients, cold_ingredients]:
		if list.is_empty():
			continue
		var ok := true
		for id in have:
			if not list.has(id):
				ok = false
		if exact and have.size() != list.size():
			ok = false
		if ok:
			return true
	return false

## Which version `have` (a full, exact pile) is: true = cold, false = hot.
func is_cold_mix(have: Array) -> bool:
	if cold_ingredients.is_empty() or have.size() != cold_ingredients.size():
		return false
	for id in have:
		if not cold_ingredients.has(id):
			return false
	return true
