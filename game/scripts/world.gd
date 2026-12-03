extends Node2D
## Placeholder CoHo world. Grey-box layout with collision, station markers and spawns.
## Window is 960x720. The grid is 20 x 13 tiles of 48px with its top-left at (0, 96).
##   y 0..96    top zone (2 rows): order tickets (HUD) overlay the top-left; AI customers enter here
##   row 0      back wall           row 1   back bar (Chai, Coffee, Matcha, Grinder)
##   rows 2-3   corridor            rows 4-6 island (3 deep)       rows 7-8 corridor
##   row 9      service counter     row 10  front wall (blue, mirrors the back wall)
##   rows 11-12 customer area (cows stand here, exit right)
##
## Cow route: enter off-screen at the top right, walk down the lane (x = 936, the right
## wall column) to the turn point, walk left along the customer area to their slot, and
## leave to the right. Cows have no collision, so the lane may pass through the wall.
## Cows do not show an "ORDER" bubble any more; orders appear on the tickets at top left.
## The meeting bell sits in the island's bottom row; players press it from the corridor below.
##
## Collision is on physics layer 2 because player.gd uses collision_mask = 2.
## Gameplay code should ask this script for positions instead of hard-coding them:
##   var world = preload("res://scenes/World.tscn").instantiate()
##   player.position = world.get_spawn_position(player_number)
##   var stations = world.get_stations()   # [coffee (ingredients), mix drink, serve]
##   var path = world.get_cow_enter_path(slot)   # walk these points in order

const PLAYER_SCRIPT = preload("res://scripts/player.gd")

const TILE := 48
const GRID_ORIGIN := Vector2(0, 96)
const GRID_COLS := 20
const GRID_ROWS := 13
const ENTRY_ROWS := 2   # tile rows painted above the grid (y 0..96)
const COW_SLOTS := 5

## The island, in grid tiles. Tiles, the flat island box AND its collision are all built from
## these four numbers, so they can never drift apart. Change them here, not in the scene.
const ISLAND_COL := 4
const ISLAND_ROW := 4
const ISLAND_COLS := 12
const ISLAND_ROWS := 3

## Cows are taller than one tile, so a cow's head reaches over whatever is behind it. These
## extend the south edge of the shapes a cow walks up to from below, so it stops a little
## farther back. 0 = exact tile edges. Try 8-24; Debug > Visible Collision Shapes shows the result.
const HEAD_CLEARANCE := 16.0
const HEAD_CLEARANCE_SHAPES := ["BackBarShape", "IslandShape", "CupsShape", "MilkShape", "SteamerShape"]

## Tile indices in the generated atlas (same order as TILE_COLORS).
enum T { FLOOR_A, FLOOR_B, WALL, BAR, COUNTER, CUSTOMER_A, CUSTOMER_B }
const TILE_COLORS: Array[Color] = [
	Color("d6cbb8"), Color("cbbfab"), Color("4b6681"), Color("5b6f85"),
	Color("6d7f94"), Color("9ea5ad"), Color("939aa2"),
]

## Logan's tiles are drawn at 4x (192 px) and shown at 0.25 scale, so one tile is 48 px
## (docs/STYLE_GUIDE.md). Walls, the island and the customer area have no art yet, so they
## keep the generated colors below.
const ART_TILE := 192
const ART_SCALE := 0.25
const FLOOR_ART: Texture2D = preload("res://assets/sprites/tiles/floor_tile.png")
const COUNTER_ART: Texture2D = preload("res://assets/sprites/tiles/counter_back_tile.png")

## Turn off to go back to the plain colored boxes.
@export var use_tiles := true
## Turn off to use only the generated colored tiles (no sprites).
@export var use_art := true

var test_player: CharacterBody2D = null

func _ready() -> void:
	# Draw by Y: a cow standing behind a tall station (the mixer art) is hidden by it, and a cow
	# standing in front of one covers it. Stations and players are added by main.gd, and each
	# is sorted by its own position (Node2D has no y_sort_origin, only tile maps do).
	y_sort_enabled = true
	_sync_island()
	_add_head_clearance()
	if use_tiles:
		_build_tiles()
	# Pressing F6 on World.tscn runs it alone: drop in a keyboard-controlled test player.
	if get_tree().current_scene == self:
		_spawn_test_player()

func _island_rect() -> Rect2:
	return Rect2(GRID_ORIGIN + Vector2(ISLAND_COL, ISLAND_ROW) * TILE,
			Vector2(ISLAND_COLS, ISLAND_ROWS) * TILE)

## Makes the island's collision and flat box match the ISLAND_* constants exactly.
func _sync_island() -> void:
	var r := _island_rect()
	var body := $Walls/IslandShape as CollisionShape2D
	var shape := RectangleShape2D.new()
	shape.size = r.size
	body.shape = shape
	body.position = r.get_center()
	var island_box := $Visuals.get_node("Island") as Control
	island_box.position = r.position
	island_box.size = r.size

func _add_head_clearance() -> void:
	for shape_name in HEAD_CLEARANCE_SHAPES:
		var node := $Walls.get_node_or_null(shape_name) as CollisionShape2D
		if node == null or not (node.shape is RectangleShape2D):
			continue
		var grown := RectangleShape2D.new()
		grown.size = (node.shape as RectangleShape2D).size + Vector2(0, HEAD_CLEARANCE)
		node.shape = grown
		node.position.y += HEAD_CLEARANCE / 2.0

## Spawn point for player 1-4.
func get_spawn_position(player_number: int) -> Vector2:
	var spawns := $PlayerSpawns.get_children()
	return spawns[clampi(player_number, 1, spawns.size()) - 1].global_position

## Same dictionary shape as STATIONS in main.gd, in the order main.gd's logic expects:
## ingredients (the Coffee tile), mix drink, serve. Chai and Matcha are ingredient tiles
## on either side of it; use get_marker("Stations/Chai") or ("Stations/Matcha").
func get_stations() -> Array:
	var out: Array = []
	for station_name in ["Coffee", "MixDrink", "Serve"]:
		var s: Node2D = $Stations.get_node(station_name)
		out.append({
			"name": str(s.get_node("Label").text),
			"pos": s.global_position,
			"color": s.get_node("Box").color,
		})
	return out

## Where a cow stands to order (1-5). Its satisfaction bar goes just above this point.
func get_cow_slot(index: int) -> Vector2:
	return $Customers.get_node("CowSlot%d" % clampi(index, 1, COW_SLOTS)).global_position

## Off-screen point above the top edge (top right) where cows walk in from.
func get_cow_entrance() -> Vector2:
	return $Customers/CowEntrance.global_position

## Where cows turn off the right-hand edge into the customer area.
func get_cow_turn() -> Vector2:
	return $Customers/CowTurn.global_position

## Off-screen point on the right where cows leave.
func get_cow_exit() -> Vector2:
	return $Customers/CowExit.global_position

## Points a cow walks through to reach its slot: entrance -> down the lane -> turn -> slot.
func get_cow_enter_path(slot_index: int) -> PackedVector2Array:
	return PackedVector2Array([get_cow_entrance(), get_cow_turn(), get_cow_slot(slot_index)])

## Points a cow walks through after it has been served: slot -> off-screen right.
func get_cow_leave_path(slot_index: int) -> PackedVector2Array:
	return PackedVector2Array([get_cow_slot(slot_index), get_cow_exit()])

## Where customer_manager.gd's queue walks and stands (it keeps its register-line-pickup flow
## for now). Customers enter at the top right, come down the lane, turn, and line up along the
## bottom edge, starting next to the register. Waiting customers stand one row above the line.
## Keys: door, lane_x, line (5 spots), pickup (4 spots).
func get_customer_layout() -> Dictionary:
	var line: Array = []
	var pickup: Array = []
	for i in COW_SLOTS:
		var slot := get_cow_slot(i + 1)
		line.append(slot + Vector2(0, 16))
		if i < COW_SLOTS - 1:
			pickup.append(slot + Vector2(0, -32))
	return {"door": get_cow_entrance(), "lane_x": get_cow_turn().x, "line": line, "pickup": pickup}

## Top-left corner where the Overcooked-style order tickets are drawn (HUD).
func get_order_rail_position() -> Vector2:
	return $Markers/OrderRail.global_position

## Area reserved for the order tickets, so the HUD can size itself to fit.
func get_order_rail_rect() -> Rect2:
	var rail: Node2D = $Markers/OrderRail
	var box: ColorRect = rail.get_node("Box")
	return Rect2(rail.global_position + box.position, box.size)

## Where the meeting bell is (inside the island). Players press it from the corridor below.
func get_meeting_bell_position() -> Vector2:
	return $Markers/MeetingBell.global_position

## Any marker by name, e.g. get_marker("Stations/Grinder") or get_marker("Markers/MeetingBell").
func get_marker(path: String) -> Vector2:
	return get_node(path).global_position

## Paints the whole window with tiles (entry zone + 20 x 13 grid). Collision still comes from
## the Walls body in the scene, never from the tiles. Floor and counter rows use Logan's art;
## everything else is a generated colored tile until there is art for it.
func _build_tiles() -> void:
	var img := Image.create_empty(ART_TILE * TILE_COLORS.size(), ART_TILE, false, Image.FORMAT_RGBA8)
	@warning_ignore("integer_division")
	var edge_px := ART_TILE / TILE # 1 px outline once scaled down
	for i in TILE_COLORS.size():
		var base: Color = TILE_COLORS[i]
		img.fill_rect(Rect2i(i * ART_TILE, 0, ART_TILE, ART_TILE), base.darkened(0.12))
		img.fill_rect(Rect2i(i * ART_TILE + edge_px, edge_px, ART_TILE - 2 * edge_px, ART_TILE - 2 * edge_px), base)
	var colors := TileSetAtlasSource.new()
	colors.texture = ImageTexture.create_from_image(img)
	colors.texture_region_size = Vector2i(ART_TILE, ART_TILE)
	for i in TILE_COLORS.size():
		colors.create_tile(Vector2i(i, 0))
	var floor_src := _art_source(FLOOR_ART)
	var counter_src := _art_source(COUNTER_ART)
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(ART_TILE, ART_TILE)
	tile_set.add_source(colors, 0)
	tile_set.add_source(floor_src, 1)
	tile_set.add_source(counter_src, 2)

	var layer := TileMapLayer.new()
	layer.name = "Tiles"
	layer.tile_set = tile_set
	layer.position = GRID_ORIGIN
	layer.scale = Vector2(ART_SCALE, ART_SCALE)
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for c in GRID_COLS:
		for r in range(-ENTRY_ROWS, GRID_ROWS):
			var t := _tile_for(c, r)
			var source := 0
			var coords := Vector2i(t, 0)
			if use_art:
				if t == T.FLOOR_A or t == T.FLOOR_B:
					source = 1
					coords = Vector2i.ZERO
				elif t == T.COUNTER or (t == T.BAR and r == 1): # service counter and back bar, not the island
					source = 2
					coords = Vector2i.ZERO
			layer.set_cell(Vector2i(c, r), source, coords)
	# Draw order: Background, then Tiles, then labels and the cow lane line.
	# Hide the flat boxes the tiles replace.
	$Visuals.add_child(layer)
	$Visuals.move_child(layer, 1)
	for child in $Visuals.get_children():
		if child is ColorRect and child.name != "Background":
			child.visible = false

## One-tile atlas from a PNG. A square PNG of any size is scaled to ART_TILE, so a 48 px,
## 96 px or 192 px tile all land exactly on the grid.
func _art_source(tex: Texture2D) -> TileSetAtlasSource:
	var src := TileSetAtlasSource.new()
	src.texture = tex
	# Only touch the pixels when the PNG is not already the right size (reading pixels back
	# can fail on compressed textures in exported builds, so the normal 192 px case skips it).
	if tex.get_width() != ART_TILE or tex.get_height() != ART_TILE:
		var img: Image = tex.get_image()
		if img != null:
			img.resize(ART_TILE, ART_TILE, Image.INTERPOLATE_LANCZOS)
			src.texture = ImageTexture.create_from_image(img)
	src.texture_region_size = Vector2i(ART_TILE, ART_TILE)
	src.create_tile(Vector2i.ZERO)
	return src

func _tile_for(c: int, r: int) -> int:
	var checker := posmod(c + r, 2)
	if r < 0 or r >= 11:
		return T.CUSTOMER_A + checker   # top zone and customer area
	if r == 10:
		return T.WALL                   # front wall, under the counter
	if r == 0 or c == 0 or c == GRID_COLS - 1:
		return T.WALL                   # back wall and side walls
	if r == 1:
		return T.BAR                    # back bar
	if r == 9:
		return T.COUNTER
	if r >= ISLAND_ROW and r < ISLAND_ROW + ISLAND_ROWS \
			and c >= ISLAND_COL and c < ISLAND_COL + ISLAND_COLS:
		return T.BAR                    # island
	return T.FLOOR_A + checker

func _spawn_test_player() -> void:
	test_player = CharacterBody2D.new()
	test_player.set_script(PLAYER_SCRIPT)
	test_player.call("configure", 1, false)
	test_player.position = get_spawn_position(1)
	add_child(test_player)

func _physics_process(_delta: float) -> void:
	if test_player == null:
		return
	# Arrow keys or WASD, test only. In the real game phones set `direction`.
	var v := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	v.x += float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	v.y += float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	test_player.direction = v.limit_length(1.0)
