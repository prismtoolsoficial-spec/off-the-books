class_name LootPickup
extends StaticBody3D
## Small loot that goes straight into the player's pockets (teller drawers,
## deposit boxes, watches...). Pocket cash is paid out when you escape.

@export var display_name := "cash"
@export var value := 100
@export var heist_only := true
@export var hold_time := 0.0
@export var verb := "Take"
@export var noise_radius := 0.0

func _ready() -> void:
	add_to_group("interactable")
	collision_layer = MatLib.L_INTERACT
	collision_mask = 0

func get_prompt(_player: Node) -> String:
	if heist_only and Game.phase == Game.Phase.CASING:
		return "%s ($%d)  -  mask up first [G]" % [display_name.capitalize(), value]
	return "%s %s ($%d)" % [verb, display_name, value]

func get_hold_time(_player: Node) -> float:
	if heist_only and Game.phase == Game.Phase.CASING:
		return 0.0
	return hold_time

func on_hold_tick() -> void:
	Sfx.play_at("drop_thud", global_position, -14.0, 0.3)
	if noise_radius > 0.0:
		Events.noise_made.emit(global_position, noise_radius, &"pry")

func interact(_player: Node) -> void:
	if heist_only and Game.phase == Game.Phase.CASING:
		Events.hint.emit("Put your mask on first [G]")
		return
	Sfx.play_at("cash", global_position)
	Game.add_loot(value, display_name)
	queue_free()
