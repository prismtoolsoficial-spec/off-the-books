class_name NPCBody
extends Node3D
## Procedural low-poly humanoid with code-driven poses.

enum Pose { IDLE, WALK, RUN, HANDS_UP, COWER, DOWN, PRESS, CARRY, SMOKE, LOOK_SHELF, AIM, AIM_WALK, TIED }

var skin := Color(0.85, 0.66, 0.52)
var shirt := Color(0.2, 0.3, 0.5)
var pants := Color(0.15, 0.15, 0.18)
var hair := Color(0.15, 0.1, 0.07)
var hat := false
var hat_color := Color(0.12, 0.35, 0.22)
var vest := false
var gun := false
var tie := false
var gun_muzzle: Node3D
var apron := false
var height_scale := 1.0
var kneel_on_surrender := true

var rig: Node3D
var hips: Node3D
var torso: Node3D
var head: Node3D
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var carry_box: MeshInstance3D
var pose: Pose = Pose.IDLE
var look_yaw := 0.0
var _t := 0.0
var _down_t := 0.0

func build() -> void:
	rig = Node3D.new()
	add_child(rig)
	rig.scale = Vector3.ONE * height_scale
	var m_skin := MatLib.color(skin, 0.7)
	var m_shirt := MatLib.color(shirt, 0.85)
	var m_pants := MatLib.color(pants, 0.85)
	var m_hair := MatLib.color(hair, 0.9)
	hips = Node3D.new()
	hips.position.y = 0.92
	rig.add_child(hips)
	torso = Node3D.new()
	hips.add_child(torso)
	_capsule(torso, 0.18, 0.62, Vector3(0, 0.3, 0), m_shirt, Vector3(1.0, 1.0, 0.7))
	_capsule(torso, 0.15, 0.3, Vector3(0, 0.02, 0), m_pants, Vector3(1.1, 1.0, 0.75))
	if vest:
		var vm := MatLib.color(Color(0.1, 0.11, 0.12), 0.9)
		BuildUtils.mesh_box(torso, Vector3(0.4, 0.46, 0.3), Vector3(0, 0.36, 0.0), vm)
		BuildUtils.mesh_box(torso, Vector3(0.22, 0.08, 0.02), Vector3(0, 0.44, 0.155), MatLib.color(Color(0.85, 0.8, 0.3), 0.7))
	if tie:
		BuildUtils.mesh_box(torso, Vector3(0.05, 0.32, 0.02), Vector3(0, 0.38, 0.13), MatLib.color(Color(0.5, 0.08, 0.1), 0.7))
	if apron:
		BuildUtils.mesh_box(torso, Vector3(0.3, 0.55, 0.02), Vector3(0, 0.15, 0.135), MatLib.color(Color(0.12, 0.35, 0.22), 0.9))
	head = Node3D.new()
	head.position = Vector3(0, 0.62, 0)
	torso.add_child(head)
	_capsule(head, 0.05, 0.12, Vector3(0, 0.02, 0), m_skin)
	var hm := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.11
	sm.height = 0.24
	sm.radial_segments = 16
	sm.rings = 8
	hm.mesh = sm
	hm.material_override = m_skin
	hm.position.y = 0.13
	head.add_child(hm)
	var hair_m := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.118
	hs.height = 0.16
	hs.is_hemisphere = true
	hs.radial_segments = 16
	hs.rings = 6
	hair_m.mesh = hs
	hair_m.material_override = m_hair
	hair_m.position = Vector3(0, 0.15, -0.01)
	head.add_child(hair_m)
	for sx in [-0.04, 0.04]:
		BuildUtils.mesh_box(head, Vector3(0.022, 0.022, 0.01), Vector3(sx, 0.15, 0.105), MatLib.color(Color(0.05, 0.05, 0.05)))
	BuildUtils.mesh_box(head, Vector3(0.025, 0.04, 0.03), Vector3(0, 0.11, 0.11), m_skin)
	if hat:
		BuildUtils.cylinder(head, 0.12, 0.06, Vector3(0, 0.22, 0), MatLib.color(hat_color, 0.8), Vector3.ZERO, 16)
		BuildUtils.mesh_box(head, Vector3(0.18, 0.015, 0.1), Vector3(0, 0.2, 0.15), MatLib.color(hat_color, 0.8))
	arm_l = _limb(torso, Vector3(-0.22, 0.52, 0), 0.055, 0.6, m_shirt, m_skin)
	arm_r = _limb(torso, Vector3(0.22, 0.52, 0), 0.055, 0.6, m_shirt, m_skin)
	leg_l = _limb(hips, Vector3(-0.1, 0.0, 0), 0.075, 0.9, m_pants, MatLib.color(Color(0.08, 0.08, 0.08)))
	leg_r = _limb(hips, Vector3(0.1, 0.0, 0), 0.075, 0.9, m_pants, MatLib.color(Color(0.08, 0.08, 0.08)))
	carry_box = BuildUtils.mesh_box(torso, Vector3(0.45, 0.3, 0.35), Vector3(0, 0.25, 0.38), "cardboard")
	carry_box.visible = false
	if gun:
		# pistol in the right hand, pointing along the arm (-Y of the limb)
		var g := Node3D.new()
		g.position = Vector3(0, -0.6, 0.04)
		arm_r.add_child(g)
		var gm := MatLib.color(Color(0.06, 0.06, 0.07), 0.5, 0.5)
		BuildUtils.mesh_box(g, Vector3(0.035, 0.2, 0.045), Vector3(0, -0.06, 0.03), gm)
		BuildUtils.mesh_box(g, Vector3(0.03, 0.04, 0.1), Vector3(0, 0.02, -0.02), gm)
		gun_muzzle = Node3D.new()
		gun_muzzle.position = Vector3(0, -0.17, 0.03)
		g.add_child(gun_muzzle)

func _capsule(parent: Node3D, r: float, h: float, pos: Vector3, m: Material, s := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = max(h, r * 2.0)
	cm.radial_segments = 12
	cm.rings = 4
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	mi.scale = s
	parent.add_child(mi)
	return mi

func _limb(parent: Node3D, pivot: Vector3, r: float, length: float, m: Material, end_m: Material) -> Node3D:
	var p := Node3D.new()
	p.position = pivot
	parent.add_child(p)
	_capsule(p, r, length, Vector3(0, -length / 2, 0), m)
	var end := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r * 1.1
	sm.height = r * 2.2
	sm.radial_segments = 8
	sm.rings = 4
	end.mesh = sm
	end.material_override = end_m
	end.position = Vector3(0, -length + r * 0.5, 0.02)
	p.add_child(end)
	return p

func set_pose(p: Pose) -> void:
	if p == Pose.DOWN and pose != Pose.DOWN:
		_down_t = 0.0
	pose = p
	carry_box.visible = p == Pose.CARRY

func animate(delta: float, speed: float) -> void:
	_t += delta
	var swing := 0.0
	var arm_x_l := 0.0
	var arm_x_r := 0.0
	var arm_z := 0.06
	var lean := 0.0
	var rig_y := 0.0
	var rig_rx := 0.0
	var leg_lx := 0.0
	var leg_rx := 0.0
	var head_x := 0.0
	match pose:
		Pose.IDLE, Pose.LOOK_SHELF:
			var br := sin(_t * 1.6) * 0.02
			arm_x_l = br
			arm_x_r = -br
			head_x = 0.12 if pose == Pose.LOOK_SHELF else sin(_t * 0.4) * 0.05
			if pose == Pose.LOOK_SHELF and fmod(_t, 6.0) < 1.2:
				arm_x_r = -1.1  # reaching for a product
		Pose.WALK, Pose.RUN, Pose.CARRY:
			var run := pose == Pose.RUN
			var f := 7.5 if run else 5.6
			var amp: float = (0.75 if run else 0.42) * clamp(speed / (4.0 if run else 1.4), 0.0, 1.2)
			swing = sin(_t * f)
			leg_lx = swing * amp
			leg_rx = -swing * amp
			arm_x_l = -swing * amp * 0.9
			arm_x_r = swing * amp * 0.9
			lean = 0.22 if run else 0.03
			rig_y = abs(cos(_t * f)) * (0.05 if run else 0.02)
			if run:
				arm_z = 0.25
			if pose == Pose.CARRY:
				arm_x_l = -1.15
				arm_x_r = -1.15
		Pose.HANDS_UP:
			arm_x_l = PI * 0.92 + sin(_t * 9.0) * 0.04  # trembling
			arm_x_r = PI * 0.92 - sin(_t * 9.0) * 0.04
			arm_z = 0.35
			if kneel_on_surrender:
				rig_y = -0.42  # kneeling
				leg_lx = 0.15
				leg_rx = 0.15
			head_x = 0.25
		Pose.COWER:
			arm_x_l = PI * 0.75
			arm_x_r = PI * 0.75
			arm_z = -0.25
			lean = 0.85 + sin(_t * 10.0) * 0.03
			rig_y = -0.48
			leg_lx = 0.6
			leg_rx = 0.6
			head_x = 0.5
		Pose.PRESS:
			arm_x_r = -1.35
			lean = 0.35
			arm_x_l = 0.1
		Pose.SMOKE:
			var c := fmod(_t, 5.0)
			arm_x_r = -2.4 if c < 1.5 else -0.1
			arm_z = 0.08
			head_x = -0.1 if c < 1.5 else 0.0
		Pose.AIM, Pose.AIM_WALK:
			arm_x_r = -1.5
			arm_x_l = -1.3
			arm_z = -0.12
			head_x = 0.0
			if pose == Pose.AIM_WALK:
				swing = sin(_t * 7.0)
				leg_lx = swing * 0.5
				leg_rx = -swing * 0.5
				rig_y = abs(cos(_t * 7.0)) * 0.03
		Pose.TIED:
			# sitting on the floor, hands zip-tied behind the back
			rig_y = -0.62
			leg_lx = -1.45
			leg_rx = -1.45
			arm_x_l = 0.55
			arm_x_r = 0.55
			arm_z = -0.15
			lean = -0.08 + sin(_t * 1.3) * 0.03
			head_x = 0.2
		Pose.DOWN:
			_down_t = min(1.0, _down_t + delta * 1.8)
			var k := ease(_down_t, 0.4)
			rig_rx = -PI / 2 * k
			rig_y = 0.12 * k
			arm_x_l = 2.6 * k
			arm_x_r = 0.4 * k
			arm_z = 0.5 * k
			head_x = -0.3 * k
	var s: float = clamp(delta * 12.0, 0.0, 1.0)
	rig.position.y = lerp(rig.position.y, rig_y, s)
	rig.rotation.x = rig_rx if pose == Pose.DOWN else lerp(rig.rotation.x, 0.0, s)
	torso.rotation.x = lerp(torso.rotation.x, lean, s)
	arm_l.rotation.x = lerp_angle(arm_l.rotation.x, arm_x_l, s)
	arm_r.rotation.x = lerp_angle(arm_r.rotation.x, arm_x_r, s)
	arm_l.rotation.z = lerp(arm_l.rotation.z, -arm_z, s)
	arm_r.rotation.z = lerp(arm_r.rotation.z, arm_z, s)
	leg_l.rotation.x = lerp(leg_l.rotation.x, leg_lx, s)
	leg_r.rotation.x = lerp(leg_r.rotation.x, leg_rx, s)
	head.rotation.x = lerp(head.rotation.x, head_x, s)
	head.rotation.y = lerp_angle(head.rotation.y, look_yaw, clamp(delta * 6.0, 0, 1))
