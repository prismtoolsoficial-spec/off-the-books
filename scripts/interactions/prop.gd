class_name Prop
extends RigidBody3D
## Physics prop that can be picked up, carried, dropped and thrown.
## Cash bags are Props with `value` > 0 (secured by dropping them in the van).

@export var display_name := "item"
@export var value := 0
@export var heavy := false
@export var impact_sound := "drop_thud"
@export var hold_distance := 1.4

var _last_sound := 0.0
var held := false
var secured := false

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("prop")
	if value > 0:
		add_to_group("loot_bag")
	collision_layer = MatLib.L_PROP
	collision_mask = MatLib.L_WORLD | MatLib.L_PROP | MatLib.L_PLAYER | MatLib.L_GLASS
	contact_monitor = true
	max_contacts_reported = 2
	continuous_cd = false
	can_sleep = true
	body_entered.connect(_on_body_entered)

func get_prompt(_player: Node) -> String:
	if secured:
		return ""
	if value > 0:
		return "Pick up %s ($%d)" % [display_name, value]
	return "Pick up " + display_name

func get_hold_time(_player: Node) -> float:
	return 0.0

func is_holdable() -> bool:
	return not secured

func interact(_player: Node) -> void:
	pass # Handled by the player's interactor (grab).

func _on_body_entered(_body: Node) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var speed := linear_velocity.length()
	if speed > 1.6 and now - _last_sound > 0.15:
		_last_sound = now
		Sfx.play_at(impact_sound, global_position, linear_to_db(clamp(speed / 6.0, 0.15, 1.0)))
		if speed > 5.0:
			Events.noise_made.emit(global_position, 9.0, &"impact")

func on_bullet_hit(_pos: Vector3, dir: Vector3, _dmg := 0.0) -> void:
	apply_central_impulse(dir * (3.0 if heavy else 1.6))
	Sfx.play_at(impact_sound, global_position, -2.0)
