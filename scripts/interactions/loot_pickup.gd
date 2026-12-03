class_name LootPickup
extends StaticBody3D
## Small loot that goes straight into the player's pockets (cash stacks, watch...).

@export var display_name := "cash"
@export var value := 100
@export var heist_only := true

func _ready() -> void:
	add_to_group("interactable")
	collision_layer = MatLib.L_INTERACT
	collision_mask = 0

func get_prompt(_player: Node) -> String:
	if heist_only and Game.phase == Game.Phase.CASING:
		return "%s ($%d)  -  mask up first [G]" % [display_name.capitalize(), value]
	return "Take %s ($%d)" % [display_name, value]

func get_hold_time(_player: Node) -> float:
	return 0.0

func interact(_player: Node) -> void:
	if heist_only and Game.phase == Game.Phase.CASING:
		Events.hint.emit("Put your mask on first [G]")
		return
	Sfx.play_at("cash", global_position)
	Game.add_loot(value, display_name)
	queue_free()
