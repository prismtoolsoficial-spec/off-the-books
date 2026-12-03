class_name UIStyle
## Minimal, modern UI palette + helpers shared by every screen.

const BG := Color(0.06, 0.07, 0.08, 0.82)
const ACCENT := Color(0.24, 0.78, 0.5)
const DANGER := Color(0.95, 0.28, 0.22)
const TEXT := Color(0.93, 0.93, 0.9)
const MUTED := Color(0.62, 0.65, 0.66)

static func panel(radius := 6, col := BG) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s

static func label(text: String, size := 18, col := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l

static func button(text: String, cb: Callable, w := 280) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, 48)
	b.add_theme_font_size_override("font_size", 20)
	var n := panel(4, Color(0.12, 0.13, 0.15, 0.95))
	var h := panel(4, Color(0.16, 0.42, 0.3, 1.0))
	var p := panel(4, ACCENT)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("focus", h)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.pressed.connect(func():
		Sfx.play_ui("ui_click")
		cb.call())
	return b

const CONTROLS := [
	["WASD", "Move"], ["Mouse", "Look"], ["Space", "Jump"], ["Shift", "Sprint"], ["Ctrl / C", "Crouch"],
	["E", "Interact / pick up / drop"], ["Hold E", "Force, crack, escape"], ["G", "Put on mask (starts the heist)"],
	["LMB", "Shoot / throw held object"], ["RMB", "Aim (intimidates NPCs)"], ["F", "Shout: \"Everybody down!\""],
	["R", "Reload"], ["F1 / H", "Toggle this help"], ["F3", "FPS counter"], ["Esc", "Pause menu (graphics quality)"],
]

static func controls_grid(size := 16) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 4)
	for c in CONTROLS:
		g.add_child(label(c[0], size, ACCENT))
		g.add_child(label(c[1], size, TEXT))
	return g
