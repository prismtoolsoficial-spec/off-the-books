class_name LevelProps
## Factory for physics props and loot. Keeps construction code out of the
## level builder and lets future systems (or the network layer) spawn them.

const PropScript := preload("res://scripts/interactions/prop.gd")
const LootScript := preload("res://scripts/interactions/loot_pickup.gd")

static func _prop(prop_name: String, mass: float, shape: Shape3D, sound := "drop_thud") -> Prop:
	var p: Prop = PropScript.new()
	p.display_name = prop_name
	p.mass = mass
	p.impact_sound = sound
	var cs := CollisionShape3D.new()
	cs.shape = shape
	p.add_child(cs)
	return p

static func product_material(cell: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/products_atlas.png")
	m.uv1_scale = Vector3(0.75, 0.5, 1.0)
	m.uv1_offset = Vector3((cell % 4) * 0.25, (cell / 4) * 0.25, 0)
	m.roughness = 0.55
	return m

static var _prod_mats := {}
static func product_mat_cached(cell: int) -> StandardMaterial3D:
	if not _prod_mats.has(cell):
		_prod_mats[cell] = product_material(cell)
	return _prod_mats[cell]

static func make_box_product(cell: int, size := Vector3(0.2, 0.3, 0.07)) -> Prop:
	var bs := BoxShape3D.new()
	bs.size = size
	var p := _prop("cereal box", 0.4, bs, "pickup")
	BuildUtils.mesh_box(p, size, Vector3.ZERO, product_mat_cached(cell))
	return p

static func make_can(col: Color) -> Prop:
	var cs := CylinderShape3D.new()
	cs.radius = 0.035
	cs.height = 0.12
	var p := _prop("soda can", 0.35, cs, "can_hit")
	BuildUtils.cylinder(p, 0.035, 0.12, Vector3.ZERO, MatLib.color(col, 0.3, 0.6), Vector3.ZERO, 12)
	return p

static func make_bottle(col: Color) -> Prop:
	var cs := CylinderShape3D.new()
	cs.radius = 0.04
	cs.height = 0.28
	var p := _prop("bottle", 0.6, cs, "can_hit")
	BuildUtils.cylinder(p, 0.04, 0.2, Vector3(0, -0.04, 0), MatLib.glass(Color(col.r, col.g, col.b, 0.75)), Vector3.ZERO, 12)
	BuildUtils.cylinder(p, 0.015, 0.08, Vector3(0, 0.1, 0), MatLib.glass(Color(col.r, col.g, col.b, 0.75)), Vector3.ZERO, 8)
	BuildUtils.cylinder(p, 0.041, 0.07, Vector3(0, -0.04, 0), MatLib.color(Color(0.95, 0.95, 0.9)), Vector3.ZERO, 12)
	return p

static func make_carton() -> Prop:
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.5, 0.36, 0.4)
	var p := _prop("cardboard box", 2.5, bs, "drop_thud")
	BuildUtils.mesh_box(p, bs.size, Vector3.ZERO, "cardboard")
	BuildUtils.mesh_box(p, Vector3(0.51, 0.05, 0.08), Vector3(0, 0.16, 0), MatLib.color(Color(0.75, 0.68, 0.5), 0.6))
	return p

static func make_cone() -> Prop:
	var cs := CylinderShape3D.new()
	cs.radius = 0.16
	cs.height = 0.6
	var p := _prop("traffic cone", 1.5, cs, "drop_thud")
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.03
	cm.bottom_radius = 0.17
	cm.height = 0.58
	mi.mesh = cm
	mi.material_override = MatLib.color(Color(0.95, 0.38, 0.05), 0.6)
	p.add_child(mi)
	BuildUtils.mesh_box(p, Vector3(0.4, 0.03, 0.4), Vector3(0, -0.29, 0), MatLib.color(Color(0.95, 0.38, 0.05), 0.6))
	BuildUtils.cylinder(p, 0.09, 0.08, Vector3(0, 0.05, 0), "paint_white", Vector3.ZERO, 12)
	return p

static func make_basket() -> Prop:
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.45, 0.22, 0.32)
	var p := _prop("shopping basket", 0.8, bs, "drop_thud")
	var red := MatLib.color(Color(0.75, 0.08, 0.08), 0.5)
	BuildUtils.mesh_box(p, Vector3(0.45, 0.02, 0.32), Vector3(0, -0.1, 0), red)
	BuildUtils.mesh_box(p, Vector3(0.45, 0.2, 0.02), Vector3(0, 0, 0.15), red)
	BuildUtils.mesh_box(p, Vector3(0.45, 0.2, 0.02), Vector3(0, 0, -0.15), red)
	BuildUtils.mesh_box(p, Vector3(0.02, 0.2, 0.32), Vector3(0.22, 0, 0), red)
	BuildUtils.mesh_box(p, Vector3(0.02, 0.2, 0.32), Vector3(-0.22, 0, 0), red)
	BuildUtils.mesh_box(p, Vector3(0.03, 0.02, 0.3), Vector3(0, 0.16, 0), "trim_dark")
	return p

static func make_cash_bag(amount: int) -> Prop:
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.55, 0.32, 0.32)
	var p := _prop("cash bag", 9.0, bs, "drop_thud")
	p.value = amount
	p.heavy = true
	p.hold_distance = 1.3
	var canvas := MatLib.color(Color(0.2, 0.22, 0.2), 0.9)
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.16
	cm.height = 0.55
	mi.mesh = cm
	mi.rotation_degrees = Vector3(0, 0, 90)
	mi.material_override = canvas
	p.add_child(mi)
	BuildUtils.mesh_box(p, Vector3(0.2, 0.12, 0.02), Vector3(0, 0.0, 0.16), MatLib.color(Color(0.9, 0.75, 0.2), 0.6))
	BuildUtils.label(p, "$", Vector3(0, 0.0, 0.172), 48, Color(0.1, 0.1, 0.1))
	BuildUtils.mesh_box(p, Vector3(0.3, 0.02, 0.04), Vector3(0, 0.2, 0), "trim_dark")
	return p

static func make_cash_stack(amount: int, item_name := "cash stack") -> LootPickup:
	var l: LootPickup = LootScript.new()
	l.display_name = item_name
	l.value = amount
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.22, 0.1, 0.14)
	cs.shape = bs
	l.add_child(cs)
	var green := MatLib.color(Color(0.45, 0.6, 0.42), 0.8)
	BuildUtils.mesh_box(l, Vector3(0.16, 0.035, 0.07), Vector3(-0.03, -0.02, 0), green)
	BuildUtils.mesh_box(l, Vector3(0.16, 0.035, 0.07), Vector3(0.03, 0.016, 0.02), green, Vector3(0, 15, 0))
	BuildUtils.mesh_box(l, Vector3(0.03, 0.04, 0.072), Vector3(-0.03, -0.02, 0), MatLib.color(Color(0.85, 0.8, 0.6)))
	return l

static func make_small_loot(item_name: String, amount: int, size: Vector3, m) -> LootPickup:
	var l: LootPickup = LootScript.new()
	l.display_name = item_name
	l.value = amount
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size + Vector3(0.06, 0.06, 0.06)
	cs.shape = bs
	l.add_child(cs)
	BuildUtils.mesh_box(l, size, Vector3.ZERO, m)
	return l
