extends CanvasLayer
## Escape menu. Pauses the tree and releases the mouse.

var _root: Control
var _controls: Control
signal restart_requested
signal quit_to_menu

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.6)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(c)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIStyle.panel(8))
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UIStyle.label("PAUSED", 34))
	v.add_child(UIStyle.button("Resume", resume))
	v.add_child(UIStyle.button("Controls", func(): _controls.visible = not _controls.visible))
	v.add_child(UIStyle.button("Restart mission", func():
		resume()
		restart_requested.emit()))
	v.add_child(UIStyle.button("Main menu", func():
		resume()
		quit_to_menu.emit()))
	v.add_child(UIStyle.button("Quit to desktop", func(): get_tree().quit()))
	var qb := UIStyle.button("Graphics: " + Game.quality.to_upper(), func(): pass)
	qb.pressed.connect(func():
		var nq := "low" if Game.quality == "high" else "high"
		var sc := get_tree().current_scene
		if sc.has_method("apply_quality"):
			sc.apply_quality(nq)
		qb.text = "Graphics: " + nq.to_upper())
	v.add_child(qb)
	var sens := HBoxContainer.new()
	sens.add_child(UIStyle.label("Mouse sensitivity ", 15, UIStyle.MUTED))
	var sl := HSlider.new()
	sl.min_value = 0.0008
	sl.max_value = 0.006
	sl.step = 0.0001
	sl.value = Game.mouse_sensitivity
	sl.custom_minimum_size = Vector2(140, 20)
	sl.value_changed.connect(func(val): Game.mouse_sensitivity = val)
	sens.add_child(sl)
	v.add_child(sens)
	_controls = UIStyle.controls_grid(15)
	_controls.visible = false
	v.add_child(_controls)
	_root.visible = false

func is_open() -> bool:
	return _root.visible

func open() -> void:
	_root.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func resume() -> void:
	_root.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
