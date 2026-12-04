class_name LevelBase
extends Node3D
## Shared level API: a named waypoint graph (AStar3D) that NPCs path on,
## plus spawn points and an "indoors" test used for footstep sounds.

var astar := AStar3D.new()
var wp := {}              # name -> id
var wp_pos := {}          # name -> Vector3
var player_spawn := Vector3.ZERO
var player_spawn_yaw := 0.0
var police_spawns: Array[String] = []   # waypoint names where cops enter

func _enter_tree() -> void:
	add_to_group("level")

func build() -> void:
	pass

func add_wp(n: String, p: Vector3) -> void:
	var id := wp.size()
	wp[n] = id
	wp_pos[n] = p
	astar.add_point(id, p)

func link(a: String, b: String) -> void:
	if not wp.has(a) or not wp.has(b):
		push_error("Bad waypoint link %s - %s" % [a, b])
		return
	astar.connect_points(wp[a], wp[b])

func link_chain(names: Array) -> void:
	for i in names.size() - 1:
		link(names[i], names[i + 1])

func nearest_wp(p: Vector3) -> int:
	return astar.get_closest_point(Vector3(p.x, 0, p.z))

func nearest_wp_name(p: Vector3) -> String:
	var id := nearest_wp(p)
	for k in wp.keys():
		if wp[k] == id:
			return k
	return ""

func path_between(from: Vector3, to_name: String) -> PackedVector3Array:
	return astar.get_point_path(nearest_wp(from), wp[to_name])

func path_to_point(from: Vector3, to: Vector3) -> PackedVector3Array:
	return astar.get_point_path(nearest_wp(from), nearest_wp(to))

func is_indoors(_p: Vector3) -> bool:
	return false
