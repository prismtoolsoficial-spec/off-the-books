class_name Door
extends Node3D
## Hinged door. The node origin is the hinge. The panel is an AnimatableBody3D
## so physics objects and characters collide correctly while it swings.
## NPCs open doors automatically through a small sensor area.

@export var width := 0.95
@export var height := 2.1
@export var thickness := 0.05
@export var panel_material := "trim_green"
@export var glass := false
@export var required_flag: StringName = &""   # e.g. &"has_key"
@export var label_text := "door"
@export var open_angle := 100.0
@export var fake := false                     # decorative, always locked
@export var locked_message := "Locked"
@export var pickable := false                 # can be lockpicked by holding E
@export var pick_time := 5.0

var _unlocked := false

var is_open := false
var _panel: AnimatableBody3D
var _tween: Tween
var _dir := 1.0

func _ready() -> void:
	add_to_group("door")
	_panel = AnimatableBody3D.new()
	_panel.sync_to_physics = true
	_panel.collision_layer = MatLib.L_WORLD | MatLib.L_INTERACT
	_panel.collision_mask = 0
	add_child(_panel)  # the body sits on the hinge and is what rotates
	var vis := Node3D.new()
	vis.position = Vector3(width / 2.0, height / 2.0, 0)
	_panel.add_child(vis)
	_panel.add_to_group("interactable")
	_panel.set_meta("owner_node", self)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(width, height, thickness)
	cs.shape = bs
	cs.position = Vector3(width / 2.0, height / 2.0, 0)
	_panel.add_child(cs)
	if glass:
		# Aluminium frame + glass, like a store front door.
		var f := 0.07
		BuildUtils.mesh_box(vis, Vector3(width, f, thickness), Vector3(0, height / 2 - f / 2, 0), "metal")
		BuildUtils.mesh_box(vis, Vector3(width, 0.25, thickness), Vector3(0, -height / 2 + 0.125, 0), "metal")
		BuildUtils.mesh_box(vis, Vector3(f, height, thickness), Vector3(-width / 2 + f / 2, 0, 0), "metal")
		BuildUtils.mesh_box(vis, Vector3(f, height, thickness), Vector3(width / 2 - f / 2, 0, 0), "metal")
		BuildUtils.mesh_box(vis, Vector3(width - 2 * f, height - 0.32, 0.01), Vector3(0, 0.09, 0), MatLib.glass())
		BuildUtils.mesh_box(vis, Vector3(0.04, 0.5, 0.06), Vector3(width / 2 - 0.15, 0.0, 0.07), "metal")
		BuildUtils.mesh_box(vis, Vector3(0.04, 0.5, 0.06), Vector3(width / 2 - 0.15, 0.0, -0.07), "metal")
	else:
		BuildUtils.mesh_box(vis, Vector3(width, height, thickness), Vector3.ZERO, panel_material)
		BuildUtils.mesh_box(vis, Vector3(0.12, 0.04, 0.06), Vector3(width / 2 - 0.12, -0.05, thickness / 2 + 0.03), "metal")
		BuildUtils.mesh_box(vis, Vector3(0.12, 0.04, 0.06), Vector3(width / 2 - 0.12, -0.05, -thickness / 2 - 0.03), "metal")
	if not fake:
		var sensor := Area3D.new()
		sensor.collision_layer = 0
		sensor.collision_mask = MatLib.L_NPC
		sensor.monitorable = false
		var scs := CollisionShape3D.new()
		var sbs := BoxShape3D.new()
		sbs.size = Vector3(width + 0.4, 1.8, 2.6)
		scs.shape = sbs
		sensor.position = Vector3(width / 2.0, 0.9, 0)
		sensor.add_child(scs)
		add_child(sensor)
		sensor.body_entered.connect(_on_npc_near)

func _on_npc_near(body: Node) -> void:
	# staff, guards and police have keys/keycards: only decorative doors stay shut for NPCs
	if not is_open and body.is_in_group("npc") and not fake and body.get("state") != NPC.State.DOWN:
		var local := to_local(body.global_position)
		_swing(true, 1.0 if local.z > 0 else -1.0)

func _is_locked() -> bool:
	return fake or (required_flag != &"" and not Game.has_flag(required_flag) and not _unlocked)

func get_prompt(_player: Node) -> String:
	if _is_locked():
		if pickable and not fake:
			return locked_message + "  -  pick the lock"
		return locked_message
	return ("Close " if is_open else "Open ") + label_text

func get_hold_time(_player: Node) -> float:
	return pick_time if (_is_locked() and pickable and not fake) else 0.0

func on_hold_tick() -> void:
	Sfx.play_at("key_pickup", global_position + Vector3.UP, -16.0, 0.3)

func interact(player: Node) -> void:
	if _is_locked() and pickable and not fake:
		_unlocked = true
		Sfx.play_at("door_open", global_position + Vector3.UP, -8.0)
		Events.hint.emit("Lock picked")
		return
	if _is_locked():
		Sfx.play_at("dry_fire", global_position + Vector3.UP, -6.0)
		Events.hint.emit(locked_message)
		return
	var local := to_local((player as Node3D).global_position)
	# Swing away from whoever opens it.
	_swing(not is_open, 1.0 if local.z > 0 else -1.0)

func _swing(open: bool, dir: float) -> void:
	if open:
		_dir = dir
	is_open = open
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var target := deg_to_rad(open_angle) * _dir if open else 0.0
	_tween.tween_property(_panel, "rotation:y", target, 0.55 if open else 0.45)
	Sfx.play_at("door_open" if open else "door_close", global_position + Vector3.UP, -3.0)
	if not open:
		_tween.tween_callback(func(): pass)

func open_for_npc() -> void:
	if not is_open and not fake:
		_swing(true, 1.0)

func swing_angle() -> float:
	return _panel.rotation.y
