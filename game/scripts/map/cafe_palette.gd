class_name CafePalette
extends RefCounted
## Colours for the café map, from the "Gameplay map · polished" board of the
## "PandeMOOnium Lobby" design. The tile generator (tools/build_cafe_tiles.gd) and the decor
## scripts (scripts/map/) read these, so a colour change happens in one place.

const INK := Color("3A2418")          # outlines on wood, counters, tables
const INK_DARK := Color("1C2636")     # outlines on signs, plants, mugs (matches the HUD)
const CREAM := Color("FFF6E8")

# floor
const CHECK_LIGHT := Color("EAD9BD")
const CHECK_DARK := Color("DFCBA9")
const PLANK := Color("A4714A")
const PLANK_SEAM := Color("8F603C")

# walls
const WALL := Color("2F5F5A")
const WALL_STRIPE := Color("2B5853")
const TRIM := Color("E8D9C0")
const TRIM_EDGE := Color("B58A5A")

# counters
const COUNTER_TOP := Color("E2B57A")
const COUNTER_GRAIN := Color(0.55, 0.35, 0.16, 0.18)
const COUNTER_FACE := Color("7A4A2C")

# decor
const WOOD := Color("8A5A3B")
const CHALKBOARD := Color("22302A")
const CHALK := Color("F4F1E6")
const COHO_RED := Color("C8102E")
const LEAF := Color("4E9A5B")
const LEAF_LIGHT := Color("5FB06C")
const BULB := Color("FFD27A")
const WIRE := Color("1C2A28")
const MAT := Color("7A2E3A")
const MAT_EDGE := Color("E6C69D")
const TABLE_TOP := Color("E8D9C0")
const SHADOW := Color(0.16, 0.08, 0.04, 0.28)

## Same order as the lobby and HUD (player 1-4).
const PLAYER_COLORS: Array[Color] = [Color("ffbd69"), Color("72d6ba"), Color("8eafff"), Color("ff8ab0")]

static func html(c: Color) -> String:
	return "#" + c.to_html(c.a < 1.0)
