class_name Player
extends CharacterBody3D
## First-person controller: walk/sprint/crouch/jump, mouse look, head bob,
## footsteps, pushing physics props. Interaction and weapon are child nodes.

const WALK := 4.0
const SPRINT := 6.4
const CROUCH := 2.0
const JUMP := 4.6
const GRAVITY := 12.0
const ACCEL := 12.0
const AIR_ACCEL := 3.0
const STAND_H := 1.75
const CROUCH_H := 1.05
const EYE_STAND := 1.62
const EYE_CROUCH := 0.95

var head: Node3D
var camera: Camera3D
var interactor: PlayerInteractor
var weapon: Weapon
var masked := false
var input_enabled := true
const MAX_HP := 100.0
var hp := MAX_HP
var dead := false
var _since_hit := 99.0
var _drip_t := 0.0

var _shape: CapsuleShape3D
var _col: CollisionShape3D
var _pitch := 0.0
var _recoil := 0.0
var _bob_t := 0.0
var _step_dist := 0.0
var _crouching := false
var _shout_cd := 0.0
var _was_on_floor := true

func _ready() -> void:
	add_to_group("player")
	collision_layer = MatLib.L_PLAYER
	collision_mask = MatLib.L_WORLD | MatLib.L_NPC | MatLib.L_PROP
	floor_snap_length = 0.3
	_col = CollisionShape3D.new()
	_shape = CapsuleShape3D.new()
	_shape.radius = 0.33
	_shape.height = STAND_H
	_col.shape = _shape
	_col.position.y = STAND_H / 2
	add_child(_col)
	head = Node3D.new()
	head.position.y = EYE_STAND
	add_child(head)
	camera = Camera3D.new()
	camera.fov = 75.0
	camera.near = 0.03
	camera.far = 200.0
	camera.current = true
	head.add_child(camera)
	interactor = PlayerInteractor.new()
	interactor.name = "Interactor"
	add_child(interactor)
	weapon = Weapon.new()
	weapon.name = "Weapon"
	camera.add_child(weapon)
	var listener := AudioListener3D.new()
	camera.add_child(listener)
	listener.make_current()

func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens: float = Game.mouse_sensitivity * (0.55 if weapon.aiming else 1.0)
		rotate_y(-event.relative.x * sens)
		_pitch = clamp(_pitch - event.relative.y * sens, deg_to_rad(-88), deg_to_rad(88))
	if event.is_action_pressed("mask"):
		put_on_mask()
	if event.is_action_pressed("shout"):
		shout()

func put_on_mask() -> void:
	if masked:
		return
	masked = true
	Sfx.play_ui("mask_on")
	Game.phase = Game.Phase.HEIST
	Events.player_masked.emit(self)
	weapon.draw()

func shout() -> void:
	if not masked or _shout_cd > 0.0:
		return
	_shout_cd = 1.6
	Sfx.play_at("npc_hey", global_position + Vector3.UP * 1.6, 4.0, 0.0)
	for n in get_tree().get_nodes_in_group("npc"):
		n.on_shout(self)
	Events.hint.emit("\"EVERYBODY DOWN!\"")

func add_recoil(amount: float) -> void:
	_recoil += amount

func is_crouching() -> bool:
	return _crouching

## Damage from police/guards. Health regenerates after 5 s without hits.
func take_damage(amount: float, from: Vector3) -> void:
	if dead:
		return
	hp = max(0.0, hp - amount)
	_since_hit = 0.0
	_recoil += 0.15
	Events.player_damaged.emit(amount, from)
	Sfx.play_at("impact_%d" % randi_range(0, 2), global_position + Vector3.UP * 1.2, -2.0)
	if randf() < 0.6:
		Blood.drip(self, global_position + Vector3(randf_range(-0.3, 0.3), 0.5, randf_range(-0.3, 0.3)))
	if hp <= 0.0:
		_die()

func _die() -> void:
	dead = true
	input_enabled = false
	interactor.drop()
	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(head, "position:y", 0.3, 0.8)
	tw.parallel().tween_property(head, "rotation:z", 1.2, 0.8)
	Blood.pool(self, global_position, 1.6)
	Events.player_died.emit()
	Events.mission_finished.emit(false)

func _physics_process(delta: float) -> void:
	_shout_cd = max(0.0, _shout_cd - delta)
	_since_hit += delta
	if not dead and _since_hit > 5.0 and hp < MAX_HP:
		hp = min(MAX_HP, hp + 22.0 * delta)
	if dead:
		velocity = Vector3(0, velocity.y - GRAVITY * delta, 0)
		move_and_slide()
		return
	if hp < 40.0:
		_drip_t -= delta
		if _drip_t <= 0.0:
			_drip_t = 1.2
			Blood.drip(self, global_position)
	var move := Vector2.ZERO
	if input_enabled:
		move = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	# crouch
	var want_crouch := input_enabled and Input.is_action_pressed("crouch")
	if not want_crouch and _crouching:
		# only stand if there's head room
		var q := PhysicsShapeQueryParameters3D.new()
		var s := CapsuleShape3D.new()
		s.radius = 0.3
		s.height = STAND_H
		q.shape = s
		q.transform = Transform3D(Basis(), global_position + Vector3(0, STAND_H / 2 + 0.05, 0))
		q.collision_mask = MatLib.L_WORLD
		q.exclude = [get_rid()]
		if not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			want_crouch = true
	_crouching = want_crouch
	var target_h := CROUCH_H if _crouching else STAND_H
	_shape.height = move_toward(_shape.height, target_h, delta * 4.0)
	_col.position.y = _shape.height / 2
	var eye := EYE_CROUCH if _crouching else EYE_STAND
	head.position.y = lerp(head.position.y, eye, delta * 10.0)

	var heavy := interactor.is_holding_heavy()
	var speed := WALK
	if _crouching:
		speed = CROUCH
	elif input_enabled and Input.is_action_pressed("sprint") and move.y < 0 and not weapon.aiming and not heavy:
		speed = SPRINT
	if heavy:
		speed *= 0.72
	if weapon.aiming:
		speed *= 0.65

	var dir := (transform.basis * Vector3(move.x, 0, move.y)).normalized()
	var on_floor := is_on_floor()
	if not on_floor:
		velocity.y -= GRAVITY * delta
	elif input_enabled and Input.is_action_just_pressed("jump") and not _crouching:
		velocity.y = JUMP * (0.8 if heavy else 1.0)
	var a := ACCEL if on_floor else AIR_ACCEL
	velocity.x = lerp(velocity.x, dir.x * speed, clamp(a * delta, 0, 1))
	velocity.z = lerp(velocity.z, dir.z * speed, clamp(a * delta, 0, 1))
	move_and_slide()
	# push props we bump into
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var body := c.get_collider()
		if body is RigidBody3D:
			body.apply_central_impulse(-c.get_normal() * 0.35 * speed / WALK)
	# landing thud
	if on_floor and not _was_on_floor:
		_play_step(1.0)
	_was_on_floor = on_floor

	# head bob + footsteps
	var hspeed := Vector2(velocity.x, velocity.z).length()
	if on_floor and hspeed > 0.5:
		_bob_t += delta * hspeed * 1.9
		_step_dist += hspeed * delta
		var stride := 1.55 if speed >= SPRINT else 1.25
		if _step_dist > stride:
			_step_dist = 0.0
			_play_step(0.5 if _crouching else 0.8)
	else:
		_bob_t = lerp(_bob_t, round(_bob_t / PI) * PI, delta * 5.0)
	var bob_amt := 0.035 if not weapon.aiming else 0.008
	camera.position = Vector3(cos(_bob_t * 0.5) * bob_amt * 0.6, abs(sin(_bob_t)) * bob_amt, 0)
	# recoil recovery
	_recoil = lerp(_recoil, 0.0, delta * 12.0)
	_pitch = clamp(_pitch + _recoil * delta * 10.0, deg_to_rad(-88), deg_to_rad(88))
	head.rotation.x = _pitch

func _play_step(vol: float) -> void:
	var lvl := get_tree().get_first_node_in_group("level") as LevelBase
	var inside := lvl != null and lvl.is_indoors(global_position)
	var n := ("step_tile_%d" if inside else "step_concrete_%d") % randi_range(0, 3)
	Sfx.play_at(n, global_position, linear_to_db(vol) - 4.0, 0.1)

func look_dir() -> Vector3:
	return -camera.global_basis.z
