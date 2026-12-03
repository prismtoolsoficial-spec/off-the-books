class_name BuildUtils
## Helpers for building level geometry from primitives. Every helper returns
## the created node so callers can tweak it.

static func mat(m) -> Material:
	return MatLib.named(m) if m is String else m

static func mesh_box(parent: Node, size: Vector3, pos: Vector3, m, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat(m)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

## Static box with collision (layer = world by default).
static func box(parent: Node, size: Vector3, pos: Vector3, m, rot_deg := Vector3.ZERO, layer := MatLib.L_WORLD) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation_degrees = rot_deg
	sb.collision_layer = layer
	sb.collision_mask = 0
	parent.add_child(sb)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	sb.add_child(cs)
	if m != null:
		mesh_box(sb, size, Vector3.ZERO, m)
	return sb

static func collider_only(parent: Node, size: Vector3, pos: Vector3, layer := MatLib.L_WORLD) -> StaticBody3D:
	return box(parent, size, pos, null, Vector3.ZERO, layer)

static func cylinder(parent: Node, radius: float, height: float, pos: Vector3, m, rot_deg := Vector3.ZERO, sides := 16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = sides
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat(m)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

static func quad(parent: Node, size: Vector2, pos: Vector3, m, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	mi.mesh = qm
	mi.material_override = mat(m)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func label(parent: Node, text: String, pos: Vector3, size := 64, col := Color.WHITE, rot_deg := Vector3.ZERO, outline := 0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.005
	l.modulate = col
	l.outline_size = outline
	l.position = pos
	l.rotation_degrees = rot_deg
	l.shaded = false
	l.double_sided = false
	parent.add_child(l)
	return l

static func omni(parent: Node, pos: Vector3, col: Color, energy: float, rng: float, shadow := false) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = pos
	o.light_color = col
	o.light_energy = energy
	o.omni_range = rng
	o.omni_attenuation = 1.2
	o.shadow_enabled = shadow
	o.light_specular = 0.6
	parent.add_child(o)
	return o
