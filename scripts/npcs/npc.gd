class_name NPC
extends CharacterBody3D
## Civilian NPC with a small, readable state machine.
## Perception: sight cone + line of sight (5 Hz), hearing via the Events bus.
## Personalities change how they react: "brave" (goes for the alarm),
## "runner" (flees and calls the police), "freezer" (hides), "curious".
## This is intentionally simple, modular AI - not "advanced" AI.

enum State { IDLE, WANDER, WORK, INVESTIGATE, ALERT, FLEE, COWER, SURRENDER, ALARM_RUN, DOWN, ESCAPED }

const WALK_SPEED := 1.35
const RUN_SPEED := 4.3
const SIGHT_RANGE := 16.0
const SIGHT_COS := 0.34   # ~70 degrees each side

@export var npc_name := "Customer"
@export var role := "customer"          # clerk, customer, stocker, smoker
@export var personality := "runner"     # brave, runner, freezer, curious
@export var voice := "m"
@export var home: String = ""
@export var browse_points: Array[String] = []

var level: StoreBuilder
var state: State = State.IDLE
var body: NPCBody
var intimidation := 0.0

var _path: PackedVector3Array = PackedVector3Array()
var _path_i := 0
var _speed := WALK_SPEED
var _wait := 0.0
var _state_t := 0.0
var _perc_t := 0.0
var _player: Player
var _icon: Label3D
var _speech: Label3D
var _speech_t := 0.0
var _arrived_cb: Callable
var _face_dir := Vector3.FORWARD
var _stuck_t := 0.0
var _last_pos := Vector3.ZERO
var _greeted := false
var _alert_src := Vector3.ZERO
var _rng := RandomNumberGenerator.new()
var _press_t := 0.0
var _seen_masked := false

const CHATTER := ["Hmm, where's the salsa...", "Is this on sale?", "They're out of oat milk again.", "...", "Ugh, prices.", "Do they have AA batteries?"]

func _ready() -> void:
	add_to_group("npc")
	add_to_group("interactable")
	_rng.seed = hash(npc_name)
	collision_layer = MatLib.L_NPC
	collision_mask = MatLib.L_WORLD | MatLib.L_PLAYER
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.875
	add_child(cs)
	_icon = Label3D.new()
	_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_icon.font_size = 96
	_icon.outline_size = 18
	_icon.pixel_size = 0.003
	_icon.position.y = 2.15
	_icon.no_depth_test = true
	add_child(_icon)
	_speech = Label3D.new()
	_speech.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_speech.font_size = 34
	_speech.outline_size = 10
	_speech.pixel_size = 0.0022
	_speech.position.y = 1.95
	_speech.modulate = Color(1, 1, 1, 0)
	_speech.outline_modulate = Color(0, 0, 0, 0)
	_speech.width = 600
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD
	add_child(_speech)
	Events.gunshot.connect(_on_gunshot)
	Events.noise_made.connect(_on_noise)
	Events.player_masked.connect(_on_player_masked)
	Events.alarm_raised.connect(_on_alarm)
	Events.npc_down.connect(_on_other_down)
	_last_pos = global_position
	_set_state(State.WORK if role == "stocker" else State.IDLE)

func setup_body(b: NPCBody) -> void:
	body = b
	add_child(b)
	b.build()

# ------------------------------------------------------------ helpers -----
func is_surrendered() -> bool:
	return state == State.SURRENDER

func is_calm() -> bool:
	return state in [State.IDLE, State.WANDER, State.WORK, State.INVESTIGATE, State.ALERT]

func _get_player() -> Player:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	return _player

func say(text: String, dur := 2.6) -> void:
	_speech.text = text
	_speech_t = dur

func vocal(kind: String, vol := 0.0) -> void:
	Sfx.play_at("npc_%s_%s" % [kind, voice], global_position + Vector3.UP * 1.6, vol, 0.1)

func _set_icon(t: String, c: Color) -> void:
	_icon.text = t
	_icon.modulate = c

func _set_state(s: State) -> void:
	state = s
	_state_t = 0.0
	match s:
		State.IDLE, State.WANDER, State.WORK, State.INVESTIGATE:
			_set_icon("", Color.WHITE)
		State.ALERT:
			_set_icon("?", Color(1, 0.85, 0.2))
		State.FLEE, State.ALARM_RUN:
			_set_icon("!", Color(1, 0.25, 0.2))
		State.COWER:
			_set_icon("!", Color(1, 0.6, 0.2))
		State.SURRENDER:
			_set_icon("", Color.WHITE)
		State.DOWN, State.ESCAPED:
			_set_icon("", Color.WHITE)
	Events.npc_state_changed.emit(self, State.keys()[s])

func go_to(wp_name: String, run := false, cb := Callable()) -> void:
	if level == null or not level.wp.has(wp_name):
		return
	_path = level.path_between(global_position, wp_name)
	_path_i = 0
	_speed = RUN_SPEED if run else WALK_SPEED
	_arrived_cb = cb
	_stuck_t = 0.0

func _stop() -> void:
	_path = PackedVector3Array()
	_path_i = 0

func _moving() -> bool:
	return _path_i < _path.size()

# ------------------------------------------------------------ perception --
func _can_see_player() -> bool:
	var p := _get_player()
	if p == null:
		return false
	var eye := global_position + Vector3.UP * 1.6
	var target := p.global_position + Vector3.UP * 1.3
	var to := target - eye
	var d := to.length()
	if d > SIGHT_RANGE:
		return false
	var fwd := body.global_basis.z
	if d > 2.5 and fwd.dot(to.normalized()) < SIGHT_COS:
		return false
	var q := PhysicsRayQueryParameters3D.create(eye, target)
	q.collision_mask = MatLib.L_WORLD
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty()

func _on_player_masked(_p: Node) -> void:
	if is_calm() and _can_see_player():
		_threat(_get_player().global_position, true)

func _on_gunshot(origin: Vector3, _shooter: Node) -> void:
	if state in [State.DOWN, State.ESCAPED]:
		return
	if global_position.distance_to(origin) < 32.0:
		if state == State.SURRENDER:
			vocal("gasp", -4.0)
			intimidation = 1.0
			return
		_threat(origin, true)

func _on_noise(origin: Vector3, radius: float, _kind: StringName) -> void:
	if Game.mission_time < 3.0:
		return
	if not is_calm() or global_position.distance_to(origin) > radius:
		return
	if Game.phase == Game.Phase.HEIST:
		_threat(origin, false)
		return
	_alert_src = origin
	if personality == "curious" or role == "stocker":
		_set_state(State.INVESTIGATE)
		say("Huh? What was that?")
		var n := level.astar.get_closest_point(Vector3(origin.x, 0, origin.z))
		var wn := ""
		for k in level.wp.keys():
			if level.wp[k] == n:
				wn = k
		if wn != "":
			go_to(wn)
	else:
		_set_state(State.ALERT)
		say(["What was that?!", "Whoa!", "Hello?"][_rng.randi() % 3])
		_stop()

func _on_alarm(_reason: String) -> void:
	if is_calm():
		_threat(global_position, false)

func _on_other_down(n: Node) -> void:
	if n != self and state not in [State.DOWN, State.ESCAPED, State.SURRENDER] and global_position.distance_to(n.global_position) < 20:
		_threat(n.global_position, true)

## Core reaction dispatcher: personality decides what "scared" looks like.
func _threat(src: Vector3, strong: bool) -> void:
	if state in [State.DOWN, State.ESCAPED, State.SURRENDER, State.FLEE, State.ALARM_RUN, State.COWER]:
		return
	_alert_src = src
	vocal("scream" if strong else "gasp")
	if role == "clerk" and personality == "brave" and not Game.alarm_on:
		_start_alarm_run()
	elif personality == "runner":
		_flee()
	else:
		_cower()

func _start_alarm_run() -> void:
	_set_state(State.ALARM_RUN)
	say("Oh no no no...")
	Events.hint.emit("The clerk is going for the panic button! Aim at him or shout [F]!")
	go_to("panic", true)

func _flee() -> void:
	_set_state(State.FLEE)
	say(["Help! HELP!", "I'm outta here!", "Call the cops!"][_rng.randi() % 3])
	var p := _get_player()
	var exit := "exit_l"
	if p and p.global_position.x < 0:
		exit = "exit_r"
	go_to(exit, true)

func _cower() -> void:
	_set_state(State.COWER)
	_stop()
	say(["Don't hurt me!", "Oh God...", "Please, please..."][_rng.randi() % 3])

# --------------------------------------------------------- player input ---
func on_aimed_at(p: Player, amount: float) -> void:
	if state in [State.DOWN, State.ESCAPED] or Game.phase != Game.Phase.HEIST:
		return
	if state == State.SURRENDER:
		intimidation = 1.0
		return
	if is_calm():
		_threat(p.global_position, true)
	var k: float = {"freezer": 2.2, "runner": 1.0, "brave": 0.9, "curious": 1.4}.get(personality, 1.0)
	intimidation += amount * k
	if intimidation >= 1.0:
		_surrender()

func on_shout(p: Player) -> void:
	if state in [State.DOWN, State.ESCAPED] or Game.phase != Game.Phase.HEIST:
		return
	var d := global_position.distance_to(p.global_position)
	if d > 13.0 or (d > 5.0 and not _can_see_player_any_dir()):
		return
	if state == State.SURRENDER:
		intimidation = 1.0
		return
	if is_calm():
		_threat(p.global_position, true)
	intimidation += {"freezer": 1.2, "runner": 0.55, "brave": 0.6, "curious": 0.8}.get(personality, 0.6)
	if intimidation >= 1.0:
		_surrender()

func _can_see_player_any_dir() -> bool:
	var p := _get_player()
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.5, p.global_position + Vector3.UP * 1.4)
	q.collision_mask = MatLib.L_WORLD
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _surrender() -> void:
	if state == State.SURRENDER:
		return
	_set_state(State.SURRENDER)
	_stop()
	intimidation = 1.0
	vocal("plead")
	if role == "clerk":
		say("Okay! OKAY! Take whatever you want!")
	else:
		say(["Please don't shoot!", "I didn't see anything!", "I have kids!"][_rng.randi() % 3])

func on_bullet_hit(_pos: Vector3, _dir: Vector3) -> void:
	if state in [State.DOWN, State.ESCAPED]:
		return
	_set_state(State.DOWN)
	_stop()
	collision_layer = 0
	Sfx.play_at("body_fall", global_position, 0.0)
	vocal("gasp", 2.0)
	_speech_t = 0.0
	Game.civilians_down += 1
	remove_from_group("interactable")
	Events.npc_down.emit(self)
	Events.hint.emit("Civilian down. -$%d from your cut." % Game.CIVILIAN_PENALTY)

# interaction (clerk gives the key when cooperating)
func get_prompt(_p: Node) -> String:
	if role == "clerk" and state == State.SURRENDER and not Game.has_flag(&"has_key"):
		return "Demand the office key"
	return ""

func get_hold_time(_p: Node) -> float:
	return 0.0

func interact(_p: Node) -> void:
	if role == "clerk" and state == State.SURRENDER and not Game.has_flag(&"has_key"):
		say("Here! The office key! Just take it!")
		vocal("plead")
		Sfx.play_ui("key_pickup")
		Game.set_flag(&"has_key")
		# the spare on the hook board is no longer needed
		Events.hint.emit("The clerk handed over the office key")

# ------------------------------------------------------------ main loop ---
func _physics_process(delta: float) -> void:
	_state_t += delta
	_speech_t -= delta
	var a: float = clamp(_speech_t, 0.0, 0.4) / 0.4
	_speech.modulate.a = a
	_speech.outline_modulate.a = a * 0.8
	if state == State.ESCAPED:
		return
	_perc_t -= delta
	if _perc_t <= 0.0:
		_perc_t = 0.2
		_perceive()
	_think(delta)
	# movement along path
	var hv := Vector3.ZERO
	if _moving() and state != State.DOWN:
		var tgt := _path[_path_i]
		var to := Vector3(tgt.x - global_position.x, 0, tgt.z - global_position.z)
		if to.length() < (0.45 if _speed > 2.0 else 0.3):
			_path_i += 1
			if not _moving() and _arrived_cb.is_valid():
				var cb := _arrived_cb
				_arrived_cb = Callable()
				cb.call()
		else:
			hv = to.normalized() * _speed
			_face_dir = to.normalized()
		# stuck detection
		_stuck_t += delta
		if _stuck_t > 1.0:
			if global_position.distance_to(_last_pos) < 0.25:
				# blocked: open any nearby door first, then skip the waypoint
				var opened := false
				for d in get_tree().get_nodes_in_group("door"):
					if not d.is_open and d.global_position.distance_to(global_position) < 2.2:
						d.open_for_npc()
						opened = true
				if not opened:
					_path_i += 1
			_last_pos = global_position
			_stuck_t = 0.0
	velocity.x = hv.x
	velocity.z = hv.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - 12.0 * delta
	if state != State.DOWN:
		move_and_slide()
	# facing
	if body:
		var want := atan2(_face_dir.x, _face_dir.z)
		body.rotation.y = lerp_angle(body.rotation.y, want, clamp(delta * 8.0, 0, 1))
		_update_head_look()
		body.animate(delta, hv.length())

func _update_head_look() -> void:
	var p := _get_player()
	body.look_yaw = 0.0
	if p == null or state in [State.DOWN, State.COWER]:
		return
	if global_position.distance_to(p.global_position) < 6.0 or state in [State.SURRENDER, State.ALERT]:
		var to := p.global_position - global_position
		var ang := wrapf(atan2(to.x, to.z) - body.rotation.y, -PI, PI)
		body.look_yaw = clamp(ang, -1.2, 1.2)

func _perceive() -> void:
	var p := _get_player()
	if p == null:
		return
	if Game.phase == Game.Phase.HEIST and is_calm() and _can_see_player():
		_threat(p.global_position, true)
	# clerk greets the player while casing
	if role == "clerk" and not _greeted and Game.phase == Game.Phase.CASING and state == State.IDLE:
		if global_position.distance_to(p.global_position) < 5.5 and _can_see_player():
			_greeted = true
			say("Evening. Let me know if you need anything.")

func _think(delta: float) -> void:
	match state:
		State.IDLE:
			_pose(NPCBody.Pose.IDLE)
			_idle_behaviour(delta)
		State.WANDER:
			_pose(NPCBody.Pose.WALK if _moving() else NPCBody.Pose.LOOK_SHELF)
		State.WORK:
			_pose(NPCBody.Pose.CARRY if _moving() else NPCBody.Pose.IDLE)
			if not _moving():
				_wait -= delta
				if _wait <= 0.0:
					_wait = _rng.randf_range(3.0, 6.0)
					var opts := browse_points if not browse_points.is_empty() else [home]
					go_to(opts[_rng.randi() % opts.size()])
		State.INVESTIGATE:
			_pose(NPCBody.Pose.WALK if _moving() else NPCBody.Pose.IDLE)
			if not _moving():
				_face_dir = (_alert_src - global_position).normalized()
				if _state_t > 6.0:
					say("Weird.")
					_back_to_routine()
		State.ALERT:
			_pose(NPCBody.Pose.IDLE)
			var to := _alert_src - global_position
			to.y = 0
			if to.length() > 0.1:
				_face_dir = to.normalized()
			if _state_t > 3.0:
				_back_to_routine()
		State.FLEE:
			_pose(NPCBody.Pose.RUN)
			if not _moving():
				_escape()
		State.ALARM_RUN:
			_pose(NPCBody.Pose.RUN if _moving() else NPCBody.Pose.PRESS)
			if not _moving():
				_face_dir = Vector3(-1, 0, 0)
				_press_t += delta
				if _press_t > 1.1:
					var btn := get_tree().get_first_node_in_group("panic_button")
					if btn and not Game.alarm_on:
						btn.press("The clerk hit the silent alarm")
						say("Police are on their way!")
					_cower()
		State.COWER:
			_pose(NPCBody.Pose.COWER)
		State.SURRENDER:
			_pose(NPCBody.Pose.HANDS_UP)
			_surrender_logic(delta)
		State.DOWN:
			_pose(NPCBody.Pose.DOWN)

func _pose(p: NPCBody.Pose) -> void:
	if body and body.pose != p:
		body.set_pose(p)

func _idle_behaviour(delta: float) -> void:
	_wait -= delta
	if role == "smoker":
		_pose(NPCBody.Pose.SMOKE)
		_face_dir = Vector3(0, 0, 1)
		return
	if role == "clerk":
		_face_dir = Vector3(-1, 0, 0)
		if _wait <= 0.0:
			_wait = _rng.randf_range(10.0, 18.0)
			if _rng.randf() < 0.5:
				_set_state(State.WANDER)
				go_to("behind_back", false, func(): _return_home())
		return
	# customers: browse random points
	if _wait <= 0.0 and not browse_points.is_empty():
		_set_state(State.WANDER)
		var target := browse_points[_rng.randi() % browse_points.size()]
		go_to(target, false, _on_browse_arrived)

func _on_browse_arrived() -> void:
	_face_dir = Vector3(1 if _rng.randf() < 0.5 else -1, 0, 0)
	_wait = _rng.randf_range(3.0, 7.0)
	if _rng.randf() < 0.3:
		say(CHATTER[_rng.randi() % CHATTER.size()], 2.2)
	get_tree().create_timer(_wait).timeout.connect(func():
		if state == State.WANDER:
			_set_state(State.IDLE)
			_wait = 0.0)

func _return_home() -> void:
	if state == State.WANDER:
		go_to(home, false, func():
			if state == State.WANDER:
				_set_state(State.IDLE))

func _back_to_routine() -> void:
	if role == "stocker":
		_set_state(State.WORK)
	elif role == "clerk":
		_set_state(State.WANDER)
		go_to(home, false, func():
			if state == State.WANDER:
				_set_state(State.IDLE))
	else:
		_set_state(State.IDLE)
		_wait = 1.0

func _surrender_logic(_delta: float) -> void:
	# Surrendered civilians may try something if left unattended.
	var p := _get_player()
	if p == null:
		return
	var far := global_position.distance_to(p.global_position) > 9.0
	if not far:
		_state_t = min(_state_t, 5.0)
		return
	if personality == "runner" and _state_t > 22.0:
		intimidation = 0.0
		say("Now's my chance...")
		_flee()
	elif role == "clerk" and personality == "brave" and _state_t > 28.0 and not Game.alarm_on:
		intimidation = 0.0
		_start_alarm_run()

func _escape() -> void:
	_set_state(State.ESCAPED)
	visible = false
	collision_layer = 0
	remove_from_group("interactable")
	if Game.phase == Game.Phase.HEIST:
		Game.raise_alarm("%s escaped and called 911" % npc_name)
