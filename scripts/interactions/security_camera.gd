extends StaticBody3D
## Ceiling security camera. Sweeps left/right. If it sees you masked (or
## carrying loot) long enough while someone is watching the monitors, the
## alarm goes off. Shoot it (the guard notices a dead feed after a while)
## or loop the feeds at the security console.

const RANGE := 13.0
const HALF_FOV := 0.6       # radians (~34 deg)
@export var sweep_deg := 40.0
@export var sweep_speed := 0.35

var destroyed := false
var detect := 0.0
var _pivot: Node3D
var _led: MeshInstance3D
var _cone: MeshInstance3D
var _t := 0.0
var _tick := 0.0
var _dead_feed_t := -1.0
var _led_mat: StandardMaterial3D
var _cone_mat: StandardMaterial3D

func _ready() -> void:
	add_to_group("security_camera")
	collision_layer = MatLib.L_WORLD
	collision_mask = 0
	_t = randf() * 10.0
	BuildUtils.mesh_box(self, Vector3(0.12, 0.12, 0.12), Vector3(0, -0.06, 0), "metal_dark")
	_pivot = Node3D.new()
	_pivot.position = Vector3(0, -0.18, 0)
	add_child(_pivot)
	var head := Node3D.new()
	head.rotation_degrees.x = -28
	_pivot.add_child(head)
	BuildUtils.mesh_box(head, Vector3(0.16, 0.14, 0.34), Vector3(0, 0, 0.12), "paint_white")
	BuildUtils.cylinder(head, 0.05, 0.04, Vector3(0, 0, 0.3), "trim_dark", Vector3(90, 0, 0), 12)
	_led_mat = StandardMaterial3D.new()
	_led_mat.emission_enabled = true
	_led_mat.albedo_color = Color(0.2, 1, 0.3)
	_led_mat.emission = Color(0.2, 1, 0.3)
	_led_mat.emission_energy_multiplier = 3.0
	_led = BuildUtils.mesh_box(head, Vector3(0.025, 0.025, 0.01), Vector3(0.05, 0.05, 0.295), _led_mat)
	# visible view cone (helps the player read the sweep)
	_cone = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = tan(HALF_FOV) * 4.0
	cm.height = 4.0
	cm.radial_segments = 16
	cm.cap_bottom = false
	cm.cap_top = false
	_cone.mesh = cm
	_cone_mat = StandardMaterial3D.new()
	_cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cone_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cone_mat.albedo_color = Color(0.3, 0.6, 1.0, 0.05)
	_cone.material_override = _cone_mat
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cone.rotation_degrees.x = 90
	_cone.position = Vector3(0, 0, 0.3 + 2.0)
	head.add_child(_cone)
	_cone.set_meta("head", head)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.3, 0.35, 0.4)
	cs.shape = bs
	cs.position = Vector3(0, -0.15, 0.1)
	add_child(cs)

func watched() -> bool:
	if Game.has_flag(&"cams_off"):
		return false
	for n in get_tree().get_nodes_in_group("cam_watcher"):
		if n.state != NPC.State.DOWN and n.state != NPC.State.TIED and n.state != NPC.State.SURRENDER:
			return true
	return false

func _lens() -> Node3D:
	return _cone.get_meta("head")

func _process(delta: float) -> void:
	if destroyed:
		return
	var on := not Game.has_flag(&"cams_off")
	_cone.visible = on
	if not on:
		_led_mat.emission = Color(0.1, 0.1, 0.1)
		return
	if detect <= 0.01:
		_t += delta * sweep_speed
		_pivot.rotation.y = sin(_t) * deg_to_rad(sweep_deg)
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.15
		_scan(0.15)
	var c := Color(0.2, 1, 0.3).lerp(Color(1, 0.1, 0.05), detect)
	_led_mat.emission = c
	_led_mat.albedo_color = c
	_cone_mat.albedo_color = Color(0.3, 0.6, 1.0, 0.05).lerp(Color(1, 0.15, 0.1, 0.12), detect)
	if _dead_feed_t > 0.0:
		_dead_feed_t -= delta

func _scan(dt: float) -> void:
	if Game.alarm_on:
		detect = 0.0
		return
	var p: Player = get_tree().get_first_node_in_group("player")
	if p == null or p.dead:
		return
	var hostile := p.masked or p.interactor.is_holding_heavy()
	var lens := _lens()
	var eye := lens.global_position
	var target := p.global_position + Vector3.UP * (0.9 if p.is_crouching() else 1.3)
	var to := target - eye
	var seen := false
	if hostile and to.length() < RANGE:
		var fwd := lens.global_basis.z
		if fwd.dot(to.normalized()) > cos(HALF_FOV + 0.1):
			var q := PhysicsRayQueryParameters3D.create(eye, target)
			q.collision_mask = MatLib.L_WORLD
			q.exclude = [get_rid()]
			seen = get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	if seen and watched():
		var rate := 1.4 if to.length() < 7.0 else 0.8
		detect = min(1.0, detect + rate * dt)
		# track the target
		var local := global_transform.affine_inverse() * target
		_pivot.rotation.y = lerp_angle(_pivot.rotation.y, atan2(local.x, local.z), 0.3)
		if detect >= 1.0:
			Game.raise_alarm("A security camera spotted you")
	else:
		detect = max(0.0, detect - dt * 0.5)

func on_bullet_hit(pos: Vector3, dir: Vector3, _dmg := 0.0) -> void:
	if destroyed:
		return
	destroyed = true
	detect = 0.0
	Sfx.play_at("glass_break", pos, -4.0)
	_cone.visible = false
	_led_mat.emission = Color.BLACK
	_led_mat.albedo_color = Color.BLACK
	_pivot.rotation.x = 0.7
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 24
	p.lifetime = 0.6
	p.explosiveness = 1.0
	p.direction = -dir
	p.spread = 60
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0, -9, 0)
	p.scale_amount_min = 0.01
	p.scale_amount_max = 0.025
	var qm := QuadMesh.new()
	qm.material = MatLib.emissive(Color(1, 0.8, 0.4), 4.0)
	p.mesh = qm
	add_child(p)
	p.global_position = pos
	p.emitting = true
	if watched() and not Game.alarm_on:
		Events.hint.emit("Camera down. Security will notice the dead feed soon...")
		get_tree().create_timer(15.0).timeout.connect(func():
			if is_instance_valid(self) and watched() and not Game.alarm_on:
				Game.raise_alarm("Security noticed a dead camera feed"))
