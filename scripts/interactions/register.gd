extends StaticBody3D
## Cash register. Instant if the clerk is cooperating, otherwise must be forced.

const CASH := 640
var state := 0  # 0 closed, 1 looted
var _drawer: Node3D

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("register")
	collision_layer = MatLib.L_WORLD | MatLib.L_INTERACT
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.45, 0.3, 0.45)
	cs.shape = bs
	cs.position.y = 0.15
	add_child(cs)
	BuildUtils.mesh_box(self, Vector3(0.45, 0.12, 0.45), Vector3(0, 0.06, 0), "trim_dark")
	_drawer = BuildUtils.mesh_box(self, Vector3(0.4, 0.08, 0.4), Vector3(0, 0.06, 0.0), "metal_dark")
	BuildUtils.mesh_box(self, Vector3(0.36, 0.16, 0.22), Vector3(0, 0.2, -0.08), "trim_dark", Vector3(-25, 0, 0))
	BuildUtils.mesh_box(self, Vector3(0.22, 0.1, 0.02), Vector3(0, 0.33, -0.12), MatLib.emissive(Color(0.15, 0.55, 0.4), 0.5), Vector3(-10, 0, 0))
	BuildUtils.label(self, "$0.00", Vector3(0, 0.34, -0.105), 24, Color(0.05, 0.2, 0.1), Vector3(-10, 0, 0))

func _clerk_cooperating() -> bool:
	for n in get_tree().get_nodes_in_group("npc"):
		if n.role == "clerk" and n.is_surrendered():
			return true
	return false

func get_prompt(_player: Node) -> String:
	if state == 1:
		return ""
	if Game.phase == Game.Phase.CASING:
		return "Cash register  -  mask up first [G]"
	if _clerk_cooperating():
		return "Take the register cash ($%d)" % CASH
	return "Force the register open (hold)"

func get_hold_time(_player: Node) -> float:
	if Game.phase == Game.Phase.CASING or _clerk_cooperating():
		return 0.0
	return 2.5

func interact(_player: Node) -> void:
	if state == 1:
		return
	if Game.phase == Game.Phase.CASING:
		Events.hint.emit("Put your mask on first [G]")
		return
	state = 1
	Sfx.play_at("register_open", global_position)
	var tw := create_tween()
	tw.tween_property(_drawer, "position:z", 0.3, 0.25)
	await get_tree().create_timer(0.35).timeout
	Sfx.play_at("cash", global_position)
	Game.add_loot(CASH, "register cash")
	Game.set_flag(&"register_looted")
	remove_from_group("interactable")
