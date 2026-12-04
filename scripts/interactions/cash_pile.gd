extends StaticBody3D
## Pile of cash or gold in the vault. Bagging it creates a carryable bag
## (heavy, slows you down) that must be carried or thrown into the van.

@export var display_name := "cash"
@export var bag_name := "cash bag"
@export var value := 9000
@export var heavy := true
var _visual: Node3D

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("cash_pile")
	collision_layer = MatLib.L_WORLD | MatLib.L_INTERACT
	collision_mask = 0

func set_visual(n: Node3D) -> void:
	_visual = n

func get_prompt(_player: Node) -> String:
	if Game.phase == Game.Phase.CASING:
		return ""
	return "Bag the %s ($%d)" % [display_name, value]

func get_hold_time(_player: Node) -> float:
	return 1.4

func on_hold_tick() -> void:
	Sfx.play_ui("bag_zip", -12.0)

func interact(player: Node) -> void:
	var bag := LevelProps.make_cash_bag(value, bag_name, display_name == "gold")
	get_parent().add_child(bag)
	bag.global_position = global_position + Vector3.UP * 0.9
	Sfx.play_ui("bag_zip", -4.0)
	var it: PlayerInteractor = player.interactor
	if not it.is_holding():
		it.grab(bag)
	queue_free()
