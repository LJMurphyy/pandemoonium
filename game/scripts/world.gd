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

## Tile indices in the generated atlas (same order as TILE_COLORS).
enum T { FLOOR_A, FLOOR_B, WALL, BAR, COUNTER, CUSTOMER_A, CUSTOMER_B }
const TILE_COLORS: Array[Color] = [
	Color("d6cbb8"), Color("cbbfab"), Color("4b6681"), Color("5b6f85"),
	Color("6d7f94"), Color("9ea5ad"), Color("939aa2"),
]

## Turn off to go back to the plain colored boxes.
@export var use_tiles := true

var test_player: CharacterBody2D = null

func _ready() -> void:
	_sync_island()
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
	for node_name in ["Island", "IslandLabel"]:
		var c := $Visuals.get_node(node_name) as Control
		c.position = r.position
		c.size = r.size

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

## Paints the whole window with placeholder tiles (entry zone + 20 x 13 grid). Collision
## still comes from the Walls body in the scene. To use real art later, replace the
## generated texture below with a PNG atlas (48px tiles, same order as the T enum).
func _build_tiles() -> void:
	var img := Image.create_empty(TILE * TILE_COLORS.size(), TILE, false, Image.FORMAT_RGBA8)
	for i in TILE_COLORS.size():
		var base: Color = TILE_COLORS[i]
		var edge: Color = base.darkened(0.12)
		for x in TILE:
			for y in TILE:
				var on_edge := x == 0 or y == 0 or x == TILE - 1 or y == TILE - 1
				img.set_pixel(i * TILE + x, y, edge if on_edge else base)
	var source := TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(img)
	source.texture_region_size = Vector2i(TILE, TILE)
	for i in TILE_COLORS.size():
		source.create_tile(Vector2i(i, 0))
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE, TILE)
	tile_set.add_source(source, 0)

	var layer := TileMapLayer.new()
	layer.name = "Tiles"
	layer.tile_set = tile_set
	layer.position = GRID_ORIGIN
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for c in GRID_COLS:
		for r in range(-ENTRY_ROWS, GRID_ROWS):
			layer.set_cell(Vector2i(c, r), 0, Vector2i(_tile_for(c, r), 0))
	# Draw order: Background, then Tiles, then labels and the cow lane line.
	# Hide the flat boxes the tiles replace.
	$Visuals.add_child(layer)
	$Visuals.move_child(layer, 1)
	for child in $Visuals.get_children():
		if child is ColorRect and child.name != "Background":
			child.visible = false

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
