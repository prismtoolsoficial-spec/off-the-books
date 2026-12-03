class_name MatLib
## Central material library. Materials are created once and cached so the
## whole level shares a small number of material instances (draw-call friendly).

const TEX := "res://assets/textures/"
const L_WORLD := 1
const L_PLAYER := 2
const L_NPC := 4
const L_PROP := 8
const L_INTERACT := 16
const L_GLASS := 32

static var _cache := {}

static func color(c: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var key := "c%s_%s_%s" % [c.to_html(), rough, metal]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	_cache[key] = m
	return m

static func emissive(c: Color, energy := 2.0) -> StandardMaterial3D:
	var key := "e%s_%s" % [c.to_html(), energy]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	_cache[key] = m
	return m

static func textured(file: String, scale := 1.0, rough := 0.8, tint := Color.WHITE, metal := 0.0) -> StandardMaterial3D:
	var key := "t%s_%s_%s_%s" % [file, scale, rough, tint.to_html()]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX + file)
	m.albedo_color = tint
	m.roughness = rough
	m.metallic = metal
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = m
	return m

static func decal_tex(file: String, unshaded := false, energy := 0.0) -> StandardMaterial3D:
	var key := "d%s_%s_%s" % [file, unshaded, energy]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX + file)
	m.roughness = 0.6
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if energy > 0.0:
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = energy
	_cache[key] = m
	return m

static func glass(tint := Color(0.75, 0.88, 0.92, 0.18)) -> StandardMaterial3D:
	var key := "g%s" % tint.to_html()
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = tint
	m.roughness = 0.05
	m.metallic = 0.2
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cache[key] = m
	return m

# Named palette: keeps the art direction consistent and restrained.
static func named(n: String) -> Material:
	match n:
		"floor": return textured("floor_tile.png", 0.5, 0.35)
		"ceiling": return textured("ceiling_tile.png", 0.84, 0.95)
		"wall": return textured("wall_paint.png", 0.5, 0.9)
		"wall_back": return textured("wall_paint.png", 0.5, 0.9, Color(0.82, 0.84, 0.8))
		"brick": return textured("brick.png", 0.33, 0.95)
		"brick_dark": return textured("brick.png", 0.33, 0.95, Color(0.55, 0.55, 0.6))
		"asphalt": return textured("asphalt.png", 0.15, 0.85)
		"concrete": return textured("concrete.png", 0.4, 0.9)
		"concrete_back": return textured("concrete.png", 0.4, 0.9, Color(0.75, 0.75, 0.72))
		"trim_green": return color(Color(0.11, 0.36, 0.25), 0.5)
		"trim_dark": return color(Color(0.12, 0.13, 0.14), 0.6)
		"metal": return color(Color(0.6, 0.62, 0.64), 0.35, 0.8)
		"metal_dark": return color(Color(0.22, 0.23, 0.25), 0.45, 0.7)
		"shelf": return color(Color(0.86, 0.86, 0.84), 0.45, 0.3)
		"shelf_edge": return color(Color(0.15, 0.4, 0.28), 0.5)
		"wood": return color(Color(0.45, 0.31, 0.2), 0.7)
		"wood_light": return color(Color(0.66, 0.52, 0.36), 0.7)
		"counter": return color(Color(0.18, 0.2, 0.22), 0.35, 0.2)
		"counter_top": return color(Color(0.78, 0.76, 0.72), 0.25)
		"cardboard": return color(Color(0.62, 0.47, 0.3), 0.95)
		"rubber": return color(Color(0.05, 0.05, 0.05), 0.9)
		"van": return color(Color(0.86, 0.86, 0.84), 0.35, 0.3)
		"paint_yellow": return color(Color(0.9, 0.75, 0.15), 0.7)
		"paint_white": return color(Color(0.92, 0.92, 0.9), 0.7)
		"fridge_light": return emissive(Color(0.85, 0.93, 1.0), 1.4)
		"lamp": return emissive(Color(1.0, 0.98, 0.93), 3.0)
		"lamp_warm": return emissive(Color(1.0, 0.75, 0.45), 3.5)
		"products": return decal_tex("products_atlas.png")
		"dark_glass": return glass(Color(0.05, 0.06, 0.08, 0.85))
		"safe": return color(Color(0.25, 0.27, 0.26), 0.4, 0.6)
	push_warning("Unknown material " + n)
	return color(Color.MAGENTA)
