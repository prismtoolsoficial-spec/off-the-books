extends CanvasLayer
## Mission complete / busted summary screen.

signal restart_requested
signal quit_to_menu

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS

func show_result(success: bool) -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.025, 0.03, 0.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	create_tween().tween_property(bg, "color:a", 0.92, 1.0)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_child(v)
	v.modulate.a = 0.0
	create_tween().tween_property(v, "modulate:a", 1.0, 1.2).set_delay(0.4)
	var title := UIStyle.label("CLEAN GETAWAY" if success else "BUSTED", 64, UIStyle.ACCENT if success else UIStyle.DANGER)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sub := "The Pelican Mart Job - complete" if success else "The police arrived before you got out."
	var sl := UIStyle.label(sub, 20, UIStyle.MUTED)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sl)
	v.add_child(HSeparator.new())
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 40)
	v.add_child(g)
	var t := int(Game.mission_time)
	var rows := [
		["Loot secured", "$%d" % Game.loot_secured],
		["Cash bags", "%d / 2" % Game.bags_secured],
		["Civilians down", "%d  (-$%d)" % [Game.civilians_down, Game.civilians_down * Game.CIVILIAN_PENALTY]],
		["Alarm raised", "Yes" if Game.alarm_on else "No"],
		["Shots fired", str(Game.shots_fired)],
		["Time", "%d:%02d" % [t / 60, t % 60]],
	]
	if success:
		rows.append(["YOUR CUT", "$%d" % Game.final_take()])
	for r in rows:
		g.add_child(UIStyle.label(r[0], 20, UIStyle.MUTED))
		g.add_child(UIStyle.label(r[1], 20, UIStyle.TEXT))
	if success:
		var grade := _grade()
		var gl := UIStyle.label("Rating: " + grade, 26, UIStyle.ACCENT)
		gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(gl)
	v.add_child(HSeparator.new())
	var b := HBoxContainer.new()
	b.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_theme_constant_override("separation", 16)
	v.add_child(b)
	b.add_child(UIStyle.button("Play again", func(): restart_requested.emit(), 220))
	b.add_child(UIStyle.button("Main menu", func(): quit_to_menu.emit(), 220))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.play_ui("mission_complete" if success else "mission_fail")

func _grade() -> String:
	var take := Game.final_take()
	if Game.civilians_down == 0 and not Game.alarm_on and Game.bags_secured >= 2:
		return "PROFESSIONAL"
	if take >= 3500:
		return "SOLID"
	if take >= 1000:
		return "SLOPPY"
	return "AMATEUR HOUR"
