extends StaticBody3D
## Silent alarm button behind the counter. The clerk will try to reach it.

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("panic_button")
	collision_layer = MatLib.L_INTERACT
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.2, 0.2, 0.12)
	cs.shape = bs
	add_child(cs)
	BuildUtils.mesh_box(self, Vector3(0.16, 0.16, 0.04), Vector3.ZERO, "trim_dark")
	BuildUtils.cylinder(self, 0.04, 0.04, Vector3(0, 0, 0.03), MatLib.emissive(Color(1, 0.1, 0.05), 2.0), Vector3(90, 0, 0), 12)

func get_prompt(_player: Node) -> String:
	return "" if Game.alarm_on else "Press the panic button (calls the police!)"

func get_hold_time(_player: Node) -> float:
	return 0.0

func interact(_player: Node) -> void:
	press("You pressed the alarm. Smooth.")

func press(reason: String) -> void:
	Sfx.play_at("dry_fire", global_position)
	Game.raise_alarm(reason)
