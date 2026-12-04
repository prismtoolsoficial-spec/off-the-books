class_name Weapon
extends Node3D
## Player weapons: a suppressed pistol (quiet, for stealth) and a compact SMG
## (loud, full-auto). Switch with 1 / 2. Hits on people deal damage
## (headshots x3) and spill blood; hits on the world leave holes and dust.

const HIDDEN := Vector3(0.2, -0.6, -0.3)
const RANGE := 90.0

const DEFS := {
	"pistol": {"name": "Suppressed pistol", "mag": 12, "reserve": 60, "delay": 0.16, "auto": false,
		"damage": 42.0, "noise": 7.0, "spread": 0.012, "recoil": 0.32,
		"hip": Vector3(0.17, -0.165, -0.36), "ads": Vector3(0.0, -0.105, -0.27)},
	"smg": {"name": "Compact SMG", "mag": 30, "reserve": 150, "delay": 0.085, "auto": true,
		"damage": 27.0, "noise": 45.0, "spread": 0.03, "recoil": 0.2,
		"hip": Vector3(0.16, -0.17, -0.38), "ads": Vector3(0.0, -0.118, -0.3)},
}

var player: Player
var drawn := false
var aiming := false
var current := "pistol"
var ammo := 12
var reserve := 60
var _ammo_store := {}
var _cd := 0.0
var _reloading := false
var _switching := false
var _kick := 0.0
var _models := {}
var _model: Node3D
var _flash: Node3D
var _flash_light: OmniLight3D
var _decals: Array[Node3D] = []
var _aim_tick := 0.0

func _ready() -> void:
	player = get_parent().get_parent().get_parent()
	position = HIDDEN
	visible = false
	for k in DEFS.keys():
		_ammo_store[k] = [DEFS[k].mag, DEFS[k].reserve]
	_models["pistol"] = _build_pistol()
	_models["smg"] = _build_smg()
	_flash = Node3D.new()
	var fm := MatLib.emissive(Color(1.0, 0.75, 0.35), 6.0)
	for r in [0.0, 60.0, 120.0]:
		BuildUtils.quad(_flash, Vector2(0.09, 0.03), Vector3.ZERO, fm, Vector3(0, 90, r))
	_flash.visible = false
	_flash_light = OmniLight3D.new()
	_flash_light.light_color = Color(1.0, 0.8, 0.5)
	_flash_light.light_energy = 0.0
	_flash_light.omni_range = 6.0
	_flash.add_child(_flash_light)
	_select("pistol", true)

func def() -> Dictionary:
	return DEFS[current]

func weapon_name() -> String:
	return def().name

func _viewmodel_layers(n: Node) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(c as VisualInstance3D).layers = 2   # blood decals only paint layer 1
		_viewmodel_layers(c)

func _glove(m: Node3D) -> void:
	var glove := MatLib.color(Color(0.05, 0.05, 0.05), 0.9)
	BuildUtils.mesh_box(m, Vector3(0.06, 0.07, 0.08), Vector3(0.0, -0.075, 0.05), glove, Vector3(-14, 0, 0))
	BuildUtils.mesh_box(m, Vector3(0.07, 0.06, 0.16), Vector3(0.02, -0.1, 0.16), glove, Vector3(-10, 0, 0))

func _build_pistol() -> Node3D:
	var m := Node3D.new()
	m.scale = Vector3.ONE * 0.8
	add_child(m)
	var dark := MatLib.color(Color(0.08, 0.085, 0.09), 0.45, 0.6)
	var grip := MatLib.color(Color(0.12, 0.1, 0.09), 0.85)
	BuildUtils.mesh_box(m, Vector3(0.034, 0.038, 0.2), Vector3(0, 0.028, -0.06), dark)
	BuildUtils.mesh_box(m, Vector3(0.03, 0.022, 0.17), Vector3(0, -0.002, -0.05), dark)
	BuildUtils.mesh_box(m, Vector3(0.032, 0.11, 0.05), Vector3(0, -0.06, 0.02), grip, Vector3(-14, 0, 0))
	BuildUtils.mesh_box(m, Vector3(0.008, 0.012, 0.01), Vector3(0, 0.052, -0.15), dark)
	BuildUtils.mesh_box(m, Vector3(0.03, 0.012, 0.01), Vector3(0, 0.052, 0.03), dark)
	BuildUtils.mesh_box(m, Vector3(0.01, 0.025, 0.04), Vector3(0, -0.025, -0.02), dark)
	# suppressor
	BuildUtils.cylinder(m, 0.019, 0.17, Vector3(0, 0.028, -0.245), MatLib.color(Color(0.13, 0.13, 0.14), 0.5, 0.5), Vector3(90, 0, 0), 12)
	_glove(m)
	m.set_meta("muzzle", Vector3(0, 0.03, -0.34))
	_viewmodel_layers(m)
	m.visible = false
	return m

func _build_smg() -> Node3D:
	var m := Node3D.new()
	m.scale = Vector3.ONE * 0.8
	add_child(m)
	var dark := MatLib.color(Color(0.1, 0.1, 0.11), 0.5, 0.5)
	var poly := MatLib.color(Color(0.16, 0.17, 0.15), 0.85)
	BuildUtils.mesh_box(m, Vector3(0.05, 0.07, 0.32), Vector3(0, 0.02, -0.08), dark)          # receiver
	BuildUtils.mesh_box(m, Vector3(0.036, 0.04, 0.1), Vector3(0, 0.02, -0.29), poly)          # handguard
	BuildUtils.cylinder(m, 0.012, 0.08, Vector3(0, 0.03, -0.37), dark, Vector3(90, 0, 0), 8)   # barrel
	BuildUtils.mesh_box(m, Vector3(0.032, 0.12, 0.045), Vector3(0, -0.07, 0.02), poly, Vector3(-12, 0, 0))   # grip
	BuildUtils.mesh_box(m, Vector3(0.03, 0.16, 0.05), Vector3(0, -0.09, -0.12), dark, Vector3(8, 0, 0))     # magazine
	BuildUtils.mesh_box(m, Vector3(0.03, 0.03, 0.2), Vector3(0, 0.01, 0.17), poly)            # stock
	BuildUtils.mesh_box(m, Vector3(0.026, 0.03, 0.06), Vector3(0, 0.07, -0.05), dark)         # sight
	BuildUtils.mesh_box(m, Vector3(0.012, 0.008, 0.012), Vector3(0, 0.09, -0.05), MatLib.emissive(Color(1, 0.2, 0.1), 2.0))
	_glove(m)
	m.set_meta("muzzle", Vector3(0, 0.03, -0.42))
	_viewmodel_layers(m)
	m.visible = false
	return m

func _select(w: String, instant := false) -> void:
	if _model:
		_ammo_store[current] = [ammo, reserve]
		_model.visible = false
	current = w
	_model = _models[w]
	_model.visible = true
	ammo = _ammo_store[w][0]
	reserve = _ammo_store[w][1]
	if _flash.get_parent():
		_flash.get_parent().remove_child(_flash)
	_model.add_child(_flash)
	_flash.position = _model.get_meta("muzzle")
	if not instant:
		Sfx.play_ui("reload", -10.0)

func switch_to(w: String) -> void:
	if not drawn or w == current or _switching or _reloading:
		return
	_switching = true
	var tw := create_tween()
	tw.tween_property(self, "position", HIDDEN, 0.15)
	tw.tween_callback(func(): _select(w))
	tw.tween_property(self, "position", def().hip, 0.2)
	tw.tween_callback(func(): _switching = false)
	Events.hint.emit(DEFS[w].name)

func draw() -> void:
	drawn = true
	visible = true
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position", def().hip, 0.45)
	Sfx.play_ui("reload", -8.0)

func refill() -> void:
	for k in DEFS.keys():
		_ammo_store[k][1] = DEFS[k].reserve
	reserve = DEFS[current].reserve

func _process(delta: float) -> void:
	_cd = max(0.0, _cd - delta)
	if not drawn:
		return
	var can_use := player.input_enabled and not player.interactor.is_holding() and not player.dead
	aiming = can_use and Input.is_action_pressed("aim") and not _reloading and not _switching
	visible = not player.interactor.is_holding()
	if not _switching:
		var base: Vector3 = def().ads if aiming else def().hip
		_kick = lerp(_kick, 0.0, delta * 14.0)
		position = position.lerp(base + Vector3(0, 0.0, _kick * 0.06), clamp(delta * 14.0, 0, 1))
	_model.rotation.x = _kick * (0.35 if current == "pistol" else 0.12)
	player.camera.fov = lerp(player.camera.fov, 55.0 if aiming else 75.0, clamp(delta * 10.0, 0, 1))
	if not can_use:
		return
	if Input.is_action_just_pressed("weapon_1"):
		switch_to("pistol")
	elif Input.is_action_just_pressed("weapon_2"):
		switch_to("smg")
	if Input.is_action_just_pressed("reload"):
		reload()
	var trig := Input.is_action_pressed("fire") if def().auto else Input.is_action_just_pressed("fire")
	if trig and _cd <= 0.0 and not _reloading and not _switching:
		if ammo > 0:
			fire()
		elif Input.is_action_just_pressed("fire"):
			Sfx.play_at("dry_fire", global_position)
			_cd = 0.25
			if reserve > 0:
				reload()
	# intimidation: pointing the gun at an NPC
	_aim_tick += delta
	if _aim_tick >= 0.1:
		var hit := _ray(18.0, MatLib.L_WORLD | MatLib.L_NPC | MatLib.L_GLASS, false)
		if not hit.is_empty() and hit.collider.is_in_group("npc"):
			hit.collider.on_aimed_at(player, _aim_tick * (1.6 if aiming else 1.0))
		_aim_tick = 0.0

func _ray(dist: float, mask: int, spread_on := true) -> Dictionary:
	var cam := player.camera
	var from := cam.global_position
	var sp: float = def().spread * (0.15 if aiming else 1.0)
	var spread := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * sp if spread_on else Vector3.ZERO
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
	var d := def()
	_cd = d.delay
	_kick = 1.0
	Game.shots_fired += 1
	player.add_recoil(d.recoil * (0.7 if aiming else 1.0))
	if current == "pistol":
		Sfx.play_at("gunshot", global_position, -13.0, 0.05)
		Sfx.play_at("can_hit", global_position, -10.0, 0.1)
		Events.noise_made.emit(player.global_position, d.noise, &"suppressed")
	else:
		Sfx.play_at("gunshot", global_position, 1.0, 0.08)
		Events.gunshot.emit(player.global_position, player)
	_flash.visible = true
	_flash.scale = Vector3.ONE * (0.5 if current == "pistol" else 1.0)
	_flash.rotation.z = randf() * TAU
	_flash_light.light_energy = 1.0 if current == "pistol" else 3.0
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
		col.on_bullet_hit(pos, dir, d.damage)
	elif col is RigidBody3D:
		col.apply_impulse(dir * 2.0, pos - col.global_position)
	if col.is_in_group("npc") or col.is_in_group("glass"):
		return
	_impact_fx(pos, nrm, col)

func _impact_fx(pos: Vector3, nrm: Vector3, col: Object) -> void:
	Sfx.play_at("impact_%d" % randi_range(0, 2), pos, -2.0)
	if randf() < 0.25:
		Sfx.play_at("ricochet", pos, -6.0)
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
		var dm := MeshInstance3D.new()
		var dq := QuadMesh.new()
		dq.size = Vector2(0.05, 0.05)
		dm.mesh = dq
		dm.material_override = MatLib.color(Color(0.04, 0.04, 0.04), 1.0)
		dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(col as Node).add_child(dm)
		dm.global_position = pos + nrm * 0.004
		var up := Vector3.UP if abs(nrm.dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
		dm.global_basis = Basis.looking_at(-nrm, up)
		_decals.append(dm)
		if _decals.size() > 60:
			var old: Node3D = _decals.pop_front()
			if is_instance_valid(old):
				old.queue_free()

func reload() -> void:
	if _reloading or _switching or ammo >= def().mag or reserve <= 0:
		return
	_reloading = true
	Sfx.play_at("reload", global_position, -2.0, 0.0)
	var m := _model
	var tw := create_tween()
	tw.tween_property(m, "rotation:z", deg_to_rad(35), 0.25)
	tw.tween_interval(0.5 if current == "pistol" else 0.9)
	tw.tween_property(m, "rotation:z", 0.0, 0.25)
	await tw.finished
	var need: int = def().mag - ammo
	var take: int = min(need, reserve)
	ammo += take
	reserve -= take
	_reloading = false
