class_name Mission
extends Node
## Linear objective chain for "The Pelican Mart Job". Each step has a check
## callable polled a few times per second. Steps can be satisfied out of order
## (e.g. key obtained before the register) - the chain simply skips ahead.

var steps: Array[Dictionary] = []
var index := -1
var _poll := 0.0
var player: Player
var finished := false

func _ready() -> void:
	steps = [
		{"text": "Case Pelican Mart", "detail": "Walk inside. Nobody knows you yet - look around.",
			"check": func(): return StoreBuilder.is_inside_store(player.global_position)},
		{"text": "Put on your mask  [G]", "detail": "Once masked, the heist begins. There's no going back.",
			"check": func(): return Game.phase == Game.Phase.HEIST},
		{"text": "Take the cash from the register", "detail": "Keep the clerk away from the panic button: aim at him or shout [F].",
			"check": func(): return Game.has_flag(&"register_looted")},
		{"text": "Get the office key", "detail": "It hangs on the key board in the storage room. Or make the clerk hand it over.",
			"check": func(): return Game.has_flag(&"has_key")},
		{"text": "Crack the safe in the manager's office", "detail": "Hold [E] on the safe. It's noisy work.",
			"check": func(): return Game.has_flag(&"safe_open")},
		{"text": "Load the cash bags into the van", "detail": "",
			"check": func(): return Game.bags_secured >= 2},
		{"text": "Escape: get in the van", "detail": "Driver's door. Hold [E].",
			"check": func(): return false},
	]
	Events.mission_finished.connect(func(_s): finished = true)

func start(p: Player) -> void:
	player = p
	_advance()

func _advance() -> void:
	while index + 1 < steps.size():
		index += 1
		if not steps[index].check.call():
			break
		if index > 0:
			pass
	_announce()

func _announce() -> void:
	var s := steps[index]
	Events.objective_changed.emit(s.text, current_detail())
	if index > 0:
		Sfx.play_ui("objective_done", -2.0)

func current_detail() -> String:
	var s := steps[index]
	if index == 5:
		return "Carry them out the front (%d/2 secured). Or bail early with what you have." % Game.bags_secured
	return s.detail

func _process(delta: float) -> void:
	if finished or index < 0:
		return
	_poll -= delta
	if _poll > 0.0:
		return
	_poll = 0.25
	if steps[index].check.call():
		_advance()
	elif index == 5:
		Events.objective_changed.emit(steps[index].text, current_detail())
	# failure condition
	if Game.alarm_on and Game.police_timer <= 0.0:
		finished = true
		Events.mission_finished.emit(false)
