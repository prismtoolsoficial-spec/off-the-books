extends StaticBody3D
## CCTV desk in the security room. Hold E to loop the camera feeds.

func _ready() -> void:
	add_to_group("interactable")
	collision_layer = MatLib.L_WORLD | MatLib.L_INTERACT
	collision_mask = 0

func get_prompt(_player: Node) -> String:
	if Game.has_flag(&"cams_off"):
		return ""
	if Game.phase == Game.Phase.CASING:
		return "CCTV desk  -  mask up first [G]"
	return "Loop the camera feeds"

func get_hold_time(_player: Node) -> float:
	return 0.0 if Game.phase == Game.Phase.CASING else 3.0

func on_hold_tick() -> void:
	Sfx.play_ui("ui_click", -8.0)

func interact(_player: Node) -> void:
	if Game.phase == Game.Phase.CASING:
		Events.hint.emit("Put your mask on first [G]")
		return
	Game.set_flag(&"cams_off")
	Sfx.play_ui("objective_done")
	Events.hint.emit("Camera feeds looped. The cameras are blind now.")
