class_name HUD
extends CanvasLayer
## In-game HUD: objective, loot, police timer, crosshair, contextual prompt,
## hold progress, ammo, toasts, controls help and the mask vignette.

var player: Player
var _obj_title: Label
var _obj_detail: Label
var _loot: Label
var _phase: Label
var _alarm_panel: PanelContainer
var _alarm_label: Label
var _prompt_panel: PanelContainer
var _prompt: Label
var _hold_bar: ProgressBar
var _ammo: Label
var _toasts: VBoxContainer
var _help: PanelContainer
var _mask: ColorRect
var _crosshair: Control
var _flash: ColorRect
var _help_timer := 14.0
var _mask_strength := 0.0
var _fps: Label

const VIGNETTE := """
shader_type canvas_item;
uniform float strength = 0.0;
void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	uv.x *= 1.6;
	// two eye holes of a balaclava-style mask
	float l = length((uv - vec2(-0.5, 0.0)) * vec2(0.9, 1.3));
	float r = length((uv - vec2(0.5, 0.0)) * vec2(0.9, 1.3));
	float hole = min(l, r);
	float a = smoothstep(0.85, 1.35, hole) * 0.9 * strength;
	float v = smoothstep(0.9, 1.9, length(UV * 2.0 - 1.0)) * 0.6;
	COLOR = vec4(0.0, 0.0, 0.0, max(a, v));
}
"""

func _ready() -> void:
	layer = 5
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# mask vignette
	_mask = ColorRect.new()
	_mask.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = VIGNETTE
	sm.shader = sh
	_mask.material = sm
	root.add_child(_mask)
	# alarm flash
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(0.9, 0.1, 0.05, 0.0)
	root.add_child(_flash)
	# objective (top-left)
	var op := PanelContainer.new()
	op.add_theme_stylebox_override("panel", UIStyle.panel())
	op.position = Vector2(24, 24)
	op.custom_minimum_size = Vector2(430, 0)
	root.add_child(op)
	var ov := VBoxContainer.new()
	op.add_child(ov)
	ov.add_child(UIStyle.label("OBJECTIVE", 13, UIStyle.ACCENT))
	_obj_title = UIStyle.label("", 22)
	ov.add_child(_obj_title)
	_obj_detail = UIStyle.label("", 15, UIStyle.MUTED)
	_obj_detail.autowrap_mode = TextServer.AUTOWRAP_WORD
	_obj_detail.custom_minimum_size = Vector2(400, 0)
	ov.add_child(_obj_detail)
	# loot + phase (top-right)
	var lp := PanelContainer.new()
	lp.add_theme_stylebox_override("panel", UIStyle.panel())
	lp.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	lp.position = Vector2(-300, 24)
	lp.custom_minimum_size = Vector2(276, 0)
	lp.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	root.add_child(lp)
	var lv := VBoxContainer.new()
	lp.add_child(lv)
	_phase = UIStyle.label("", 13, UIStyle.ACCENT)
	lv.add_child(_phase)
	_loot = UIStyle.label("", 18)
	lv.add_child(_loot)
	# alarm banner (top-center)
	_alarm_panel = PanelContainer.new()
	_alarm_panel.add_theme_stylebox_override("panel", UIStyle.panel(6, Color(0.45, 0.05, 0.04, 0.85)))
	_alarm_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_alarm_panel.position = Vector2(-170, 24)
	_alarm_panel.custom_minimum_size = Vector2(340, 0)
	_alarm_panel.visible = false
	root.add_child(_alarm_panel)
	_alarm_label = UIStyle.label("", 22)
	_alarm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_alarm_panel.add_child(_alarm_label)
	# crosshair
	_crosshair = Control.new()
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_crosshair)
	var dot := ColorRect.new()
	dot.color = Color(1, 1, 1, 0.85)
	dot.size = Vector2(4, 4)
	dot.position = Vector2(-2, -2)
	_crosshair.add_child(dot)
	# prompt (bottom-center)
	var pc := VBoxContainer.new()
	pc.set_anchors_preset(Control.PRESET_CENTER)
	pc.position = Vector2(-260, 60)
	pc.custom_minimum_size = Vector2(520, 0)
	pc.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(pc)
	_prompt_panel = PanelContainer.new()
	_prompt_panel.add_theme_stylebox_override("panel", UIStyle.panel(4, Color(0.05, 0.06, 0.07, 0.75)))
	_prompt_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pc.add_child(_prompt_panel)
	_prompt = UIStyle.label("", 18)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_panel.add_child(_prompt)
	_hold_bar = ProgressBar.new()
	_hold_bar.custom_minimum_size = Vector2(260, 8)
	_hold_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_hold_bar.show_percentage = false
	_hold_bar.max_value = 1.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = UIStyle.ACCENT
	var bgs := StyleBoxFlat.new()
	bgs.bg_color = Color(0, 0, 0, 0.6)
	_hold_bar.add_theme_stylebox_override("fill", fill)
	_hold_bar.add_theme_stylebox_override("background", bgs)
	pc.add_child(_hold_bar)
	# ammo (bottom-right)
	_ammo = UIStyle.label("", 30)
	_ammo.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_ammo.position = Vector2(-190, -70)
	_ammo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ammo.custom_minimum_size = Vector2(160, 0)
	root.add_child(_ammo)
	# toasts (lower center)
	_toasts = VBoxContainer.new()
	_toasts.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toasts.position = Vector2(-300, -190)
	_toasts.custom_minimum_size = Vector2(600, 0)
	_toasts.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(_toasts)
	# help panel (left)
	_help = PanelContainer.new()
	_help.add_theme_stylebox_override("panel", UIStyle.panel())
	_help.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_help.position = Vector2(24, -170)
	root.add_child(_help)
	var hv := VBoxContainer.new()
	_help.add_child(hv)
	hv.add_child(UIStyle.label("CONTROLS", 13, UIStyle.ACCENT))
	hv.add_child(UIStyle.controls_grid(15))
	hv.add_child(UIStyle.label("F1 to hide", 12, UIStyle.MUTED))
	_fps = UIStyle.label("", 14, Color(0.7, 1.0, 0.7))
	_fps.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_fps.position = Vector2(24, -40)
	_fps.visible = false
	root.add_child(_fps)
	Events.objective_changed.connect(_on_objective)
	Events.hint.connect(toast)
	Events.loot_collected.connect(func(a, l): toast("+$%d  %s" % [a, l], UIStyle.ACCENT))
	Events.loot_secured.connect(func(a): toast("SECURED  $%d" % a, UIStyle.ACCENT))
	Events.alarm_raised.connect(func(r):
		toast("ALARM: " + r, UIStyle.DANGER)
		Sfx.play_ui("mission_fail", -6.0))

func _on_objective(t: String, d: String) -> void:
	if _obj_title.text != t:
		_obj_title.text = t
		var tw := create_tween()
		_obj_title.modulate = UIStyle.ACCENT
		tw.tween_property(_obj_title, "modulate", Color.WHITE, 1.2)
	_obj_detail.text = d

func toast(text: String, col := UIStyle.TEXT) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIStyle.panel(4, Color(0.05, 0.06, 0.07, 0.7)))
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var l := UIStyle.label(text, 17, col)
	p.add_child(l)
	_toasts.add_child(p)
	while _toasts.get_child_count() > 4:
		_toasts.get_child(0).free()
	var tw := p.create_tween()
	tw.tween_interval(3.2)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fps"):
		_fps.visible = not _fps.visible
	if event.is_action_pressed("toggle_help"):
		_help.visible = not _help.visible
		_help_timer = -1.0

func _process(delta: float) -> void:
	if player == null:
		return
	if _help_timer > 0.0:
		_help_timer -= delta
		if _help_timer <= 0.0:
			_help.visible = false
	if _fps.visible:
		_fps.text = "%d FPS  ·  %.1f ms  ·  %d draw calls  ·  quality %s" % [Engine.get_frames_per_second(), 1000.0 / max(1.0, Engine.get_frames_per_second()), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), Game.quality]
	var it := player.interactor
	_prompt.text = it.prompt
	_prompt_panel.visible = it.prompt != ""
	_hold_bar.visible = it.hold_progress > 0.0
	_hold_bar.value = it.hold_progress
	var w := player.weapon
	_ammo.visible = w.drawn
	_ammo.text = "%d  |  %d" % [w.ammo, w.reserve]
	_crosshair.visible = not w.aiming
	_phase.text = "MASKED  -  HEIST IN PROGRESS" if player.masked else "UNMASKED  -  CASING"
	_phase.add_theme_color_override("font_color", UIStyle.DANGER if player.masked else UIStyle.ACCENT)
	var t := "Pockets  $%d\nSecured  $%d" % [Game.loot_carried, Game.loot_secured]
	if Game.civilians_down > 0:
		t += "\nCivilians down  %d" % Game.civilians_down
	_loot.text = t
	var m: ShaderMaterial = _mask.material
	_mask_strength = lerp(_mask_strength, 1.0 if player.masked else 0.0, clamp(delta * 3.0, 0.0, 1.0))
	m.set_shader_parameter("strength", _mask_strength)
	if Game.alarm_on:
		_alarm_panel.visible = true
		var s := int(ceil(Game.police_timer))
		_alarm_label.text = "POLICE ARRIVING  %d:%02d" % [s / 60, s % 60]
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * (6.0 if s < 30 else 3.0))
		_alarm_panel.modulate.a = 0.7 + 0.3 * pulse
		_flash.color.a = 0.06 * pulse if s < 30 else 0.0
