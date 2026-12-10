class_name CafePalette
extends RefCounted
## Colours for the café map, from the "Gameplay map · polished" board of the
## "PandeMOOnium Lobby" design. The tile generator (tools/build_cafe_tiles.gd) and the map
## scripts (scripts/map/) read these, so a colour change happens in one place.

const INK := Color("3A2418")          # outlines on wood and counters
const INK_DARK := Color("1C2636")     # outlines on metal decor like the service bell (matches the HUD)
const CREAM := Color("FFF6E8")

# floor
const PLANK := Color("A4714A")
const PLANK_SEAM := Color("8F603C")

# walls
const WALL := Color("C98B4E")
const WALL_STRIPE := Color("B17741")   # seam between wall boards
const TRIM := Color("D9A15F")          # wooden rail along the bottom of the wall
const TRIM_EDGE := Color("8A5A3B")

# windows (scripts/map/decor/window.gd)
const WINDOW_FRAME := Color("E8E4DA")
const SKY := Color("BFE0D4")
const TREE_LIGHT := Color("7FB58A")
const TREE_DARK := Color("6FA67C")
const TREE_PALE := Color("8CC096")

# counters
const COUNTER_TOP := Color("4A423C")   # the tiles use Logan's granite; this is for drawn counters (meeting alert)
const COUNTER_FACE := Color("D9A15F")  # the tiles use Logan's wood; this is for drawn counters and the terrain swatch

# decor
const MAT_EDGE := Color("E6C69D")
const SHADOW := Color(0.16, 0.08, 0.04, 0.28)

## Same order as the lobby and HUD (player 1-4).
const PLAYER_COLORS: Array[Color] = [Color("ffbd69"), Color("72d6ba"), Color("8eafff"), Color("ff8ab0")]

static func html(c: Color) -> String:
	return "#" + c.to_html(c.a < 1.0)
