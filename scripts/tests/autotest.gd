extends Node
## Automated smoke test + screenshot tool. Not used in normal play.
##   godot --path . -- --autotest          -> plays the mission headlessly, prints PASS/FAIL
##   godot --path . -- --shots=<dir>       -> renders reference screenshots

var main: Node
var results: Array[String] = []
var failed := 0

func _ready() -> void:
	main = get_parent()
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shots := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.substr(8)
	if shots != "":
		_shots(shots)
	else:
		_run()

func check(name: String, cond: bool) -> void:
	results.append(("PASS  " if cond else "FAIL  ") + name)
	if not cond:
		failed += 1
	print(results[-1])

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func npc(n: String) -> NPC:
	return main.get_node("NPC_" + n)

func _run() -> void:
	await wait(1.0)
	var p: Player = main.player
	check("player spawned", p != null and p.is_inside_tree())
	check("6 NPCs spawned", get_tree().get_nodes_in_group("npc").size() == 6)
	check("waypoint graph built", main.level.wp.size() > 30)
	check("mission starts at step 0", main.mission.index == 0)
	# movement via simulated input
	var start := p.global_position
	Input.action_press("move_forward")
	await wait(1.0)
	Input.action_release("move_forward")
	check("player moves with W (moved %.2fm)" % start.distance_to(p.global_position), start.distance_to(p.global_position) > 2.0)
	check("player stays on the ground", p.global_position.y > -0.2 and p.global_position.y < 0.5)
	Input.action_press("jump")
	await wait(0.15)
	Input.action_release("jump")
	check("jump lifts player", p.global_position.y > 0.2)
	await wait(1.0)
	# NPCs move around while casing
	var w := npc("Denise")
	var wp0 := w.global_position
	await wait(4.0)
	check("customer NPC wanders (state %s)" % NPC.State.keys()[w.state], wp0.distance_to(w.global_position) > 0.3 or w.state == NPC.State.WANDER)
	# enter store
	p.global_position = Vector3(1.6, 0.05, 3.5)
	p.rotation.y = deg_to_rad(-90)
	await wait(0.8)
	check("objective advances after entering store", main.mission.index >= 1)
	# interaction ray: look at front door from inside
	p.global_position = Vector3(-0.5, 0.05, 4.6)
	p.rotation.y = PI
	p._pitch = deg_to_rad(-5)
	await wait(0.3)
	check("interaction prompt on door ('%s')" % p.interactor.prompt, "door" in p.interactor.prompt)
	var door: Door = p.interactor.target
	if door:
		door.interact(p)
		await wait(0.8)
		check("door opens", door.is_open and abs(door.rotation.y) > 1.0)
		door.interact(p)
		await wait(0.8)
		check("door closes", not door.is_open and abs(door.rotation.y) < 0.1)
	# pickup / throw
	var prop: Prop = null
	for b in get_tree().get_nodes_in_group("prop"):
		if b.display_name == "shopping basket":
			prop = b
	if prop:
		p.rotation.y = 0.0  # face into the store so the throw has room
		p.interactor.grab(prop)
		await wait(0.5)
		check("holding physics prop", p.interactor.is_holding())
		check("held prop follows camera", prop.global_position.distance_to(p.camera.global_position) < 2.0)
		p.interactor.throw()
		await wait(0.1)
		check("prop thrown with velocity", prop.linear_velocity.length() > 3.0)
	# mask up -> heist
	p.global_position = Vector3(2.6, 0.05, 2.4)
	p.rotation.y = deg_to_rad(-90)
	p._pitch = 0.0
	p.put_on_mask()
	await wait(0.6)
	check("heist phase after mask", Game.phase == Game.Phase.HEIST)
	check("weapon drawn", p.weapon.drawn)
	var clerk := npc("Raymond")
	check("clerk reacts to masked player (state %s)" % NPC.State.keys()[clerk.state], not clerk.is_calm())
	clerk.on_aimed_at(p, 2.0)
	await wait(0.3)
	check("clerk surrenders when aimed at", clerk.is_surrendered())
	check("no alarm yet", not Game.alarm_on)
	var reg = get_tree().get_first_node_in_group("register")
	check("register is instant with cooperating clerk", reg.get_hold_time(p) == 0.0)
	reg.interact(p)
	await wait(0.6)
	check("register looted", Game.has_flag(&"register_looted") and Game.loot_carried >= 640)
	check("clerk offers key", clerk.get_prompt(p) != "")
	clerk.interact(p)
	await wait(0.6)
	check("has office key", Game.has_flag(&"has_key"))
	check("objective at safe step (index %d)" % main.mission.index, main.mission.index == 4)
	# shooting: break a front window from inside
	p.global_position = Vector3(-4.5, 0.05, 3.5)
	p.rotation.y = PI
	p._pitch = deg_to_rad(5)
	p.head.rotation.x = p._pitch
	await wait(0.2)
	var shots0 := Game.shots_fired
	p.weapon._cd = 0.0
	p.weapon.fire()
	await wait(0.3)
	check("gun fires", Game.shots_fired == shots0 + 1 and p.weapon.ammo == 11)
	var broken := 0
	for g in get_tree().get_nodes_in_group("glass"):
		if g.broken:
			broken += 1
	check("bullet shatters a window", broken >= 1)
	check("gunshot panics customers", not npc("Denise").is_calm() and not npc("Marcus").is_calm())
	# NPC hit -> non-graphic knock-down
	npc("Walt").on_bullet_hit(Vector3.ZERO, Vector3.FORWARD)
	await wait(0.8)
	check("hit NPC goes down", npc("Walt").state == NPC.State.DOWN and Game.civilians_down == 1)
	# safe
	var safe: Node = null
	for n in get_tree().get_nodes_in_group("interactable"):
		if n.get_script() == preload("res://scripts/interactions/safe.gd"):
			safe = n
	check("safe found", safe != null)
	check("safe requires hold", safe.get_hold_time(p) > 0.0)
	safe.interact(p)
	await wait(1.0)
	check("safe open", Game.has_flag(&"safe_open"))
	var bags := get_tree().get_nodes_in_group("loot_bag")
	check("2 cash bags spawned", bags.size() == 2)
	# deliver bags to the van
	var van: Node3D = main.level.get_node("GetawayVan")
	for i in bags.size():
		bags[i].global_position = van.to_global(Vector3(-0.8 - i * 0.7, 1.4, 0))
		bags[i].linear_velocity = Vector3.ZERO
		await wait(0.4)
	await wait(1.0)
	check("bags secured in van (%d)" % Game.bags_secured, Game.bags_secured == 2)
	await wait(0.5)
	check("objective at escape step", main.mission.index == 6)
	# escape
	var vdoor: Node = null
	for n in get_tree().get_nodes_in_group("interactable"):
		if n.get_script() == preload("res://scripts/interactions/van_door.gd"):
			vdoor = n
	vdoor.interact(p)
	await wait(2.0)
	check("mission complete", main._ended and Game.final_take() > 0)
	print("Final take: $%d  secured $%d  civilians down %d" % [Game.final_take(), Game.loot_secured, Game.civilians_down])
	print("AUTOTEST %s  (%d/%d passed)" % ["PASS" if failed == 0 else "FAIL", results.size() - failed, results.size()])
	get_tree().quit(0 if failed == 0 else 1)

# ------------------------------------------------------------ screenshots --
func _snap(dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir.path_join(name + ".png"))
	print("shot ", name)

func _view(p: Player, pos: Vector3, yaw: float, pitch: float) -> void:
	p.global_position = pos
	p.rotation.y = deg_to_rad(yaw)
	p._pitch = deg_to_rad(pitch)
	p.head.rotation.x = p._pitch

func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var p: Player = main.player
	p.input_enabled = false
	await wait(1.5)
	var views := [
		["01_exterior", Vector3(1.5, 0.05, 17.5), 8.0, 2.0],
		["02_entrance", Vector3(0.3, 0.05, 5.0), 10.0, -4.0],
		["03_counter", Vector3(0.6, 0.05, 3.6), -62.0, -6.0],
		["04_aisle", Vector3(-4.4, 0.05, 3.6), 0.0, -6.0],
		["05_fridges", Vector3(-2.0, 0.05, -1.5), 35.0, -2.0],
		["06_storage", Vector3(1.0, 0.05, -6.5), 80.0, -8.0],
		["07_office", Vector3(4.6, 0.05, -5.6), -25.0, -14.0],
	]
	for v in views:
		_view(p, v[1], v[2], v[3])
		await wait(1.2)
		await _snap(dir, v[0])
	# heist moment: masked, gun drawn, clerk with hands up
	_view(p, Vector3(2.4, 0.05, 2.2), -84.0, -4.0)
	p.put_on_mask()
	await wait(0.4)
	npc("Raymond").on_aimed_at(p, 2.0)
	await wait(2.0)
	await _snap(dir, "08_heist_clerk")
	_view(p, Vector3(-2.0, 0.05, 4.2), 10.0, -12.0)
	await wait(2.0)
	await _snap(dir, "09_heist_floor")
	get_tree().quit()
