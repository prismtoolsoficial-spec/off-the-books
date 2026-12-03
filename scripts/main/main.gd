extends Node3D
## Game scene root: assembles level, player, NPCs, mission, UI and audio.
## Everything is built at runtime from modular scripts (see scripts/).

const PauseMenu := preload("res://scripts/ui/pause_menu.gd")
const EndScreen := preload("res://scripts/ui/end_screen.gd")
const AutoTest := preload("res://scripts/tests/autotest.gd")

const NPC_DEFS := [
	{"name": "Raymond", "role": "clerk", "pers": "brave", "voice": "m", "home": "clerk", "browse": [],
		"skin": Color(0.55, 0.38, 0.27), "shirt": Color(0.12, 0.35, 0.22), "pants": Color(0.13, 0.13, 0.15), "hair": Color(0.08, 0.06, 0.05), "hat": true},
	{"name": "Denise", "role": "customer", "pers": "runner", "voice": "f", "home": "f_1_1", "browse": ["f_0_1", "f_1_1", "f_0_0", "f_1_0", "f_1_2", "f_0_2"],
		"skin": Color(0.92, 0.75, 0.62), "shirt": Color(0.6, 0.15, 0.2), "pants": Color(0.2, 0.25, 0.4), "hair": Color(0.55, 0.35, 0.15)},
	{"name": "Marcus", "role": "customer", "pers": "freezer", "voice": "m", "home": "coffee", "browse": ["f_2_1", "f_2_0", "f_3_1", "coffee", "f_4_1", "f_3_0"],
		"skin": Color(0.36, 0.24, 0.17), "shirt": Color(0.75, 0.7, 0.6), "pants": Color(0.25, 0.22, 0.18), "hair": Color(0.05, 0.05, 0.05)},
	{"name": "Walt", "role": "customer", "pers": "curious", "voice": "m", "home": "f_0_2", "browse": ["f_0_2", "f_2_2", "f_3_2", "f_0_1", "f_2_1"],
		"skin": Color(0.9, 0.72, 0.6), "shirt": Color(0.3, 0.35, 0.3), "pants": Color(0.4, 0.36, 0.3), "hair": Color(0.8, 0.8, 0.78), "scale": 0.95},
	{"name": "Tina", "role": "stocker", "pers": "curious", "voice": "f", "home": "st_mid", "browse": ["st_west", "st_mid", "st_east"],
		"skin": Color(0.78, 0.58, 0.42), "shirt": Color(0.85, 0.85, 0.82), "pants": Color(0.15, 0.15, 0.2), "hair": Color(0.2, 0.12, 0.06), "apron": true},
	{"name": "Kev", "role": "smoker", "pers": "runner", "voice": "m", "home": "smoke", "browse": [],
		"skin": Color(0.85, 0.65, 0.5), "shirt": Color(0.15, 0.2, 0.28), "pants": Color(0.3, 0.3, 0.32), "hair": Color(0.3, 0.2, 0.1)},
]

var level: StoreBuilder
var player: Player
var hud: HUD
var mission: Mission
var pause_menu
var end_screen
var _alarm_snd: AudioStreamPlayer3D
var _siren: AudioStreamPlayer3D
var _police_lights: Array[OmniLight3D] = []
var _ended := false
var env: Environment
var moon: DirectionalLight3D

func _ready() -> void:
	Game.reset()
	_setup_environment()
	level = StoreBuilder.new()
	level.name = "Level"
	add_child(level)
	level.build()
	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.global_position = Vector3(-2.0, 0.05, 12.5)
	player.rotation.y = deg_to_rad(-10)
	_spawn_npcs()
	hud = HUD.new()
	add_child(hud)
	hud.player = player
	mission = Mission.new()
	add_child(mission)
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	pause_menu.restart_requested.connect(_restart)
	pause_menu.quit_to_menu.connect(_to_menu)
	end_screen = EndScreen.new()
	add_child(end_screen)
	end_screen.restart_requested.connect(_restart)
	end_screen.quit_to_menu.connect(_to_menu)
	_setup_audio()
	Events.alarm_raised.connect(_on_alarm)
	Events.mission_finished.connect(_on_finished)
	mission.start(player)
	apply_quality(Game.quality)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.toast("Pelican Mart. 11:48 PM. Case the place, then mask up.")
	if Game.autotest or Game.shots_dir != "":
		var t := AutoTest.new()
		add_child(t)

func _setup_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.02, 0.03, 0.07)
	sm.sky_horizon_color = Color(0.12, 0.1, 0.12)
	sm.ground_bottom_color = Color(0.02, 0.02, 0.02)
	sm.ground_horizon_color = Color(0.1, 0.09, 0.1)
	sm.sun_angle_max = 5.0
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.ssao_enabled = true
	env.ssao_radius = 0.9
	env.ssao_intensity = 1.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.08, 0.09, 0.12)
	env.fog_density = 0.006
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 0.95
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	moon = DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.65, 0.9)
	moon.light_energy = 0.25
	moon.rotation_degrees = Vector3(-50, -35, 0)
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 40.0
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(moon)

func _spawn_npcs() -> void:
	for d in NPC_DEFS:
		var n := NPC.new()
		n.npc_name = d.name
		n.role = d.role
		n.personality = d.pers
		n.voice = d.voice
		n.home = d.home
		var bp: Array[String] = []
		for b in d.browse:
			bp.append(b)
		n.browse_points = bp
		n.level = level
		n.name = "NPC_" + d.name
		add_child(n)
		n.global_position = level.wp_pos[d.home] + Vector3(0, 0.05, 0)
		var b := NPCBody.new()
		b.skin = d.skin
		b.shirt = d.shirt
		b.pants = d.pants
		b.hair = d.hair
		b.hat = d.get("hat", false)
		b.apron = d.get("apron", false)
		b.height_scale = d.get("scale", 1.0)
		b.kneel_on_surrender = d.role != "clerk"
		n.setup_body(b)

func _setup_audio() -> void:
	var amb_anchor := Node3D.new()
	amb_anchor.position = Vector3(0, 2.5, 0)
	add_child(amb_anchor)
	Sfx.make_loop("ambient_store", amb_anchor, -6.0, 8.0)
	var spk := Node3D.new()
	spk.position = Vector3(-3, 3.1, -1)
	add_child(spk)
	Sfx.make_loop("muzak_loop", spk, -14.0, 5.0)
	var spk2 := Node3D.new()
	spk2.position = Vector3(4, 3.1, 2)
	add_child(spk2)
	Sfx.make_loop("muzak_loop", spk2, -16.0, 4.0)
	Sfx.make_loop_2d("ambient_street", self, -20.0)

func _on_alarm(_reason: String) -> void:
	var a := Node3D.new()
	a.position = Vector3(0, 3.0, 0)
	add_child(a)
	_alarm_snd = Sfx.make_loop("alarm_loop", a, -8.0, 7.0)

func _process(_delta: float) -> void:
	if Game.alarm_on and Game.police_timer < 45.0 and _siren == null and not _ended:
		var s := Node3D.new()
		s.position = Vector3(-25, 1.5, 24)
		add_child(s)
		_siren = Sfx.make_loop("siren_loop", s, 6.0, 14.0)
		for i in 2:
			var l := OmniLight3D.new()
			l.light_color = Color(1, 0.1, 0.1) if i == 0 else Color(0.1, 0.25, 1)
			l.omni_range = 16.0
			l.light_energy = 0.0
			l.position = Vector3(-14 + i * 4, 2.0, 22)
			add_child(l)
			_police_lights.append(l)
	if _siren:
		# siren approaches as the timer runs out
		var k: float = clamp(1.0 - Game.police_timer / 45.0, 0.0, 1.0)
		_siren.get_parent().position.x = lerp(-60.0, -12.0, k)
		var t := Time.get_ticks_msec() / 1000.0
		for i in _police_lights.size():
			_police_lights[i].light_energy = (3.0 * k) * (1.0 if int(t * 4.0 + i) % 2 == 0 else 0.0)

func _unhandled_input(event: InputEvent) -> void:
	if _ended:
		return
	if event.is_action_pressed("pause"):
		if pause_menu.is_open():
			pause_menu.resume()
		else:
			pause_menu.open()
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not pause_menu.is_open():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_finished(success: bool) -> void:
	if _ended:
		return
	_ended = true
	player.input_enabled = false
	if success:
		Sfx.play_at("van_start", player.global_position, 0.0, 0.0)
	await get_tree().create_timer(1.2).timeout
	end_screen.show_result(success)

## "low" trades SSAO, glow, MSAA and some resolution (FSR upscaling) for speed.
func apply_quality(q: String) -> void:
	Game.quality = q
	var low := q == "low"
	env.ssao_enabled = not low
	env.glow_enabled = not low
	moon.shadow_enabled = not low
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_DISABLED if low else Viewport.MSAA_2X
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if low else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = 0.77 if low else 1.0
	RenderingServer.directional_shadow_atlas_set_size(1024 if low else 2048, true)

func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
