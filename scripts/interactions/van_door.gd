extends StaticBody3D

func _ready() -> void:
	add_to_group("interactable")
	collision_layer = MatLib.L_WORLD | MatLib.L_INTERACT
	collision_mask = 0

func get_prompt(_player: Node) -> String:
	if Game.phase == Game.Phase.CASING:
		return "Getaway van  -  the job hasn't started"
	var total := Game.loot_secured + Game.loot_carried
	if total <= 0:
		return "Escape (you have no loot yet!)"
	return "ESCAPE  -  drive away with $%d" % total

func get_hold_time(_player: Node) -> float:
	return 0.0 if Game.phase == Game.Phase.CASING else 1.0

func interact(_player: Node) -> void:
	if Game.phase != Game.Phase.HEIST:
		Events.hint.emit("Case the store first. Then mask up.")
		return
	Sfx.play_at("van_door", global_position)
	Game.secure_carried()
	Events.mission_finished.emit(true)
