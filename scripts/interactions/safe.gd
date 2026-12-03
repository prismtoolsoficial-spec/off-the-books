extends StaticBody3D
## Office safe. Cracking takes a few seconds and is noisy. Spawns cash bags.

var opened := false
var _door: Node3D

func _ready() -> void:
	add_to_group("interactable")
	collision_layer = MatLib.L_WORLD | MatLib.L_INTERACT
	collision_mask = 0
	var s := Vector3(0.9, 1.1, 0.75)
	# hollow body: back, sides, top, bottom
	_wall(Vector3(s.x, s.y, 0.08), Vector3(0, s.y / 2, -s.z / 2 + 0.04))
	_wall(Vector3(0.08, s.y, s.z), Vector3(-s.x / 2 + 0.04, s.y / 2, 0))
	_wall(Vector3(0.08, s.y, s.z), Vector3(s.x / 2 - 0.04, s.y / 2, 0))
	_wall(Vector3(s.x, 0.08, s.z), Vector3(0, s.y - 0.04, 0))
	_wall(Vector3(s.x, 0.12, s.z), Vector3(0, 0.06, 0))
	BuildUtils.mesh_box(self, Vector3(s.x - 0.16, 0.04, s.z - 0.15), Vector3(0, 0.55, 0), "metal_dark")
	# The door body itself sits on the hinge and rotates (keeps collision in sync).
	var db := AnimatableBody3D.new()
	db.collision_layer = MatLib.L_WORLD | MatLib.L_INTERACT
	db.position = Vector3(-s.x / 2, 0, s.z / 2)
	add_child(db)
	_door = db
	db.add_to_group("interactable")
	db.set_meta("owner_node", self)
	var vis := Node3D.new()
	vis.position = Vector3(s.x / 2, s.y / 2, 0.05)
	db.add_child(vis)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(s.x, s.y, 0.1)
	cs.shape = bs
	cs.position = vis.position
	db.add_child(cs)
	BuildUtils.mesh_box(vis, Vector3(s.x, s.y, 0.1), Vector3.ZERO, "safe")
	BuildUtils.cylinder(vis, 0.11, 0.05, Vector3(0.1, 0.1, 0.07), "metal", Vector3(90, 0, 0), 20)
	BuildUtils.mesh_box(vis, Vector3(0.05, 0.25, 0.05), Vector3(-0.2, 0.1, 0.08), "metal")
	BuildUtils.label(vis, "STEELGUARD", Vector3(0, 0.4, 0.052), 28, Color(0.8, 0.7, 0.3))

func _wall(size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = pos
	add_child(cs)
	BuildUtils.mesh_box(self, size, pos, "safe")

func get_prompt(_player: Node) -> String:
	if opened:
		return ""
	if Game.phase == Game.Phase.CASING:
		return "Safe  -  mask up first [G]"
	return "Crack the safe (hold)"

func get_hold_time(_player: Node) -> float:
	return 0.0 if (opened or Game.phase == Game.Phase.CASING) else 4.0

func on_hold_tick() -> void:
	# Cracking is loud work.
	Events.noise_made.emit(global_position, 10.0, &"drill")

func interact(_player: Node) -> void:
	if opened:
		return
	if Game.phase == Game.Phase.CASING:
		Events.hint.emit("Put your mask on first [G]")
		return
	opened = true
	Sfx.play_at("safe_open", global_position)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_door, "rotation:y", deg_to_rad(-105), 1.2)
	Game.set_flag(&"safe_open")
	# Two cash bags + loose bills.
	for i in 2:
		var bag := LevelProps.make_cash_bag(1500 + i * 250)
		get_parent().add_child(bag)
		bag.global_position = to_global(Vector3(-0.18 + i * 0.36, 0.25 if i == 0 else 0.7, 0.05))
	var cash := LevelProps.make_cash_stack(300)
	get_parent().add_child(cash)
	cash.global_position = to_global(Vector3(0.15, 0.62, 0.0))
