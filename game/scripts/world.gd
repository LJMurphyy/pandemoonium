extends Node2D
## The CoHo kitchen (World.tscn). Window is 960 x 720 = 20 x 15 tiles of 48 px.
##
## Everything on the map is placed in the editor, and gameplay code asks this script about it
## instead of hard-coding positions or rows:
##   Visuals/Floor      TileMapLayer: floor, planks (customer area) and walls
##   Visuals/Counters   TileMapLayer: counters, painted with the "Counter" terrain so edges and
##                      corners pick themselves (tileset: assets/sprites/tiles/cafe/)
##   Visuals/CounterFronts  fills itself in: each counter's front face, on the floor tile in
##                      front of it (scripts/map/counter_fronts.gd). Never paint it by hand.
##   Visuals/Decor      wall and floor decoration (scenes/map/decor/), no gameplay
##   Stations           WorkStation.tscn instances: kind, ingredient and art set in the Inspector
##   Props              things that stand on the map but aren't used (register, cups, tables)
##   Markers            meeting bell, order-ticket area
##   Customers          where customer cows walk and stand (customer_manager.gd)
##   PlayerSpawns       Spawn1-4
##
## Collision comes from the tiles (walls and counters are solid, see the tileset's physics layer),
## and so does counter space: every counter tile that nothing stands on and that a player can
## reach becomes a place to set one item down (get_counter_spots()).
## Each tile says what it is through the tileset's custom data `kind`:
##   "floor", "planks", "wall", "counter" or "counter_front"

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const WORKSTATION_SCRIPT = preload("res://scripts/workstation.gd")
const PROP_SCRIPT = preload("res://scripts/map/prop.gd")

const TILE := 48
const COW_SLOTS := 5
const WAIT_SPOTS := 4   # waiting area by the Serve counter (one per open order, see customer_manager.gd)
const COW_SPACING := 56 # px between standing cows (bodies are 34 px wide, plus room for their faces)
## A counter tile counts as covered when a station or prop overlaps this share of it.
const COVERED_SHARE := 0.2
const NEXT_TO: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
## How the counter tiles are drawn (tools/build_cafe_tiles.gd OUTLINE and CORNER, in screen px).
const COUNTER_OUTLINE := 3.0
const COUNTER_CORNER := 8.0

@onready var floor_layer: TileMapLayer = $Visuals/Floor
@onready var counter_layer: TileMapLayer = $Visuals/Counters

var test_player: CharacterBody2D = null

func _ready() -> void:
	# Draw by Y: a cow standing behind a tall station is hidden by it, and a cow standing in
	# front of one covers it. Stations and Props sort with the players (their nodes Y-sort too).
	y_sort_enabled = true
	# Pressing F6 on World.tscn runs it alone: drop in a keyboard-controlled test player.
	if get_tree().current_scene == self:
		_spawn_test_player()

# --- tiles ---------------------------------------------------------------

## What the map is at `cell`: "counter", "floor", "planks", "wall", or "" (nothing painted).
func tile_kind(cell: Vector2i) -> String:
	for layer in [counter_layer, floor_layer]:
		var data: TileData = layer.get_cell_tile_data(cell)
		if data != null:
			return str(data.get_custom_data("kind"))
	return ""

## Players can stand here: kitchen floor with no counter on it.
func is_walkable(cell: Vector2i) -> bool:
	return tile_kind(cell) == "floor"

## The cell under a point in World coordinates.
func cell_at(point: Vector2) -> Vector2i:
	return floor_layer.local_to_map(floor_layer.to_local(point))

## A cell's square in World coordinates.
func cell_rect(cell: Vector2i) -> Rect2:
	var center := floor_layer.to_global(floor_layer.map_to_local(cell)) - global_position
	return Rect2(center - Vector2(TILE, TILE) / 2.0, Vector2(TILE, TILE))

## The box around every walkable tile: players are kept inside it (a safety net, the tile
## collision does the real work).
func get_play_bounds() -> Rect2:
	var bounds := Rect2()
	for cell in floor_layer.get_used_cells():
		if is_walkable(cell):
			bounds = cell_rect(cell) if bounds.size == Vector2.ZERO else bounds.merge(cell_rect(cell))
	return bounds

## One entry per counter tile that can hold an item:
##   rect     the tile, in World coordinates
##   stand    the walkable tiles next to it (a player must be on one to use it)
##   outline  the countertop, relative to the tile centre
## A tile is skipped when a station, prop or the meeting bell covers it, or when no player can
## reach it.
func get_counter_spots() -> Array:
	var covered: Array[Rect2] = []
	for node in $Stations.get_children() + $Props.get_children():
		if "size" in node and node.get("blocks_counter") != false:
			covered.append(Rect2(node.position - node.size / 2.0, node.size))
	# the meeting bell stands on its tile too, so a press there always rings it
	covered.append(cell_rect(cell_at(get_meeting_bell_position())))
	var spots: Array = []
	for cell in counter_layer.get_used_cells():
		if tile_kind(cell) != "counter":
			continue
		var rect := cell_rect(cell)
		if covered.any(func(r: Rect2): return r.intersection(rect).get_area() > rect.get_area() * COVERED_SHARE):
			continue
		var stand: Array[Rect2] = []
		for step in NEXT_TO:
			if is_walkable(cell + step):
				stand.append(cell_rect(cell + step))
		if stand.is_empty():
			continue
		spots.append({"rect": rect, "stand": stand,
			"outline": Rect2(-TILE / 2.0, -TILE / 2.0, TILE, TILE), "top": counter_top_shape(cell)})
	return spots

## The countertop on a counter tile, as the tile art draws it, relative to the tile centre:
##   rect   the top inside its ink outline (sides joined to another counter run to the edge)
##   radii  corner radii [top-left, top-right, bottom-right, bottom-left]: only a top corner where
##          the counter really ends is round (the front face carries on below the bottom ones)
func counter_top_shape(cell: Vector2i) -> Dictionary:
	var joined := func(step: Vector2i) -> bool: return tile_kind(cell + step) == "counter"
	var n: bool = joined.call(Vector2i.UP)
	var e: bool = joined.call(Vector2i.RIGHT)
	var s: bool = joined.call(Vector2i.DOWN)
	var w: bool = joined.call(Vector2i.LEFT)
	var half := TILE / 2.0
	var o := COUNTER_OUTLINE
	var top_left := Vector2(-half + (0.0 if w else o), -half + (0.0 if n else o))
	var bottom_right := Vector2(half - (0.0 if e else o), half - (0.0 if s else o))
	var r := COUNTER_CORNER - o / 2.0 # the outline's inner edge
	return {"rect": Rect2(top_left, bottom_right - top_left),
		"radii": [r if not n and not w else 0.0, r if not n and not e else 0.0, 0.0, 0.0]}

# --- stations and markers ----------------------------------------------------

## Every WorkStation placed under Stations.
func get_stations() -> Array:
	return $Stations.get_children().filter(func(n): return n.get_script() == WORKSTATION_SCRIPT)

## Spawn point for player 1-4.
func get_spawn_position(player_number: int) -> Vector2:
	var spawns := $PlayerSpawns.get_children()
	return spawns[clampi(player_number, 1, spawns.size()) - 1].global_position

## Where the meeting bell is. Players press it from the floor next to it.
func get_meeting_bell_position() -> Vector2:
	return $Markers/MeetingBell.global_position

## Area reserved for the order tickets, so the HUD can size itself to fit.
func get_order_rail_rect() -> Rect2:
	var rail: Node2D = $Markers/OrderRail
	var box: ColorRect = rail.get_node("Box")
	return Rect2(rail.global_position + box.position, box.size)

## Any marker by name, e.g. get_marker("Markers/MeetingBell").
func get_marker(path: String) -> Vector2:
	return get_node(path).global_position

# --- customers -----------------------------------------------------------

## The register line: slot 1 is at the register (where a cow orders), 2-5 queue behind it.
func get_cow_slot(index: int) -> Vector2:
	return $Customers.get_node("CowSlot%d" % clampi(index, 1, COW_SLOTS)).global_position

## Off-screen point below the bottom edge where cows walk in from.
func get_cow_entrance() -> Vector2:
	return $Customers/CowEntrance.global_position

## Off-screen point on the right where cows leave.
func get_cow_exit() -> Vector2:
	return $Customers/CowExit.global_position

## Where customer_manager.gd's cows walk and stand. Keys (see customer_manager.gd):
##   door     off-screen point below where they walk in
##   front_y  the front row: the walkway, and where they take drinks from the counter
##   line     the register line (CowSlot1-5): [0] is at the register
##   wait     the waiting area in the back row around Serve, best spot (nearest Serve) first
##   pickup   one point in the front row per Serve drink spot (main.gd fills these in from the
##            Serve station; these defaults assume 2 spots 48 px apart)
##   exit     off-screen point on the right where served cows walk out
func get_customer_layout() -> Dictionary:
	var line: Array = []
	for i in COW_SLOTS:
		line.append(get_cow_slot(i + 1))
	var back_y: float = line[0].y
	var front_y := back_y - TILE
	var serve: Node2D = $Stations.get_node("Serve")
	var serve_x: float = serve.position.x
	var wait: Array = []
	var right_edge := cell_rect(floor_layer.get_used_rect().end).position.x - TILE / 2.0 # last column's centre
	# Nearest Serve first, going right: the register line and the door are to the left of Serve,
	# so waiting cows never stand in the queue or in the way of cows walking in. Past the right
	# edge they fill in to the left of Serve instead.
	var k := 0
	while wait.size() < WAIT_SPOTS:
		var x := serve_x + 8.0 + COW_SPACING * k
		k += 1
		if x > right_edge:
			x = serve_x + 8.0 - COW_SPACING * (k - ceili((right_edge - serve_x - 8.0) / COW_SPACING) - 1)
		wait.append(Vector2(x, back_y))
	var pickup: Array = [Vector2(serve_x - 24, front_y), Vector2(serve_x + 24, front_y)]
	return {"door": get_cow_entrance(), "front_y": front_y, "line": line, "wait": wait,
		"pickup": pickup, "exit": Vector2(get_cow_exit().x, front_y)}

# --- F6 test player ---------------------------------------------------------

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
