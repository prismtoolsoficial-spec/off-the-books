class_name PlayerInteractor
extends Node
## Interaction ray, contextual prompts, hold-to-interact, and physics grabbing.

const REACH := 2.4
var player: Player
var target: Node = null
var prompt := ""
var hold_progress := 0.0      # 0..1 for hold interactions (HUD reads it)
var held: RigidBody3D = null

var _hold_time := 0.0
var _hold_target: Node = null
var _tick := 0.0

func _ready() -> void:
	player = get_parent()

func is_holding() -> bool:
	return held != null and is_instance_valid(held)

func is_holding_heavy() -> bool:
	return is_holding() and held.get("heavy") == true

static func resolve(collider: Object) -> Node:
	if collider == null:
		return null
	if collider.has_meta("owner_node"):
		return collider.get_meta("owner_node")
	var n := collider as Node
	var depth := 0
	while n and depth < 3:
		if n.has_method("get_prompt"):
			return n
		n = n.get_parent()
		depth += 1
	return null

func _physics_process(delta: float) -> void:
	if is_holding():
		_update_held(delta)
		prompt = "Drop [E]    Throw [LMB]"
		target = null
		hold_progress = 0.0
		if not player.input_enabled:
			return
		if Input.is_action_just_pressed("interact"):
			drop()
		elif Input.is_action_just_pressed("fire"):
			throw()
		return
	_scan()
	if not player.input_enabled:
		return
	var ht := 0.0
	if target:
		ht = target.get_hold_time(player)
	if target and Input.is_action_just_pressed("interact"):
		if target.has_method("is_holdable") and target.is_holdable():
			grab(target)
			return
		if ht <= 0.0:
			target.interact(player)
			Sfx.play_ui("ui_click", -10.0)
	if target and ht > 0.0 and Input.is_action_pressed("interact"):
		if _hold_target != target:
			_hold_target = target
			_hold_time = 0.0
		_hold_time += delta
		_tick += delta
		if _tick > 0.5:
			_tick = 0.0
			if target.has_method("on_hold_tick"):
				target.on_hold_tick()
		hold_progress = clamp(_hold_time / ht, 0.0, 1.0)
		if _hold_time >= ht:
			var t := target
			_reset_hold()
			t.interact(player)
	else:
		_reset_hold()

func _reset_hold() -> void:
	_hold_target = null
	_hold_time = 0.0
	hold_progress = 0.0

func _scan() -> void:
	var cam := player.camera
	var from := cam.global_position
	var to := from - cam.global_basis.z * REACH
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = MatLib.L_WORLD | MatLib.L_NPC | MatLib.L_PROP | MatLib.L_INTERACT
	q.exclude = [player.get_rid()]
	q.collide_with_areas = false
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	target = null
	prompt = ""
	if hit.is_empty():
		return
	var n := resolve(hit.collider)
	if n == null or not n.is_in_group("interactable") and not hit.collider.is_in_group("interactable"):
		return
	var p: String = n.get_prompt(player)
	if p == "":
		return
	target = n
	var ht: float = n.get_hold_time(player)
	prompt = ("[Hold E]  " if ht > 0.0 else "[E]  ") + p

func grab(body: RigidBody3D) -> void:
	held = body
	held.add_collision_exception_with(player)
	held.set("held", true)
	held.sleeping = false
	held.angular_damp = 6.0
	Sfx.play_at("pickup", held.global_position, -4.0)
	if held.get("value") and held.value > 0:
		Sfx.play_ui("bag_zip", -6.0)

func _release() -> RigidBody3D:
	var b := held
	held = null
	if is_instance_valid(b):
		b.set("held", false)
		b.angular_damp = 0.0
		var pl := player
		get_tree().create_timer(0.4).timeout.connect(func():
			if is_instance_valid(b) and is_instance_valid(pl):
				b.remove_collision_exception_with(pl))
	return b

func drop() -> void:
	var b := _release()
	if b:
		b.linear_velocity = player.velocity * 0.5

func throw() -> void:
	var b := _release()
	if b:
		var f := 9.0 if b.mass < 3.0 else 5.5
		b.linear_velocity = player.look_dir() * f + player.velocity * 0.5
		b.angular_velocity = Vector3(randf_range(-4, 4), randf_range(-4, 4), randf_range(-4, 4))
		Sfx.play_at("pickup", b.global_position, -2.0)

func _update_held(_delta: float) -> void:
	var cam := player.camera
	var dist: float = held.get("hold_distance") if held.get("hold_distance") else 1.4
	var target_pos := cam.global_position - cam.global_basis.z * dist + Vector3(0, -0.15 if held.get("heavy") else 0.0, 0)
	var diff := target_pos - held.global_position
	if diff.length() > 2.5:
		drop()
		return
	var v := diff * 16.0
	if v.length() > 12.0:
		v = v.normalized() * 12.0
	held.linear_velocity = v
	held.angular_velocity = held.angular_velocity * 0.85
