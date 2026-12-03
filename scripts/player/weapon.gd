class_name Weapon
extends Node3D
## Stylised semi-auto pistol. Non-graphic: hits produce dust, sparks, physics
## impulses and NPC "knock-down" reactions - never blood or gore.

const HIP := Vector3(0.17, -0.165, -0.36)
const ADS := Vector3(0.0, -0.105, -0.27)
const HIDDEN := Vector3(0.2, -0.6, -0.3)
const MAG := 12
const FIRE_DELAY := 0.17
const RANGE := 80.0

var player: Player
var drawn := false
var aiming := false
var ammo := MAG
var reserve := 48
var _cd := 0.0
var _reloading := false
var _kick := 0.0
var _flash: Node3D
var _flash_light: OmniLight3D
var _model: Node3D
var _decals: Array[Node3D] = []
var _aim_tick := 0.0

func _ready() -> void:
	player = get_parent().get_parent().get_parent()
	position = HIDDEN
	visible = false
	_build_model()

func _build_model() -> void:
	_model = Node3D.new()
	_model.scale = Vector3.ONE * 0.8
	add_child(_model)
	var dark := MatLib.color(Color(0.08, 0.085, 0.09), 0.45, 0.6)
	var grip := MatLib.color(Color(0.12, 0.1, 0.09), 0.85)
	BuildUtils.mesh_box(_model, Vector3(0.034, 0.038, 0.2), Vector3(0, 0.028, -0.06), dark)      # slide
	BuildUtils.mesh_box(_model, Vector3(0.03, 0.022, 0.17), Vector3(0, -0.002, -0.05), dark)     # frame
	BuildUtils.mesh_box(_model, Vector3(0.032, 0.11, 0.05), Vector3(0, -0.06, 0.02), grip, Vector3(-14, 0, 0))
	BuildUtils.mesh_box(_model, Vector3(0.008, 0.012, 0.01), Vector3(0, 0.052, -0.15), dark)     # front sight
	BuildUtils.mesh_box(_model, Vector3(0.03, 0.012, 0.01), Vector3(0, 0.052, 0.03), dark)       # rear sight
	BuildUtils.mesh_box(_model, Vector3(0.01, 0.025, 0.04), Vector3(0, -0.025, -0.02), dark)     # trigger guard
	# simple gloved hand
	var glove := MatLib.color(Color(0.05, 0.05, 0.05), 0.9)
	BuildUtils.mesh_box(_model, Vector3(0.06, 0.07, 0.08), Vector3(0.0, -0.075, 0.05), glove, Vector3(-14, 0, 0))
	BuildUtils.mesh_box(_model, Vector3(0.07, 0.06, 0.16), Vector3(0.02, -0.1, 0.16), glove, Vector3(-10, 0, 0))
	for c in _model.get_children():
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash = Node3D.new()
	_flash.position = Vector3(0, 0.03, -0.19)
	_model.add_child(_flash)
	var fm := MatLib.emissive(Color(1.0, 0.75, 0.35), 6.0)
	for r in [0.0, 60.0, 120.0]:
		var q := BuildUtils.quad(_flash, Vector2(0.09, 0.03), Vector3.ZERO, fm, Vector3(0, 90, r))
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash.visible = false
	_flash_light = OmniLight3D.new()
	_flash_light.light_color = Color(1.0, 0.8, 0.5)
	_flash_light.light_energy = 0.0
	_flash_light.omni_range = 6.0
	_flash.add_child(_flash_light)

func draw() -> void:
	drawn = true
	visible = true
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position", HIP, 0.45)
	Sfx.play_ui("reload", -8.0)

func _process(delta: float) -> void:
	_cd = max(0.0, _cd - delta)
	if not drawn:
		return
	var can_use := player.input_enabled and not player.interactor.is_holding()
	aiming = can_use and Input.is_action_pressed("aim") and not _reloading
	visible = not player.interactor.is_holding()
	var base := ADS if aiming else HIP
	_kick = lerp(_kick, 0.0, delta * 14.0)
	position = position.lerp(base + Vector3(0, 0.0, _kick * 0.06), clamp(delta * 14.0, 0, 1))
	_model.rotation.x = _kick * 0.35
	player.camera.fov = lerp(player.camera.fov, 55.0 if aiming else 75.0, clamp(delta * 10.0, 0, 1))
	if not can_use:
		return
	if Input.is_action_just_pressed("reload"):
		reload()
	if Input.is_action_just_pressed("fire") and _cd <= 0.0 and not _reloading:
		if ammo > 0:
			fire()
		else:
			Sfx.play_at("dry_fire", global_position)
			_cd = 0.25
			if reserve > 0:
				reload()
	# intimidation: pointing the gun at an NPC
	_aim_tick += delta
	if _aim_tick >= 0.1:
		var hit := _ray(18.0, MatLib.L_WORLD | MatLib.L_NPC | MatLib.L_GLASS)
		if not hit.is_empty() and hit.collider.is_in_group("npc"):
			hit.collider.on_aimed_at(player, _aim_tick * (1.6 if aiming else 1.0))
		_aim_tick = 0.0

func _ray(dist: float, mask: int) -> Dictionary:
	var cam := player.camera
	var from := cam.global_position
	var spread := Vector3.ZERO if aiming else Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.012
	var dir := (-cam.global_basis.z + cam.global_basis * spread).normalized()
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * dist)
	q.collision_mask = mask
	q.exclude = [player.get_rid()]
	var r := player.get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty():
		r["dir"] = dir
	return r

func fire() -> void:
	ammo -= 1
	_cd = FIRE_DELAY
	_kick = 1.0
	Game.shots_fired += 1
	player.add_recoil(0.32 if aiming else 0.45)
	Sfx.play_at("gunshot", global_position, 2.0, 0.05)
	Events.gunshot.emit(player.global_position, player)
	_flash.visible = true
	_flash.rotation.z = randf() * TAU
	_flash_light.light_energy = 3.0
	get_tree().create_timer(0.045).timeout.connect(func():
		_flash.visible = false
		_flash_light.light_energy = 0.0)
	var hit := _ray(RANGE, MatLib.L_WORLD | MatLib.L_NPC | MatLib.L_PROP | MatLib.L_GLASS)
	if hit.is_empty():
		return
	var col: Object = hit.collider
	var pos: Vector3 = hit.position
	var nrm: Vector3 = hit.normal
	var dir: Vector3 = hit.dir
	if col.has_method("on_bullet_hit"):
		col.on_bullet_hit(pos, dir)
	elif col is RigidBody3D:
		col.apply_impulse(dir * 2.0, pos - col.global_position)
	if col.is_in_group("npc") or col.is_in_group("glass"):
		return
	_impact_fx(pos, nrm, col)

func _impact_fx(pos: Vector3, nrm: Vector3, col: Object) -> void:
	Sfx.play_at("impact_%d" % randi_range(0, 2), pos, -2.0)
	if randf() < 0.25:
		Sfx.play_at("ricochet", pos, -6.0)
	# dust/sparks
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 14
	p.lifetime = 0.5
	p.explosiveness = 1.0
	p.direction = nrm
	p.spread = 35.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0, -6, 0)
	p.scale_amount_min = 0.015
	p.scale_amount_max = 0.035
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pm.albedo_color = Color(1.0, 0.8, 0.45)
	qm.material = pm
	p.mesh = qm
	var root := get_tree().current_scene
	root.add_child(p)
	p.global_position = pos + nrm * 0.02
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)
	# bullet hole on static geometry only
	if col is StaticBody3D and not (col is AnimatableBody3D):
		var d := MeshInstance3D.new()
		var dq := QuadMesh.new()
		dq.size = Vector2(0.05, 0.05)
		d.mesh = dq
		d.material_override = MatLib.color(Color(0.04, 0.04, 0.04), 1.0)
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(col as Node).add_child(d)
		d.global_position = pos + nrm * 0.004
		var up := Vector3.UP if abs(nrm.dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
		d.global_basis = Basis.looking_at(-nrm, up)
		_decals.append(d)
		if _decals.size() > 40:
			var old: Node3D = _decals.pop_front()
			if is_instance_valid(old):
				old.queue_free()

func reload() -> void:
	if _reloading or ammo >= MAG or reserve <= 0:
		return
	_reloading = true
	Sfx.play_at("reload", global_position, -2.0, 0.0)
	var tw := create_tween()
	tw.tween_property(_model, "rotation:z", deg_to_rad(35), 0.25)
	tw.tween_interval(0.5)
	tw.tween_property(_model, "rotation:z", 0.0, 0.25)
	await tw.finished
	var need := MAG - ammo
	var take: int = min(need, reserve)
	ammo += take
	reserve -= take
	_reloading = false
