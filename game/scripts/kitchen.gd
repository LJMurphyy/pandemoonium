class_name Kitchen
extends Node2D
# floor, counters and stations, the game adds this scene, listens to station_finished,
# and calls station_in_reach / reset_stations

signal station_finished(station: Station, player)

func _ready() -> void:
	for station in get_stations():
		station.finished.connect(station_finished.emit)

func get_stations() -> Array[Station]:
	var out: Array[Station] = []
	for node in find_children("*", "", true, false):
		if node is Station:
			out.append(node)
	return out

# closest station whose interact zone the body is standing in, or null
func station_in_reach(body: Node2D) -> Station:
	var best: Station = null
	var best_dist := INF
	for station in get_stations():
		if station.zone.overlaps_body(body):
			var dist := body.global_position.distance_to(station.global_position)
			if dist < best_dist:
				best_dist = dist
				best = station
	return best

func reset_stations() -> void:
	for station in get_stations():
		station.reset()
