class_name Blood
## Blood effects: impact spray, wall/floor splatter (projected decals),
## trails of drops and growing pools under bodies. Decal count is capped
## so long firefights don't cost frame time.

const MAX_DECALS := 90
const TEX := "res://assets/textures/"

static var _decals: Array[Decal] = []
static var _tex := {}
static var _spray_mesh: QuadMesh
static var _mist_mesh: QuadMesh

static func _t(n: String) -> Texture2D:
	if not _tex.has(n):
		_tex[n] = load(TEX + n + ".png")
	return _tex[n]

static func _root(from: Node) -> Node:
	return from.get_tree().current_scene

## Decal oriented so it projects onto a surface with normal `nrm`.
static func decal(from: Node, pos: Vector3, nrm: Vector3, size: float, tex_name: String, depth := 0.4) -> Decal:
	var root := _root(from)
	if root == null:
		return null
	var d := Decal.new()
	d.texture_albedo = _t(tex_name)
	d.size = Vector3(size, depth, size)
	d.cull_mask = 1
	d.normal_fade = 0.35
	d.upper_fade = 0.15
	d.lower_fade = 0.15
	d.albedo_mix = 1.0
	d.modulate = Color(1, 1, 1, 0.95)
	root.add_child(d)
	var y := nrm.normalized()
	var ref := Vector3.UP if abs(y.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var x := ref.cross(y).normalized()
	var z := x.cross(y).normalized()
	var b := Basis(x, y, z).rotated(y, randf() * TAU)
	d.global_transform = Transform3D(b, pos + y * (depth * 0.25))
	_decals.append(d)
	_trim()
	return d

static func _trim() -> void:
	_decals = _decals.filter(func(x): return is_instance_valid(x))
	while _decals.size() > MAX_DECALS:
		var old: Decal = _decals.pop_front()
		if is_instance_valid(old):
			old.queue_free()

static func clear_all() -> void:
	for d in _decals:
		if is_instance_valid(d):
			d.queue_free()
	_decals.clear()

static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

## Particle burst at the wound: thick droplets that fall + a short red mist.
static func spray(from: Node, pos: Vector3, dir: Vector3, strength := 1.0) -> void:
	var root := _root(from)
	if root == null:
		return
	if _spray_mesh == null:
		_spray_mesh = QuadMesh.new()
		_spray_mesh.size = Vector2.ONE
		_spray_mesh.material = _mat(Color(0.55, 0.02, 0.02))
		_mist_mesh = QuadMesh.new()
		_mist_mesh.size = Vector2.ONE
		_mist_mesh.material = _mat(Color(0.6, 0.04, 0.04, 0.45))
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	# droplets
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = int(34 * strength)
	p.lifetime = 0.9
	p.explosiveness = 0.95
	p.direction = dir.normalized()
	p.spread = 28.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 6.5 * strength
	p.gravity = Vector3(0, -11, 0)
	p.scale_amount_min = 0.018
	p.scale_amount_max = 0.05
	p.mesh = _spray_mesh
	p.local_coords = false
	root.add_child(p)
	p.global_position = pos
	p.emitting = true
	# mist puff
	var m := CPUParticles3D.new()
	m.one_shot = true
	m.amount = 10
	m.lifetime = 0.45
	m.explosiveness = 1.0
	m.direction = dir.normalized()
	m.spread = 60.0
	m.initial_velocity_min = 0.4
	m.initial_velocity_max = 1.6
	m.gravity = Vector3(0, -1, 0)
	m.scale_amount_min = 0.12
	m.scale_amount_max = 0.3 * strength
	m.color_ramp = grad
	m.mesh = _mist_mesh
	root.add_child(m)
	m.global_position = pos
	m.emitting = true
	from.get_tree().create_timer(1.5).timeout.connect(func():
		if is_instance_valid(p): p.queue_free()
		if is_instance_valid(m): m.queue_free())

## Full bullet wound: spray + splatter on whatever is behind the victim
## (exit wound) + drops on the floor below.
static func wound(from: Node, pos: Vector3, dir: Vector3, exclude: Array[RID], strength := 1.0) -> void:
	spray(from, pos, dir, strength)
	spray(from, pos, -dir * 0.5 + Vector3.UP * 0.2, strength * 0.4)
	var space := (from as Node3D).get_world_3d().direct_space_state
	# exit splatter on wall/floor behind
	var q := PhysicsRayQueryParameters3D.create(pos, pos + (dir.normalized() + Vector3(0, -0.25, 0)) * 3.2)
	q.collision_mask = MatLib.L_WORLD
	q.exclude = exclude
	var h := space.intersect_ray(q)
	if not h.is_empty():
		var near: float = 1.0 - clamp(pos.distance_to(h.position) / 3.2, 0.0, 1.0)
		decal(from, h.position, h.normal, lerp(0.5, 1.3, near) * strength, "blood_splat_%d" % (randi() % 3))
	# drops on the floor
	var q2 := PhysicsRayQueryParameters3D.create(pos, pos + Vector3(randf_range(-0.4, 0.4), -3.0, randf_range(-0.4, 0.4)))
	q2.collision_mask = MatLib.L_WORLD
	q2.exclude = exclude
	var h2 := space.intersect_ray(q2)
	if not h2.is_empty():
		decal(from, h2.position, h2.normal, randf_range(0.5, 0.9), "blood_drops")

## A pool that spreads out under a body over a few seconds.
static func pool(from: Node, pos: Vector3, max_size := 1.8) -> void:
	var space := (from as Node3D).get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.5, pos + Vector3.DOWN * 1.5)
	q.collision_mask = MatLib.L_WORLD
	var h := space.intersect_ray(q)
	var at: Vector3 = pos if h.is_empty() else h.position
	var d := decal(from, at, Vector3.UP, 0.2, "blood_pool", 0.3)
	if d == null:
		return
	var tw := d.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(d, "size", Vector3(max_size, 0.3, max_size), 7.0)

## Small drips (wounded NPCs still moving, injured player).
static func drip(from: Node, pos: Vector3) -> void:
	var space := (from as Node3D).get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.3, pos + Vector3.DOWN * 2.0)
	q.collision_mask = MatLib.L_WORLD
	var h := space.intersect_ray(q)
	if not h.is_empty():
		decal(from, h.position, h.normal, randf_range(0.25, 0.45), "blood_drops", 0.25)
