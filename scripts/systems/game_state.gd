extends Node
## Session/mission state shared by all systems. In multiplayer this state
## would be owned by the host and replicated (see docs/MULTIPLAYER.md).

enum Phase { CASING, HEIST, ESCAPED, BUSTED }

const POLICE_RESPONSE_TIME := 60.0   # seconds from alarm until the first police wave
const STEALTH_BONUS := 5000          # paid if you leave without ever raising the alarm
const ZIP_TIES := 8

var phase: Phase = Phase.CASING
var loot_carried := 0        # cash picked up (in pockets)
var loot_secured := 0        # cash delivered to the van
var bags_secured := 0
var civilians_down := 0
var guards_down := 0
var cops_down := 0
var zip_ties := ZIP_TIES
var police_arrived := false
var shots_fired := 0
var alarm_on := false
var police_timer := -1.0     # < 0 means police not called yet
var mission_time := 0.0
var flags := {}              # mission flags e.g. &"has_key"
var mouse_sensitivity := 0.0025
var quality := "high"   # "high" or "low"
var autotest := false
var shots_dir := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	autotest = "--autotest" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots_dir = a.substr(8)

func reset() -> void:
	phase = Phase.CASING
	loot_carried = 0
	loot_secured = 0
	bags_secured = 0
	civilians_down = 0
	guards_down = 0
	cops_down = 0
	zip_ties = ZIP_TIES
	police_arrived = false
	shots_fired = 0
	alarm_on = false
	police_timer = -1.0
	mission_time = 0.0
	flags.clear()

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if phase == Phase.CASING or phase == Phase.HEIST:
		mission_time += delta
		if police_timer >= 0.0:
			police_timer = max(0.0, police_timer - delta)
			if police_timer <= 0.0 and not police_arrived:
				police_arrived = true
				Events.police_arrived.emit()

func set_flag(f: StringName) -> void:
	flags[f] = true
	Events.item_flag.emit(f)

func has_flag(f: StringName) -> bool:
	return flags.get(f, false)

func raise_alarm(reason: String) -> void:
	if alarm_on:
		return
	alarm_on = true
	police_timer = POLICE_RESPONSE_TIME
	Events.alarm_raised.emit(reason)

func add_loot(amount: int, label: String) -> void:
	loot_carried += amount
	Events.loot_collected.emit(amount, label)

func secure_carried() -> int:
	var a := loot_carried
	loot_secured += a
	loot_carried = 0
	if a > 0:
		Events.loot_secured.emit(a)
	return a

func secure_bag(amount: int) -> void:
	loot_secured += amount
	bags_secured += 1
	Events.loot_secured.emit(amount)

## Killing people never costs you money. Staying quiet earns a bonus.
func stealth_bonus() -> int:
	return STEALTH_BONUS if not alarm_on and loot_secured > 0 else 0

func final_take() -> int:
	return loot_secured + stealth_bonus()

func _add_key(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev: InputEvent
		if k is String and k.begins_with("mouse"):
			ev = InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT if k == "mouse_left" else MOUSE_BUTTON_RIGHT
		else:
			ev = InputEventKey.new()
			ev.physical_keycode = k
		InputMap.action_add_event(action, ev)

func _setup_input() -> void:
	_add_key("move_forward", [KEY_W, KEY_UP])
	_add_key("move_back", [KEY_S, KEY_DOWN])
	_add_key("move_left", [KEY_A, KEY_LEFT])
	_add_key("move_right", [KEY_D, KEY_RIGHT])
	_add_key("jump", [KEY_SPACE])
	_add_key("sprint", [KEY_SHIFT])
	_add_key("crouch", [KEY_CTRL, KEY_C])
	_add_key("interact", [KEY_E])
	_add_key("fire", ["mouse_left"])
	_add_key("aim", ["mouse_right"])
	_add_key("reload", [KEY_R])
	_add_key("mask", [KEY_G])
	_add_key("shout", [KEY_F])
	_add_key("toggle_help", [KEY_F1, KEY_H])
	_add_key("pause", [KEY_ESCAPE])
	_add_key("toggle_fps", [KEY_F3])
	_add_key("weapon_1", [KEY_1])
	_add_key("weapon_2", [KEY_2])
