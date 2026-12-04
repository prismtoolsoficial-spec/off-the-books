class_name NPC
extends CharacterBody3D
## Every person in the level: civilians, staff, security guards and police.
## Small readable state machine + sight (cone + line of sight) + hearing via
## the Events bus.
##   Civilians: brave (goes for the alarm), runner (flees, calls 911),
##              freezer (hides), curious (investigates noises).
##   Armed (guard, cop): build suspicion when they see you masked, raise the
##              alarm and fight. Dead guards carry a pager that must be answered.

enum State { IDLE, WANDER, WORK, INVESTIGATE, ALERT, FLEE, COWER, SURRENDER, ALARM_RUN, DOWN, ESCAPED, TIED, COMBAT, PATROL }

const WALK_SPEED := 1.35
const RUN_SPEED := 4.3
const SIGHT_RANGE := 18.0
const SIGHT_COS := 0.34   # ~70 degrees each side
const PAGER_TIME := 12.0

@export var npc_name := "Customer"
@export var role := "customer"          # teller, manager, customer, janitor, guard, cop
@export var personality := "runner"     # brave, runner, freezer, curious, armed
@export var voice := "m"
@export var home: String = ""
@export var browse_points: Array[String] = []
@export var alarm_wp := ""              # where a brave NPC runs to hit the alarm
@export var face_home := Vector3.ZERO   # facing when idle at home

var level: LevelBase
var state: State = State.IDLE
var body: NPCBody
var intimidation := 0.0
var hp := 60.0
var armed := false
var suspicion := 0.0
var pager_t := -1.0
var pager_answered := false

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
var _patrol_i := 0
var _shoot_t := 0.0
var _repath_t := 0.0
var _sees_player := false
var _bleed_t := 0.0
var _wounded := false
var _staff_warned := false
var _col: CollisionShape3D
var _muzzle_light: OmniLight3D
var _pager_beep := 0.0

const CHATTER := ["Hmm, I need to talk to someone about my card.", "How long is this line?", "Ugh, these fees.", "...", "I'll just use the ATM.", "Is the notary in today?"]

func _ready() -> void:
	add_to_group("npc")
	add_to_group("interactable")
	_rng.seed = hash(npc_name)
	armed = role in ["guard", "cop"]
	if armed:
		add_to_group("armed")
		personality = "armed"
	hp = {"guard": 110.0, "cop": 120.0, "swat": 180.0}.get(role, 60.0)
	collision_layer = MatLib.L_NPC
	collision_mask = MatLib.L_WORLD | MatLib.L_PLAYER
	_col = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.75
	_col.shape = cap
	_col.position.y = 0.875
	add_child(_col)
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
	if role == "cop":
		_set_state(State.COMBAT)
	elif role == "guard" and browse_points.size() > 1:
		_set_state(State.PATROL)
	elif role == "janitor":
		_set_state(State.WORK)
	else:
		_set_state(State.IDLE)
	if face_home != Vector3.ZERO:
		_face_dir = face_home

func setup_body(b: NPCBody) -> void:
	body = b
	add_child(b)
	b.build()
	b.rotation.y = atan2(_face_dir.x, _face_dir.z)
	if armed:
		_muzzle_light = OmniLight3D.new()
		_muzzle_light.light_color = Color(1.0, 0.8, 0.5)
		_muzzle_light.light_energy = 0.0
		_muzzle_light.omni_range = 5.0
		add_child(_muzzle_light)
		_muzzle_light.position = Vector3(0, 1.4, 0.5)

# ------------------------------------------------------------ helpers -----
func is_surrendered() -> bool:
	return state == State.SURRENDER or state == State.TIED

func is_dead() -> bool:
	return state == State.DOWN

func is_calm() -> bool:
	return state in [State.IDLE, State.WANDER, State.WORK, State.INVESTIGATE, State.ALERT, State.PATROL]

func _get_player() -> Player:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	return _player

func say(text: String, dur := 2.6) -> void:
	_speech.text = text
	_speech_t = dur

func vocal(kind: String, vol := 0.0) -> void:
	var v := voice
	if kind == "hey":
		Sfx.play_at("npc_hey", global_position + Vector3.UP * 1.6, vol, 0.1)
		return
	Sfx.play_at("npc_%s_%s" % [kind, v], global_position + Vector3.UP * 1.6, vol, 0.1)

func _set_icon(t: String, c: Color) -> void:
	_icon.text = t
	_icon.modulate = c

func _set_state(s: State) -> void:
	state = s
	_state_t = 0.0
	match s:
		State.IDLE, State.WANDER, State.WORK, State.INVESTIGATE, State.PATROL:
			_set_icon("", Color.WHITE)
		State.ALERT:
			_set_icon("?", Color(1, 0.85, 0.2))
		State.FLEE, State.ALARM_RUN:
			_set_icon("!", Color(1, 0.25, 0.2))
		State.COWER:
			_set_icon("!", Color(1, 0.6, 0.2))
		State.COMBAT:
			_set_icon("" if role == "cop" else "!", Color(1, 0.15, 0.1))
		_:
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

func go_near(p: Vector3, speed: float) -> void:
	_path = level.path_to_point(global_position, p)
	_path_i = 0
	# skip the first point if it is behind us
	if _path.size() > 1 and global_position.distance_to(_path[1]) < _path[0].distance_to(_path[1]):
		_path_i = 1
	_speed = speed
	_arrived_cb = Callable()
	_stuck_t = 0.0

func _stop() -> void:
	_path = PackedVector3Array()
	_path_i = 0

func _moving() -> bool:
	return _path_i < _path.size()

# ------------------------------------------------------------ perception --
func _los_to(target: Vector3) -> bool:
	var eye := global_position + Vector3.UP * 1.6
	var q := PhysicsRayQueryParameters3D.create(eye, target)
	q.collision_mask = MatLib.L_WORLD
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _can_see_player(range_m := SIGHT_RANGE, cone := true) -> bool:
	var p := _get_player()
	if p == null or p.dead:
		return false
	var eye := global_position + Vector3.UP * 1.6
	var target := p.global_position + Vector3.UP * (0.9 if p.is_crouching() else 1.3)
	var to := target - eye
	var d := to.length()
	if d > range_m:
		return false
	var fwd := body.global_basis.z
	if cone and d > 2.0 and fwd.dot(to.normalized()) < SIGHT_COS:
		return false
	return _los_to(target)

func _can_see_point(pt: Vector3, range_m: float) -> bool:
	var eye := global_position + Vector3.UP * 1.6
	var to := pt - eye
	if to.length() > range_m:
		return false
	if body.global_basis.z.dot(to.normalized()) < SIGHT_COS:
		return false
	return _los_to(pt)

func _on_player_masked(_p: Node) -> void:
	if armed:
		return
	if is_calm() and _can_see_player():
		_threat(_get_player().global_position, true)

func _on_gunshot(origin: Vector3, shooter: Node) -> void:
	if state in [State.DOWN, State.ESCAPED]:
		return
	if global_position.distance_to(origin) > 40.0:
		return
	if armed:
		if shooter == self or (shooter != null and shooter.is_in_group("armed")):
			return
		_enter_combat(origin, "Shots fired! Shots fired!")
		return
	if state == State.SURRENDER or state == State.TIED:
		vocal("gasp", -4.0)
		intimidation = 1.0
		return
	_threat(origin, true)

func _on_noise(origin: Vector3, radius: float, kind: StringName) -> void:
	if Game.mission_time < 3.0:
		return
	if not is_calm() or global_position.distance_to(origin) > radius:
		return
	if armed:
		# guards walk over to check noises
		_alert_src = origin
		suspicion = max(suspicion, 0.35 if kind == &"suppressed" else 0.2)
		if state != State.INVESTIGATE:
			_set_state(State.INVESTIGATE)
			say(["What was that?", "Hello? Someone there?", "Hm?"][_rng.randi() % 3])
			go_near(origin, WALK_SPEED * 1.4)
		return
	if Game.phase == Game.Phase.HEIST:
		_threat(origin, kind != &"suppressed")
		return
	_alert_src = origin
	if personality == "curious" or role == "janitor":
		_set_state(State.INVESTIGATE)
		say("Huh? What was that?")
		go_near(origin, WALK_SPEED)
	else:
		_set_state(State.ALERT)
		say(["What was that?!", "Whoa!", "Hello?"][_rng.randi() % 3])
		_stop()

func _on_alarm(_reason: String) -> void:
	if armed:
		if state not in [State.DOWN, State.COMBAT]:
			_enter_combat(_get_player().global_position, "")
		return
	if is_calm():
		_threat(global_position, false)

func _on_other_down(n: Node) -> void:
	if n == self or state in [State.DOWN, State.ESCAPED, State.SURRENDER, State.TIED]:
		return
	if global_position.distance_to(n.global_position) > 14.0:
		return
	if not _los_to(n.global_position + Vector3.UP * 0.6) and global_position.distance_to(n.global_position) > 5.0:
		return
	if armed:
		_enter_combat(_get_player().global_position, "Man down!")
	else:
		_threat(n.global_position, true)

## Core civilian reaction: personality decides what "scared" looks like.
func _threat(src: Vector3, strong: bool) -> void:
	if armed:
		_enter_combat(src, "")
		return
	if state in [State.DOWN, State.ESCAPED, State.SURRENDER, State.TIED, State.FLEE, State.ALARM_RUN, State.COWER]:
		return
	_alert_src = src
	vocal("scream" if strong else "gasp")
	if personality == "brave" and alarm_wp != "" and not Game.alarm_on:
		_start_alarm_run()
	elif personality == "runner":
		_flee()
	else:
		_cower()

func _start_alarm_run() -> void:
	_set_state(State.ALARM_RUN)
	say("Oh no no no...")
	Events.hint.emit("%s is going for the alarm! Aim at them or shout [F]!" % npc_name)
	_press_t = 0.0
	go_to(alarm_wp, true)

func _flee() -> void:
	_set_state(State.FLEE)
	say(["Help! HELP!", "I'm outta here!", "Call the cops!"][_rng.randi() % 3])
	var p := _get_player()
	# pick the exit furthest from the player
	var best := ""
	var best_d := -1.0
	for e in ["exit_w", "exit_e"]:
		if level.wp.has(e):
			var d: float = level.wp_pos[e].distance_to(p.global_position) if p else 0.0
			if d > best_d:
				best_d = d
				best = e
	if best != "":
		go_to(best, true)

func _cower() -> void:
	_set_state(State.COWER)
	_stop()
	say(["Don't hurt me!", "Oh God...", "Please, please..."][_rng.randi() % 3])

# --------------------------------------------------------------- combat ---
func _enter_combat(src: Vector3, line: String) -> void:
	if state == State.DOWN:
		return
	var first := state != State.COMBAT
	_alert_src = src
	if first:
		_set_state(State.COMBAT)
		_shoot_t = _rng.randf_range(0.5, 0.9)   # reaction time
		if line != "":
			say(line)
			vocal("hey", 2.0)
	if role == "guard" and not Game.alarm_on:
		Game.raise_alarm("%s radioed it in" % npc_name)

func _combat(delta: float) -> void:
	var p := _get_player()
	if p == null or p.dead:
		_pose(NPCBody.Pose.IDLE)
		_stop()
		return
	var ppos := p.global_position
	var d := global_position.distance_to(ppos)
	_sees_player = d < 40.0 and _can_see_player(40.0, false)
	if _sees_player:
		_alert_src = ppos
		var to := ppos - global_position
		to.y = 0
		_face_dir = to.normalized()
		var keep := 9.0 if role == "cop" else 7.0
		if d > keep + 4.0:
			# push in while shooting
			if not _moving() or _repath_t <= 0.0:
				_repath_t = 1.2
				go_near(ppos, RUN_SPEED * 0.7)
		elif _moving():
			_stop()
		_shoot_t -= delta
		if _shoot_t <= 0.0:
			_shoot_t = _rng.randf_range(0.55, 1.05) if role == "cop" else _rng.randf_range(0.7, 1.3)
			_shoot_at(p, d)
		_pose(NPCBody.Pose.AIM_WALK if _moving() else NPCBody.Pose.AIM)
	else:
		_shoot_t = max(_shoot_t, 0.45)
		_repath_t -= delta
		if _repath_t <= 0.0 or not _moving():
			_repath_t = 1.5
			go_near(ppos, RUN_SPEED * 0.85)
		_pose(NPCBody.Pose.RUN if _moving() else NPCBody.Pose.AIM)

func _shoot_at(p: Player, d: float) -> void:
	var muzzle: Vector3 = body.gun_muzzle.global_position if body.gun_muzzle else global_position + Vector3.UP * 1.4
	Sfx.play_at("gunshot", muzzle, 0.0, 0.1)
	if _muzzle_light:
		_muzzle_light.light_energy = 2.5
		get_tree().create_timer(0.05).timeout.connect(func():
			if is_instance_valid(_muzzle_light): _muzzle_light.light_energy = 0.0)
	var chance := 0.62 - d * 0.012
	var pv := Vector2(p.velocity.x, p.velocity.z).length()
	if pv > 4.5:
		chance -= 0.18
	elif pv > 1.0:
		chance -= 0.08
	if p.is_crouching():
		chance -= 0.1
	chance = clamp(chance, 0.1, 0.8)
	var target := p.global_position + Vector3.UP * 1.2
	if _rng.randf() < chance:
		var dmg := _rng.randf_range(8.0, 13.0) if role == "cop" else _rng.randf_range(7.0, 11.0)
		p.take_damage(dmg, global_position)
		_tracer(muzzle, target)
	else:
		var miss := target + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.6, 0.8), _rng.randf_range(-1, 1)).normalized() * _rng.randf_range(0.5, 1.4)
		var dir := (miss - muzzle).normalized()
		var q := PhysicsRayQueryParameters3D.create(muzzle, muzzle + dir * (d + 6.0))
		q.collision_mask = MatLib.L_WORLD | MatLib.L_GLASS | MatLib.L_PROP
		q.exclude = [get_rid()]
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		var end: Vector3 = muzzle + dir * (d + 6.0)
		if not h.is_empty():
			end = h.position
			if h.collider.has_method("on_bullet_hit") and not h.collider.is_in_group("npc"):
				h.collider.on_bullet_hit(h.position, dir, 10.0)
			else:
				Sfx.play_at("impact_%d" % _rng.randi_range(0, 2), end, -4.0)
				if _rng.randf() < 0.4:
					Sfx.play_at("ricochet", end, -4.0)
		_tracer(muzzle, end)

func _tracer(a: Vector3, b: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	im.surface_add_vertex(a)
	im.surface_add_vertex(b)
	im.surface_end()
	mi.mesh = im
	mi.material_override = MatLib.emissive(Color(1.0, 0.85, 0.5), 3.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_tree().current_scene.add_child(mi)
	get_tree().create_timer(0.06).timeout.connect(mi.queue_free)

# --------------------------------------------------------- player input ---
func on_aimed_at(p: Player, amount: float) -> void:
	if state in [State.DOWN, State.ESCAPED, State.TIED] or Game.phase != Game.Phase.HEIST:
		return
	if armed:
		return   # guards and police don't give up
	if state == State.SURRENDER:
		intimidation = 1.0
		_state_t = 0.0
		return
	if is_calm():
		_threat(p.global_position, true)
	var k: float = {"freezer": 2.2, "runner": 1.0, "brave": 0.9, "curious": 1.4}.get(personality, 1.0)
	intimidation += amount * k
	if intimidation >= 1.0:
		_surrender()

func on_shout(p: Player) -> void:
	if state in [State.DOWN, State.ESCAPED, State.TIED] or Game.phase != Game.Phase.HEIST:
		return
	var d := global_position.distance_to(p.global_position)
	if d > 13.0 or (d > 5.0 and not _los_to(p.global_position + Vector3.UP * 1.4)):
		return
	if armed:
		if is_calm():
			_enter_combat(p.global_position, "Drop the weapon!")
		return
	if state == State.SURRENDER:
		intimidation = 1.0
		_state_t = 0.0
		return
	if is_calm():
		_threat(p.global_position, true)
	intimidation += {"freezer": 1.2, "runner": 0.55, "brave": 0.6, "curious": 0.8}.get(personality, 0.6)
	if intimidation >= 1.0:
		_surrender()

func _surrender() -> void:
	if state == State.SURRENDER:
		return
	_set_state(State.SURRENDER)
	_stop()
	intimidation = 1.0
	vocal("plead")
	match role:
		"manager":
			say("Okay! Okay! I'll do whatever you want!")
		"teller":
			say("Take it! Just take it!")
		_:
			say(["Please don't shoot!", "I didn't see anything!", "I have kids!"][_rng.randi() % 3])

## Bullet hit. Headshots deal triple damage. Killing anyone never costs money.
func on_bullet_hit(pos: Vector3, dir: Vector3, dmg := 40.0) -> void:
	if state == State.ESCAPED:
		return
	var head := pos.y - global_position.y > 1.48 * (body.height_scale if body else 1.0)
	if state == State.DOWN:
		Blood.wound(self, pos, dir, [get_rid()], 0.6)
		return
	var dealt := dmg * (3.0 if head else 1.0)
	hp -= dealt
	Blood.wound(self, pos, dir, [get_rid()], 1.4 if head else 1.0)
	var killed := hp <= 0.0
	Events.bullet_hit_npc.emit(self, head, killed)
	if killed:
		_die(dir)
		return
	_wounded = true
	vocal("scream", 2.0)
	if armed:
		_enter_combat(_get_player().global_position, "")
	elif state in [State.SURRENDER, State.TIED]:
		pass
	else:
		_threat(_get_player().global_position, true)

func _die(dir: Vector3) -> void:
	var was_calm_guard := role == "guard" and not Game.alarm_on
	_set_state(State.DOWN)
	_stop()
	add_to_group("body")
	Sfx.play_at("body_fall", global_position, 0.0)
	vocal("gasp", 2.0)
	_speech_t = 0.0
	match role:
		"guard":
			Game.guards_down += 1
		"cop", "swat":
			Game.cops_down += 1
		_:
			Game.civilians_down += 1
	# fall away from the shot
	if body and dir != Vector3.ZERO:
		var away := Vector3(dir.x, 0, dir.z).normalized()
		if away.length() > 0.1:
			body.rotation.y = atan2(-away.x, -away.z)
	# lying collision shape so the body can still be searched / answered
	collision_layer = MatLib.L_INTERACT
	collision_mask = MatLib.L_WORLD
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.7
	_col.shape = cap
	_col.rotation = Vector3(PI / 2, body.rotation.y if body else 0.0, 0)
	_col.position = (Basis(Vector3.UP, body.rotation.y if body else 0.0) * Vector3(0, 0.3, -0.8))
	Blood.pool(self, global_position + (Basis(Vector3.UP, body.rotation.y if body else 0.0) * Vector3(0, 0, -0.9)), 2.0 if armed else 1.7)
	Events.npc_down.emit(self)
	if was_calm_guard and not pager_answered:
		pager_t = PAGER_TIME
		_set_icon("PAGER", Color(1, 0.8, 0.2))
		Events.hint.emit("Guard down - his pager is going off! Answer it [hold E] before dispatch gets suspicious.")

# interaction: tie up, demand keycard / vault code, answer pager
func _action() -> String:
	if state == State.DOWN:
		return "pager" if pager_t > 0.0 else ""
	if state == State.SURRENDER or state == State.TIED:
		if role == "manager" and not Game.has_flag(&"keycard"):
			return "keycard"
		if role == "manager" and not Game.has_flag(&"vault_code"):
			return "code"
		if state == State.SURRENDER and Game.zip_ties > 0:
			return "tie"
	return ""

func get_prompt(_p: Node) -> String:
	match _action():
		"pager": return "Answer the pager (%ds)" % int(ceil(pager_t))
		"keycard": return "Take the manager's keycard"
		"code": return "Make him tell you the vault code"
		"tie": return "Zip-tie %s (%d left)" % [npc_name, Game.zip_ties]
	return ""

func get_hold_time(_p: Node) -> float:
	match _action():
		"pager": return 2.5
		"tie": return 1.2
	return 0.0

func interact(_p: Node) -> void:
	match _action():
		"pager":
			pager_t = -1.0
			pager_answered = true
			_set_icon("", Color.WHITE)
			Events.hint.emit("\"...Yeah, all clear here. False alarm.\"  Dispatch bought it.")
			Sfx.play_ui("objective_done", -4.0)
		"keycard":
			say("Here! It's the card for the vault gate!")
			vocal("plead")
			Sfx.play_ui("key_pickup")
			Game.set_flag(&"keycard")
			Events.hint.emit("Got the manager's keycard")
		"code":
			say("It's 4-7-1-9! Please, the time lock is off, just go!")
			vocal("plead")
			Sfx.play_ui("key_pickup")
			Game.set_flag(&"vault_code")
			Events.hint.emit("Vault code: 4719. The vault can be opened quietly now.")
		"tie":
			Game.zip_ties -= 1
			_set_state(State.TIED)
			_stop()
			Sfx.play_ui("bag_zip", -4.0)
			say("Ow! Okay, okay...", 1.6)

# ------------------------------------------------------------ main loop ---
func _physics_process(delta: float) -> void:
	_state_t += delta
	_speech_t -= delta
	var a: float = clamp(_speech_t, 0.0, 0.4) / 0.4
	_speech.modulate.a = a
	_speech.outline_modulate.a = a * 0.8
	if state == State.ESCAPED:
		return
	if state == State.DOWN:
		_tick_pager(delta)
		if body:
			body.animate(delta, 0.0)
		return
	_perc_t -= delta
	if _perc_t <= 0.0:
		_perc_t = 0.2
		_perceive()
	_think(delta)
	_repath_t -= delta
	if _wounded:
		_bleed_t -= delta
		if _bleed_t <= 0.0:
			_bleed_t = 1.4
			Blood.drip(self, global_position)
	# movement along path
	var hv := Vector3.ZERO
	if _moving() and state not in [State.TIED, State.SURRENDER, State.COWER]:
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
			if not (state == State.COMBAT and _sees_player):
				_face_dir = to.normalized()
		# stuck detection
		_stuck_t += delta
		if _stuck_t > 1.0:
			if global_position.distance_to(_last_pos) < 0.25:
				var opened := false
				for d in get_tree().get_nodes_in_group("door"):
					if not d.is_open and d.global_position.distance_to(global_position) < 2.4:
						d.open_for_npc()
						opened = true
				if not opened:
					_path_i += 1
			_last_pos = global_position
			_stuck_t = 0.0
	velocity.x = hv.x
	velocity.z = hv.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - 12.0 * delta
	move_and_slide()
	if body:
		var want := atan2(_face_dir.x, _face_dir.z)
		body.rotation.y = lerp_angle(body.rotation.y, want, clamp(delta * 8.0, 0, 1))
		_update_head_look()
		body.animate(delta, hv.length())

func _tick_pager(delta: float) -> void:
	if pager_t <= 0.0:
		return
	pager_t -= delta
	_pager_beep -= delta
	if _pager_beep <= 0.0:
		_pager_beep = 1.0
		Sfx.play_at("ui_click", global_position + Vector3.UP * 0.4, 0.0, 0.0)
	if pager_t <= 0.0:
		pager_t = -1.0
		_set_icon("", Color.WHITE)
		if not Game.alarm_on:
			Game.raise_alarm("Nobody answered %s's pager" % npc_name)

func _update_head_look() -> void:
	var p := _get_player()
	body.look_yaw = 0.0
	if p == null or state in [State.COWER, State.TIED, State.COMBAT]:
		return
	if global_position.distance_to(p.global_position) < 6.0 or state in [State.SURRENDER, State.ALERT] or suspicion > 0.05:
		var to := p.global_position - global_position
		var ang := wrapf(atan2(to.x, to.z) - body.rotation.y, -PI, PI)
		body.look_yaw = clamp(ang, -1.2, 1.2)

func _perceive() -> void:
	var p := _get_player()
	if p == null:
		return
	if armed:
		_perceive_guard(p)
		return
	if Game.phase == Game.Phase.HEIST and is_calm() and p.masked and _can_see_player():
		_threat(p.global_position, true)
		return
	if is_calm():
		for b in get_tree().get_nodes_in_group("body"):
			if _can_see_point(b.global_position + Vector3.UP * 0.4, 12.0):
				say("Oh my God! Is he... dead?!")
				_threat(b.global_position, true)
				return
	if role in ["teller", "manager"] and not _greeted and Game.phase == Game.Phase.CASING and is_calm():
		if global_position.distance_to(p.global_position) < 4.5 and _can_see_player():
			_greeted = true
			say("Good evening. I can help whoever's next." if role == "teller" else "Welcome to Harborline. Can I help you?")

func _perceive_guard(p: Player) -> void:
	if state == State.COMBAT:
		return
	if not is_calm():
		return
	var sees := _can_see_player()
	var hostile := p.masked or p.interactor.is_holding_heavy()
	if sees and hostile:
		var d := global_position.distance_to(p.global_position)
		var rate := 1.7 if d < 6.0 else (1.0 if d < 12.0 else 0.55)
		if p.is_crouching():
			rate *= 0.6
		suspicion += rate * 0.2
		_alert_src = p.global_position
		if suspicion >= 1.0:
			suspicion = 1.0
			_enter_combat(p.global_position, "HEY! FREEZE!")
			return
		_set_icon("?", Color(1, 1.0 - suspicion * 0.8, 0.2))
		if state != State.ALERT and state != State.INVESTIGATE:
			_set_state(State.ALERT)
			_stop()
			say("Hey... you there?", 1.5)
		return
	if sees and not p.masked and level.has_method("is_restricted") and level.is_restricted(p.global_position):
		if not _staff_warned:
			_staff_warned = true
			say("Sir, staff only back here. Please return to the lobby.")
	# bodies and tied hostages are a dead giveaway
	for b in get_tree().get_nodes_in_group("body"):
		if _can_see_point(b.global_position + Vector3.UP * 0.4, 14.0):
			_enter_combat(b.global_position, "Man down! We've got a situation!")
			return
	for n in get_tree().get_nodes_in_group("npc"):
		if n != self and n.state == State.TIED and _can_see_point(n.global_position + Vector3.UP * 0.6, 12.0):
			_enter_combat(n.global_position, "What the...? Hostages!")
			return
	if not sees:
		suspicion = max(0.0, suspicion - 0.2 * 0.25)
		if state == State.ALERT and suspicion <= 0.0:
			_back_to_routine()
		elif state == State.ALERT:
			_set_icon("?", Color(1, 1.0 - suspicion * 0.8, 0.2))

func _think(delta: float) -> void:
	match state:
		State.IDLE:
			_pose(NPCBody.Pose.IDLE)
			_idle_behaviour(delta)
		State.WANDER:
			_pose(NPCBody.Pose.WALK if _moving() else NPCBody.Pose.LOOK_SHELF)
		State.PATROL:
			_pose(NPCBody.Pose.WALK if _moving() else NPCBody.Pose.IDLE)
			if not _moving():
				_wait -= delta
				if _wait <= 0.0:
					_wait = _rng.randf_range(2.5, 5.0)
					_patrol_i = (_patrol_i + 1) % browse_points.size()
					go_to(browse_points[_patrol_i])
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
				var to := _alert_src - global_position
				to.y = 0
				if to.length() > 0.1:
					_face_dir = to.normalized()
				if _state_t > 7.0:
					say("Weird.")
					suspicion = 0.0
					_back_to_routine()
		State.ALERT:
			_pose(NPCBody.Pose.IDLE)
			var to := _alert_src - global_position
			to.y = 0
			if to.length() > 0.1:
				_face_dir = to.normalized()
			if not armed and _state_t > 3.0:
				_back_to_routine()
		State.FLEE:
			_pose(NPCBody.Pose.RUN)
			if not _moving():
				_escape()
		State.ALARM_RUN:
			_pose(NPCBody.Pose.RUN if _moving() else NPCBody.Pose.PRESS)
			if not _moving():
				_press_t += delta
				if _press_t > 1.1:
					var btn := _nearest_alarm_button()
					if btn and not Game.alarm_on:
						btn.press("%s hit the silent alarm" % npc_name)
						say("Police are on their way!")
					_cower()
		State.COWER:
			_pose(NPCBody.Pose.COWER)
		State.SURRENDER:
			_pose(NPCBody.Pose.HANDS_UP)
			_surrender_logic(delta)
		State.TIED:
			_pose(NPCBody.Pose.TIED)
		State.COMBAT:
			_combat(delta)

func _nearest_alarm_button() -> Node:
	var best: Node = null
	var bd := 1e9
	for b in get_tree().get_nodes_in_group("panic_button"):
		var d: float = b.global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = b
	return best if bd < 3.0 else null

func _pose(p: NPCBody.Pose) -> void:
	if body and body.pose != p:
		body.set_pose(p)

func _idle_behaviour(delta: float) -> void:
	_wait -= delta
	if face_home != Vector3.ZERO and not _moving():
		_face_dir = face_home
	if role in ["teller", "guard"] or browse_points.is_empty():
		return
	if _wait <= 0.0:
		_set_state(State.WANDER)
		var target := browse_points[_rng.randi() % browse_points.size()]
		go_to(target, false, _on_browse_arrived)

func _on_browse_arrived() -> void:
	_face_dir = Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)).normalized()
	_wait = _rng.randf_range(3.0, 7.0)
	if _rng.randf() < 0.3:
		say(CHATTER[_rng.randi() % CHATTER.size()], 2.2)
	get_tree().create_timer(_wait).timeout.connect(func():
		if state == State.WANDER:
			_set_state(State.IDLE)
			_wait = 0.0)

func _back_to_routine() -> void:
	if role == "guard" and browse_points.size() > 1:
		_set_state(State.PATROL)
		_wait = 0.0
	elif role == "janitor":
		_set_state(State.WORK)
	elif home != "" and level.wp.has(home):
		_set_state(State.WANDER)
		go_to(home, false, func():
			if state == State.WANDER:
				_set_state(State.IDLE))
	else:
		_set_state(State.IDLE)
		_wait = 1.0

func _surrender_logic(_delta: float) -> void:
	# Untied hostages may try something if left alone. Zip-tie them!
	var p := _get_player()
	if p == null:
		return
	var far := global_position.distance_to(p.global_position) > 9.0
	if not far:
		_state_t = min(_state_t, 5.0)
		return
	if personality == "runner" and _state_t > 20.0:
		intimidation = 0.0
		say("Now's my chance...")
		_flee()
	elif personality == "brave" and alarm_wp != "" and _state_t > 25.0 and not Game.alarm_on:
		intimidation = 0.0
		_start_alarm_run()

func _escape() -> void:
	_set_state(State.ESCAPED)
	visible = false
	collision_layer = 0
	remove_from_group("interactable")
	if Game.phase == Game.Phase.HEIST:
		Game.raise_alarm("%s escaped and called 911" % npc_name)
