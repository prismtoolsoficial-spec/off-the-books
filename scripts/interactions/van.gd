extends Node3D
## Getaway van: drop cash bags in the open cargo bay, use the driver door to escape.

var _cargo: Area3D
var _secured_ids := {}

func _ready() -> void:
	var body := Node3D.new()
	add_child(body)
	# Local frame: van points along +X, cargo opening at -X.
	var L := 5.2
	var W := 2.0
	BuildUtils.box(self, Vector3(L - 1.0, 0.12, W), Vector3(-0.5, 0.55, 0), "van")           # floor
	BuildUtils.box(self, Vector3(L - 1.0, 1.75, 0.08), Vector3(-0.5, 1.45, W / 2), "van")    # side
	BuildUtils.box(self, Vector3(L - 1.0, 1.75, 0.08), Vector3(-0.5, 1.45, -W / 2), "van")
	BuildUtils.box(self, Vector3(L - 1.0, 0.08, W), Vector3(-0.5, 2.32, 0), "van")           # roof
	BuildUtils.box(self, Vector3(0.08, 1.75, W), Vector3(1.4, 1.45, 0), "trim_dark")          # bulkhead
	# cab
	BuildUtils.box(self, Vector3(1.1, 1.05, W), Vector3(2.0, 1.05, 0), "van")
	BuildUtils.mesh_box(self, Vector3(0.9, 0.75, W - 0.1), Vector3(1.95, 1.95, 0), "van")
	BuildUtils.mesh_box(self, Vector3(0.05, 0.62, W - 0.2), Vector3(2.42, 1.95, 0), "dark_glass", Vector3(0, 0, 18))
	BuildUtils.mesh_box(self, Vector3(0.7, 0.5, 0.02), Vector3(1.95, 2.0, W / 2 + 0.01), "dark_glass")
	BuildUtils.mesh_box(self, Vector3(0.7, 0.5, 0.02), Vector3(1.95, 2.0, -W / 2 - 0.01), "dark_glass")
	BuildUtils.mesh_box(self, Vector3(0.1, 0.25, W - 0.1), Vector3(2.58, 0.75, 0), "metal")
	for z in [-0.7, 0.7]:
		BuildUtils.mesh_box(self, Vector3(0.04, 0.14, 0.3), Vector3(2.57, 1.05, z), MatLib.emissive(Color(1, 0.95, 0.8), 2.0))
		BuildUtils.mesh_box(self, Vector3(0.04, 0.2, 0.15), Vector3(-2.96, 1.2, z * 1.25), MatLib.emissive(Color(0.8, 0.05, 0.05), 1.5))
	for p in [Vector3(1.7, 0.38, 1.0), Vector3(1.7, 0.38, -1.0), Vector3(-1.7, 0.38, 1.0), Vector3(-1.7, 0.38, -1.0)]:
		BuildUtils.cylinder(self, 0.38, 0.28, p, "rubber", Vector3(90, 0, 0), 18)
		BuildUtils.cylinder(self, 0.2, 0.3, p, "metal", Vector3(90, 0, 0), 12)
	# open rear doors
	BuildUtils.box(self, Vector3(0.06, 1.7, W / 2), Vector3(-3.3, 1.45, W / 2 + 0.45), "van", Vector3(0, 80, 0))
	BuildUtils.box(self, Vector3(0.06, 1.7, W / 2), Vector3(-3.3, 1.45, -W / 2 - 0.45), "van", Vector3(0, -80, 0))
	BuildUtils.label(self, "R&J PLUMBING", Vector3(-0.5, 1.6, W / 2 + 0.05), 48, Color(0.15, 0.25, 0.5))
	BuildUtils.label(self, "R&J PLUMBING", Vector3(-0.5, 1.6, -W / 2 - 0.05), 48, Color(0.15, 0.25, 0.5), Vector3(0, 180, 0))
	var l := OmniLight3D.new()
	l.position = Vector3(-0.8, 2.0, 0)
	l.light_color = Color(1.0, 0.85, 0.6)
	l.light_energy = 0.6
	l.omni_range = 3.0
	add_child(l)
	# Cargo zone
	_cargo = Area3D.new()
	_cargo.collision_layer = 0
	_cargo.collision_mask = MatLib.L_PROP
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(4.0, 1.6, W - 0.2)
	cs.shape = bs
	_cargo.add_child(cs)
	_cargo.position = Vector3(-0.6, 1.4, 0)
	add_child(_cargo)
	_cargo.body_entered.connect(_on_cargo)
	# Driver door interactable
	var door := StaticBody3D.new()
	door.set_script(preload("res://scripts/interactions/van_door.gd"))
	door.position = Vector3(1.95, 1.3, W / 2 + 0.05)
	add_child(door)
	var dcs := CollisionShape3D.new()
	var dbs := BoxShape3D.new()
	dbs.size = Vector3(1.0, 1.4, 0.12)
	dcs.shape = dbs
	door.add_child(dcs)
	BuildUtils.mesh_box(door, Vector3(0.18, 0.04, 0.05), Vector3(-0.3, 0.0, 0.03), "metal")

func _on_cargo(body: Node) -> void:
	if body.is_in_group("loot_bag") and not _secured_ids.has(body.get_instance_id()):
		_secured_ids[body.get_instance_id()] = true
		var v: int = body.value
		Sfx.play_ui("loot_secured")
		Game.secure_bag(v)
		body.remove_from_group("loot_bag")
		# Let it rest inside, but it can't be picked up again.
		body.secured = true
