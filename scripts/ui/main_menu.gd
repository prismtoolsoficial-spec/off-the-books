extends Control
## Title screen.

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.035, 0.04, 0.05)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# subtle green accent bar
	var bar := ColorRect.new()
	bar.color = UIStyle.ACCENT
	bar.position = Vector2(96, 150)
	bar.size = Vector2(6, 150)
	add_child(bar)
	var v := VBoxContainer.new()
	v.position = Vector2(124, 140)
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	v.add_child(UIStyle.label("OFF THE BOOKS", 84))
	v.add_child(UIStyle.label("A co-op heist prototype  ·  Mission 1: The Pelican Mart Job", 22, UIStyle.MUTED))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 40)
	v.add_child(spacer)
	var play := UIStyle.button("PLAY", _play)
	v.add_child(play)
	var help := UIStyle.controls_grid(16)
	help.visible = false
	v.add_child(UIStyle.button("CONTROLS", func(): help.visible = not help.visible))
	v.add_child(UIStyle.button("QUIT", func(): get_tree().quit()))
	v.add_child(help)
	var brief := UIStyle.label("It's 11:48 PM on a Tuesday. Pelican Mart, corner of 5th and Alder.\nWalk in like a customer. Learn the layout. Then put the mask on.\nThe register, the manager's safe, the van out front. Don't let anyone hit the alarm.", 17, UIStyle.MUTED)
	brief.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	brief.position = Vector2(124, -150)
	add_child(brief)
	var ver := UIStyle.label("Prototype build 0.1  ·  Godot 4.4", 13, Color(0.4, 0.42, 0.44))
	ver.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.position = Vector2(-280, -36)
	add_child(ver)
	play.grab_focus()
	if Game.autotest or "--shots" in OS.get_cmdline_user_args() or "--direct" in OS.get_cmdline_user_args():
		_play.call_deferred()

func _play() -> void:
	get_tree().change_scene_to_file("res://scenes/main/main.tscn")
