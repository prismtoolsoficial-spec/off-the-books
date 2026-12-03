extends StaticBody3D
## The office key, hanging on a hook board in the storage room.

func _ready() -> void:
	add_to_group("interactable")
	collision_layer = MatLib.L_INTERACT
	collision_mask = 0

func get_prompt(_player: Node) -> String:
	return "Take office key"

func get_hold_time(_player: Node) -> float:
	return 0.0

func interact(_player: Node) -> void:
	Sfx.play_ui("key_pickup")
	Game.set_flag(&"has_key")
	Events.hint.emit("Got the office key")
	queue_free()
