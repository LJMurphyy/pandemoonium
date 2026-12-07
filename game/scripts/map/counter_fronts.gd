@tool
extends TileMapLayer
## Puts each counter's front face on the floor tile in front of it, so a counter tile is all
## countertop. Nothing to paint by hand: whenever the `counters` layer changes (in the editor
## too), every counter tile with no counter below it gets a face on the tile below. A face runs
## on into its neighbours and gets rounded ends where the counter stops.
## The face tiles are the TileSet tiles whose custom data `kind` is "counter_front", laid out
## by mask W 1 + E 2 (see tools/build_cafe_tiles.gd).

@export var counters: TileMapLayer:
	set(value):
		if counters != null and counters.changed.is_connected(rebuild):
			counters.changed.disconnect(rebuild)
		counters = value
		if counters != null and is_inside_tree():
			counters.changed.connect(rebuild)
			rebuild()

func _ready() -> void:
	if counters != null and not counters.changed.is_connected(rebuild):
		counters.changed.connect(rebuild)
	rebuild()

## A counter whose south side is open: its face shows on the tile below.
func has_face(cell: Vector2i) -> bool:
	return _is_counter(cell) and not _is_counter(cell + Vector2i.DOWN)

func rebuild() -> void:
	if counters == null or tile_set == null:
		return
	var source := _front_source()
	if source == -1:
		return
	clear()
	for cell in counters.get_used_cells():
		if not has_face(cell):
			continue
		var mask := (1 if has_face(cell + Vector2i.LEFT) else 0) + (2 if has_face(cell + Vector2i.RIGHT) else 0)
		set_cell(cell + Vector2i.DOWN, source, Vector2i(mask, 0))

func _is_counter(cell: Vector2i) -> bool:
	var data := counters.get_cell_tile_data(cell)
	return data != null and data.get_custom_data("kind") == "counter"

func _front_source() -> int:
	for i in tile_set.get_source_count():
		var id := tile_set.get_source_id(i)
		var src := tile_set.get_source(id) as TileSetAtlasSource
		if src != null and src.has_tile(Vector2i.ZERO) and src.get_tile_data(Vector2i.ZERO, 0).get_custom_data("kind") == "counter_front":
			return id
	return -1
