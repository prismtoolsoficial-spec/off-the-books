extends StaticBody3D
## Breakable window pane. Shatters on bullet hits into a few short-lived shards.

var size := Vector3(2.0, 1.8, 0.02)
var broken := false
var _mesh: MeshInstance3D

func setup(sz: Vector3) -> void:
	size = sz

func _ready() -> void:
	add_to_group("glass")
	collision_layer = MatLib.L_WORLD | MatLib.L_GLASS
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(size.x, size.y, 0.06)
	cs.shape = bs
	add_child(cs)
	_mesh = BuildUtils.mesh_box(self, size, Vector3.ZERO, MatLib.glass())
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func on_bullet_hit(pos: Vector3, dir: Vector3, _dmg := 0.0) -> void:
	if broken:
		return
	broken = true
	Sfx.play_at("glass_break", pos, 2.0)
	Events.noise_made.emit(pos, 18.0, &"glass")
	_mesh.visible = false
	collision_layer = 0
	for c in get_children():
		if c is CollisionShape3D:
			c.set_deferred("disabled", true)
	var rng := RandomNumberGenerator.new()
	for i in 7:
		var shard := RigidBody3D.new()
		shard.collision_layer = MatLib.L_PROP
		shard.collision_mask = MatLib.L_WORLD
		shard.mass = 0.2
		var scs := CollisionShape3D.new()
		var sbs := BoxShape3D.new()
		var w := rng.randf_range(0.12, 0.35)
		sbs.size = Vector3(w, w * 0.8, 0.02)
		scs.shape = sbs
		shard.add_child(scs)
		var mi := BuildUtils.mesh_box(shard, sbs.size, Vector3.ZERO, MatLib.glass(Color(0.8, 0.9, 0.95, 0.4)))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_parent().add_child(shard)
		shard.global_position = global_position + global_basis * Vector3(rng.randf_range(-size.x / 2, size.x / 2), rng.randf_range(-size.y / 2, size.y / 2), 0)
		shard.rotation = Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU
		shard.linear_velocity = dir * rng.randf_range(1.0, 3.0) + Vector3(0, rng.randf_range(0, 1.5), 0)
		get_tree().create_timer(6.0).timeout.connect(shard.queue_free)
	# glints
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 40
	p.lifetime = 1.2
	p.explosiveness = 0.95
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(size.x / 2, size.y / 2, 0.02)
	p.direction = dir
	p.spread = 50
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 3.5
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.02
	p.scale_amount_max = 0.05
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE
	qm.material = MatLib.emissive(Color(0.85, 0.95, 1.0), 1.0)
	p.mesh = qm
	add_child(p)
	p.emitting = true
