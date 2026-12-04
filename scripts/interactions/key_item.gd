extends StaticBody3D
## A pickup that grants a mission flag (keycard, etc.).

@export var flag: StringName = &"keycard"
@export var item_label := "keycard"

func _ready() -> void:
	add_to_group("interactable")
	collision_layer = MatLib.L_INTERACT
	collision_mask = 0

func get_prompt(_player: Node) -> String:
	return "" if Game.has_flag(flag) else "Take " + item_label

func get_hold_time(_player: Node) -> float:
	return 0.0

func interact(_player: Node) -> void:
	Sfx.play_ui("key_pickup")
	Game.set_flag(flag)
	Events.hint.emit("Got the " + item_label)
	queue_free()
