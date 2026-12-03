class_name StoreBuilder
extends Node3D
## Builds the "Pelican Mart" convenience store level procedurally:
## sales floor, storage room, manager office, street front and parking lot.
## Also builds the waypoint graph that NPCs navigate with (AStar3D).
##
## Coordinates: +Z points to the street. Store interior is x[-8,8], z[-10,6].

const H := 3.3          # interior ceiling height
const B := preload("res://scripts/environment/build_utils.gd")
const DoorScript := preload("res://scripts/interactions/door.gd")
const GlassScript := preload("res://scripts/interactions/glass_pane.gd")
const RegisterScript := preload("res://scripts/interactions/register.gd")
const SafeScript := preload("res://scripts/interactions/safe.gd")
const KeyScript := preload("res://scripts/interactions/key_item.gd")
const PanicScript := preload("res://scripts/interactions/panic_button.gd")
const VanScript := preload("res://scripts/interactions/van.gd")

var astar := AStar3D.new()
var wp := {}              # name -> id
var wp_pos := {}          # name -> Vector3
var _product_xforms := {} # atlas cell -> Array[Transform3D]
var _bottle_xforms: Array[Transform3D] = []
var _bottle_colors: Array[Color] = []
var rng := RandomNumberGenerator.new()
var flicker_light: OmniLight3D

func build() -> void:
	rng.seed = 20261203
	_build_shell()
	_build_front()
	_build_partitions_and_doors()
	_build_sales_floor()
	_build_counter()
	_build_storage()
	_build_office()
	_build_exterior()
	_build_lights()
	_flush_products()
	_build_waypoints()

# ---------------------------------------------------------------- shell ----
func _build_shell() -> void:
	# floors
	B.box(self, Vector3(16, 0.2, 11), Vector3(0, -0.1, 0.5), "floor")
	B.box(self, Vector3(16, 0.2, 5), Vector3(0, -0.1, -7.5), "concrete_back")
	# ceiling (no collision needed above reach, but keep it for thrown props)
	B.box(self, Vector3(16.4, 0.1, 16.4), Vector3(0, H + 0.05, -2), "ceiling")
	B.mesh_box(self, Vector3(16.6, 0.6, 16.6), Vector3(0, H + 0.4, -2), "trim_dark")
	# outer walls: brick outside, painted overlay inside
	var hh := H + 0.9
	B.box(self, Vector3(0.2, hh, 16.4), Vector3(-8.1, hh / 2, -2), "brick")
	B.box(self, Vector3(0.2, hh, 16.4), Vector3(8.1, hh / 2, -2), "brick")
	B.box(self, Vector3(16.4, hh, 0.2), Vector3(0, hh / 2, -10.1), "brick")
	B.mesh_box(self, Vector3(0.01, H, 11), Vector3(-7.995, H / 2, 0.5), "wall")
	B.mesh_box(self, Vector3(0.01, H, 11), Vector3(7.995, H / 2, 0.5), "wall")
	B.mesh_box(self, Vector3(0.01, H, 5), Vector3(-7.995, H / 2, -7.5), "wall_back")
	B.mesh_box(self, Vector3(0.01, H, 5), Vector3(7.995, H / 2, -7.5), "wall_back")
	B.mesh_box(self, Vector3(16, H, 0.01), Vector3(0, H / 2, -9.995), "wall_back")
	# green wainscot stripe in the sales area
	B.mesh_box(self, Vector3(0.02, 0.25, 11), Vector3(-7.985, 0.125, 0.5), "trim_green")
	B.mesh_box(self, Vector3(0.02, 0.25, 11), Vector3(7.985, 0.125, 0.5), "trim_green")

# ---------------------------------------------------------------- front ----
func _build_front() -> void:
	var z := 6.1
	# bulkheads under windows, header above
	B.box(self, Vector3(6.9, 0.8, 0.2), Vector3(-4.55, 0.4, z), "brick")
	B.box(self, Vector3(6.9, 0.8, 0.2), Vector3(4.55, 0.4, z), "brick")
	B.box(self, Vector3(16.4, H + 0.9 - 2.7, 0.2), Vector3(0, 2.7 + (H + 0.9 - 2.7) / 2, z), "trim_green")
	B.box(self, Vector3(2.2, 0.4, 0.2), Vector3(0, 2.5, z), "metal_dark")  # transom over door
	# mullions + breakable panes
	var posts := [-8.0, -5.7, -3.4, -1.1, 1.1, 3.4, 5.7, 8.0]
	for x in posts:
		B.box(self, Vector3(0.1, 1.9, 0.16), Vector3(x, 1.75, z), "metal")
	for i in posts.size() - 1:
		if i == 3:
			continue  # door opening
		var x0: float = posts[i]
		var x1: float = posts[i + 1]
		var pane := GlassScript.new()
		pane.setup(Vector3(x1 - x0 - 0.1, 1.86, 0.02))
		pane.position = Vector3((x0 + x1) / 2.0, 1.75, z)
		add_child(pane)
	B.box(self, Vector3(0.12, 2.3, 0.16), Vector3(-1.1, 1.15, z), "metal")
	B.box(self, Vector3(0.12, 2.3, 0.16), Vector3(1.1, 1.15, z), "metal")
	B.mesh_box(self, Vector3(16.2, 0.06, 0.3), Vector3(0, 0.82, z), "metal")
	# double glass doors
	var dl: Door = DoorScript.new()
	dl.width = 1.0
	dl.height = 2.3
	dl.glass = true
	dl.label_text = "door"
	dl.position = Vector3(-1.04, 0, z)
	add_child(dl)
	var dr: Door = DoorScript.new()
	dr.width = 1.0
	dr.height = 2.3
	dr.glass = true
	dr.label_text = "door"
	dr.position = Vector3(1.04, 0, z)
	dr.rotation_degrees.y = 180
	add_child(dr)
	B.label(self, "PUSH", Vector3(-0.55, 1.35, z + 0.04), 32, Color(0.9, 0.9, 0.9, 0.8))
	B.label(self, "PUSH", Vector3(0.55, 1.35, z + 0.04), 32, Color(0.9, 0.9, 0.9, 0.8))
	# window posters (inside, facing out)
	var posters := [["poster_sale.png", -6.85], ["poster_ice.png", -2.2], ["poster_lotto.png", 4.55], ["poster_coffee.png", 6.85]]
	for p in posters:
		B.quad(self, Vector2(0.6, 0.9), Vector3(p[1], 1.4, z - 0.03), MatLib.decal_tex(p[0]))
		B.quad(self, Vector2(0.6, 0.9), Vector3(p[1], 1.4, z - 0.035), "paint_white", Vector3(0, 180, 0))
	B.quad(self, Vector2(0.4, 0.5), Vector3(-1.6, 1.6, z + 0.04), MatLib.decal_tex("sign_hours.png", false, 1.5))
	# store sign
	var sign_body := B.mesh_box(self, Vector3(9, 0.95, 0.25), Vector3(0, 3.55, z + 0.2), "trim_dark")
	var lbl := B.label(self, "PELICAN MART", Vector3(0, 3.6, z + 0.34), 150, Color(1.0, 0.92, 0.75))
	lbl.modulate = Color(2.2, 1.9, 1.4)
	lbl.outline_size = 0
	var lbl2 := B.label(self, "OPEN 24/7  ·  GROCERY  ·  COFFEE  ·  LOTTO", Vector3(0, 3.22, z + 0.34), 44, Color(0.5, 1.0, 0.7))
	lbl2.modulate = Color(0.8, 1.8, 1.1)
	sign_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# awning-ish lip and door mat
	B.mesh_box(self, Vector3(16.6, 0.12, 0.9), Vector3(0, 2.95, z + 0.5), "trim_green")
	B.mesh_box(self, Vector3(2.0, 0.015, 1.2), Vector3(0, 0.008, z - 0.8), MatLib.color(Color(0.1, 0.1, 0.11), 1.0))

# ------------------------------------------------------------ partitions ---
func _build_partitions_and_doors() -> void:
	var z := -5.0
	var t := 0.15
	# sales/back wall with storage doorway at x[0,1]
	B.box(self, Vector3(8, H, t), Vector3(-4, H / 2, z), "wall")
	B.box(self, Vector3(7, H, t), Vector3(4.5, H / 2, z), "wall")
	B.box(self, Vector3(1, H - 2.1, t), Vector3(0.5, 2.1 + (H - 2.1) / 2, z), "wall")
	B.mesh_box(self, Vector3(16, 0.25, t + 0.02), Vector3(0, 0.125, z), "trim_green")
	var sd: Door = DoorScript.new()
	sd.width = 0.98
	sd.panel_material = "metal_dark"
	sd.label_text = "storage door"
	sd.position = Vector3(0.01, 0, z)
	add_child(sd)
	B.quad(self, Vector2(0.4, 0.5), Vector3(0.5, 2.5, z + 0.08), MatLib.decal_tex("sign_staff.png"))
	# fake restroom door
	var rr: Door = DoorScript.new()
	rr.width = 0.9
	rr.fake = true
	rr.panel_material = "wood_light"
	rr.locked_message = "Restroom - out of order"
	rr.position = Vector3(2.2, 0, z + 0.1)
	add_child(rr)
	B.label(self, "RESTROOM", Vector3(2.65, 2.3, z + 0.09), 40, Color(0.2, 0.2, 0.2))
	B.label(self, "OUT OF ORDER", Vector3(2.65, 1.6, z + 0.14), 28, Color(0.7, 0.1, 0.1))
	# storage/office wall along z at x=4, door at z[-8,-7]
	var x := 4.0
	B.box(self, Vector3(t, H, 2.0), Vector3(x, H / 2, -9.0), "wall_back")
	B.box(self, Vector3(t, H, 2.0), Vector3(x, H / 2, -6.0), "wall_back")
	B.box(self, Vector3(t, H - 2.1, 1.0), Vector3(x, 2.1 + (H - 2.1) / 2, -7.5), "wall_back")
	var od: Door = DoorScript.new()
	od.width = 0.98
	od.panel_material = "wood"
	od.label_text = "office door"
	od.required_flag = &"has_key"
	od.locked_message = "Locked. The office key hangs in the storage room."
	od.position = Vector3(x, 0, -7.01)
	od.rotation_degrees.y = 90
	add_child(od)
	B.label(self, "MANAGER", Vector3(x - 0.09, 2.3, -7.5), 36, Color(0.15, 0.15, 0.15), Vector3(0, -90, 0))

# ------------------------------------------------------------ sales floor --
func _add_product(cell: int, xf: Transform3D) -> void:
	if not _product_xforms.has(cell):
		_product_xforms[cell] = []
	_product_xforms[cell].append(xf)

func _fill_shelf(x: float, z0: float, z1: float, y: float, face: float, depth := 0.38) -> void:
	# face: +1 products face +X, -1 face -X
	var z := z0 + 0.12
	var cell := rng.randi_range(0, 15)
	var run := 0
	while z + 0.24 < z1 - 0.06:
		if run <= 0:
			cell = rng.randi_range(0, 15)
			run = rng.randi_range(3, 7)
		run -= 1
		var sx := rng.randf_range(0.85, 1.15)
		var sy := rng.randf_range(0.8, 1.25)
		var w := 0.2 * sx
		var h := 0.28 * sy
		if rng.randf() < 0.07:  # gaps make shelves look shopped
			z += w + 0.02
			continue
		for row in 2:
			var basis := Basis(Vector3.UP, deg_to_rad(90.0 * face)).scaled(Vector3(sx, sy, 1.0))
			var px := x + face * (depth / 2 - 0.06 - row * 0.12) - face * 0.0
			_add_product(cell, Transform3D(basis, Vector3(px, y + h / 2 + 0.016, z + w / 2)))
		z += w + 0.015

func _gondola(x: float, z0: float, z1: float) -> void:
	var L := z1 - z0
	var cz := (z0 + z1) / 2
	B.collider_only(self, Vector3(0.9, 1.7, L), Vector3(x, 0.85, cz))
	B.mesh_box(self, Vector3(0.86, 0.12, L), Vector3(x, 0.06, cz), "trim_dark")
	B.mesh_box(self, Vector3(0.06, 1.65, L), Vector3(x, 0.83, cz), "shelf")
	for y in [0.13, 0.53, 0.93, 1.33]:
		for s in [-1.0, 1.0]:
			B.mesh_box(self, Vector3(0.4, 0.03, L), Vector3(x + s * 0.23, y, cz), "shelf")
			B.mesh_box(self, Vector3(0.02, 0.06, L), Vector3(x + s * 0.43, y + 0.01, cz), "shelf_edge")
			_fill_shelf(x, z0, z1, y + 0.015, s)
	# end caps with promo boards
	for e in [-1.0, 1.0]:
		var ez := (z1 + 0.02) if e > 0 else (z0 - 0.02)
		B.mesh_box(self, Vector3(0.9, 1.75, 0.04), Vector3(x, 0.875, ez), "shelf")
		B.mesh_box(self, Vector3(0.9, 0.3, 0.06), Vector3(x, 1.9, ez), "shelf_edge")
	var names := {-5.6: "SNACKS", -3.2: "CANDY  ·  CHIPS", -0.8: "HOUSEHOLD"}
	B.label(self, names.get(x, "AISLE"), Vector3(x, 1.9, z1 + 0.1), 24, Color(0.95, 0.95, 0.9))

func _build_sales_floor() -> void:
	for gx in [-5.6, -3.2, -0.8]:
		_gondola(gx, -3.0, 2.0)
	# Wall shelving on the left wall
	var x := -7.75
	B.collider_only(self, Vector3(0.5, 2.0, 8.0), Vector3(x, 1.0, 0.0))
	B.mesh_box(self, Vector3(0.48, 2.0, 8.0), Vector3(x - 0.01, 1.0, 0.0), "shelf")
	for y in [0.13, 0.55, 0.97, 1.39, 1.8]:
		B.mesh_box(self, Vector3(0.5, 0.03, 8.0), Vector3(x + 0.02, y, 0.0), "shelf")
		B.mesh_box(self, Vector3(0.02, 0.06, 8.0), Vector3(x + 0.26, y + 0.01, 0.0), "shelf_edge")
		_fill_shelf(x - 0.1, -4.0, 4.0, y + 0.015, 1.0, 0.5)
	# Fridges along the back wall
	_fridges()
	# Chest freezer
	B.box(self, Vector3(1.8, 0.85, 0.8), Vector3(5.3, 0.425, -2.5), "paint_white")
	B.mesh_box(self, Vector3(1.7, 0.02, 0.7), Vector3(5.3, 0.86, -2.5), MatLib.glass(Color(0.7, 0.85, 1.0, 0.35)))
	B.mesh_box(self, Vector3(1.6, 0.02, 0.6), Vector3(5.3, 0.6, -2.5), MatLib.emissive(Color(0.75, 0.85, 1.0), 0.6))
	B.label(self, "ICE CREAM", Vector3(5.3, 0.6, -2.09), 40, Color(0.2, 0.4, 0.8))
	# Coffee station on the right wall
	B.box(self, Vector3(0.7, 0.95, 3.4), Vector3(7.6, 0.475, -2.9), "counter")
	B.mesh_box(self, Vector3(0.74, 0.05, 3.45), Vector3(7.6, 0.97, -2.9), "counter_top")
	for i in 3:
		B.mesh_box(self, Vector3(0.45, 0.55, 0.4), Vector3(7.7, 1.27, -4.1 + i * 0.55), "metal_dark")
		B.mesh_box(self, Vector3(0.2, 0.08, 0.02), Vector3(7.47, 1.42, -4.1 + i * 0.55), MatLib.emissive(Color(1, 0.6, 0.2), 1.0), Vector3(0, -90, 0))
	for i in 2:
		var col: Color = [Color(0.95, 0.15, 0.2), Color(0.2, 0.5, 1.0)][i]
		B.mesh_box(self, Vector3(0.3, 0.45, 0.3), Vector3(7.65, 1.25, -2.0 + i * 0.4), MatLib.emissive(col, 0.8))
	B.quad(self, Vector2(0.8, 1.2), Vector3(7.98, 2.1, -3.0), MatLib.decal_tex("poster_coffee.png"), Vector3(0, -90, 0))
	for i in 4:
		B.cylinder(self, 0.045, 0.3, Vector3(7.6, 1.14, -1.4 + i * 0.12), "paint_white", Vector3.ZERO, 10)
	# ATM by the entrance
	B.box(self, Vector3(0.7, 1.65, 0.7), Vector3(-7.55, 0.825, 5.1), "metal_dark")
	B.mesh_box(self, Vector3(0.02, 0.3, 0.4), Vector3(-7.19, 1.35, 5.1), MatLib.emissive(Color(0.3, 0.6, 1.0), 1.2), Vector3(0, 0, -15))
	B.label(self, "ATM", Vector3(-7.19, 1.58, 5.1), 40, Color(1, 1, 1), Vector3(0, 90, 0))
	# security camera domes (future: CCTV system)
	for p in [Vector3(-7.5, H - 0.12, 5.5), Vector3(7.5, H - 0.12, -4.5), Vector3(7.5, H - 0.12, 5.5)]:
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.11
		sm.height = 0.22
		m.mesh = sm
		m.material_override = MatLib.named("dark_glass")
		m.position = p
		add_child(m)
	# Physics props (limited number for performance)
	var cols := [Color(0.85, 0.1, 0.1), Color(0.1, 0.5, 0.9), Color(0.95, 0.8, 0.1), Color(0.1, 0.7, 0.3)]
	var spots := [Vector3(-5.15, 0.93 + 0.18, -1.0), Vector3(-5.15, 0.93 + 0.18, 0.6), Vector3(-2.75, 1.33 + 0.18, -2.0),
		Vector3(-3.65, 0.53 + 0.18, 1.0), Vector3(-0.35, 0.93 + 0.18, -1.5), Vector3(-1.25, 1.33 + 0.18, 0.3)]
	for i in spots.size():
		var p := LevelProps.make_box_product(rng.randi_range(0, 15))
		p.position = spots[i]
		p.rotation_degrees.y = 90
		add_child(p)
	for i in 6:
		var c := LevelProps.make_can(cols[i % 4])
		c.position = Vector3(3.95 if i < 3 else 7.6, 1.12, 4.6 + i * 0.12 if i < 3 else -0.9 + (i - 3) * 0.12)
		add_child(c)
	for i in 3:
		var b := LevelProps.make_bottle([Color(0.2, 0.6, 0.2), Color(0.6, 0.3, 0.1), Color(0.3, 0.3, 0.8)][i])
		b.position = Vector3(-0.35, 0.53 + 0.16, -0.3 + i * 0.15)
		add_child(b)
	var basket := LevelProps.make_basket()
	basket.position = Vector3(-0.6, 0.15, 5.2)
	add_child(basket)
	var basket2 := LevelProps.make_basket()
	basket2.position = Vector3(-0.4, 0.37, 5.25)
	add_child(basket2)

func _fridges() -> void:
	var x0 := -7.6
	var n := 7
	var w := 1.0
	var z := -4.55
	var cx := x0 + n * w / 2
	B.box(self, Vector3(n * w, 2.3, 0.8), Vector3(cx, 1.15, z), "trim_dark")
	B.mesh_box(self, Vector3(n * w, 0.5, 0.85), Vector3(cx, 2.55, z), "trim_green")
	var lbl := B.label(self, "COLD DRINKS  ·  DAIRY  ·  ENERGY", Vector3(cx, 2.55, z + 0.43), 44, Color(1, 1, 1))
	lbl.modulate = Color(1.5, 1.5, 1.5)
	for i in n:
		var dx := x0 + i * w + w / 2
		B.mesh_box(self, Vector3(w - 0.08, 1.9, 0.02), Vector3(dx, 1.15, z - 0.25), "fridge_light")
		for y in [0.4, 0.85, 1.3, 1.75]:
			B.mesh_box(self, Vector3(w - 0.1, 0.02, 0.5), Vector3(dx, y, z), "shelf")
			var cnt := 6
			for k in cnt:
				var bx := dx - (w - 0.2) / 2 + k * (w - 0.2) / (cnt - 1)
				for row in 2:
					_bottle_xforms.append(Transform3D(Basis(), Vector3(bx, y + 0.13, z + 0.12 - row * 0.15)))
					var hue := float((i * 3 + int(y * 7)) % 9) / 9.0
					_bottle_colors.append(Color.from_hsv(hue, 0.7, 0.85))
		B.mesh_box(self, Vector3(w - 0.04, 2.0, 0.03), Vector3(dx, 1.15, z + 0.41), MatLib.glass(Color(0.8, 0.9, 1.0, 0.12)))
		B.mesh_box(self, Vector3(0.05, 2.0, 0.06), Vector3(dx + w / 2 - 0.02, 1.15, z + 0.41), "metal")
		B.mesh_box(self, Vector3(0.03, 0.8, 0.05), Vector3(dx + w / 2 - 0.12, 1.15, z + 0.45), "metal")

# ---------------------------------------------------------------- counter --
func _build_counter() -> void:
	B.box(self, Vector3(0.7, 1.0, 5.2), Vector3(4.0, 0.5, 3.3), "counter")
	B.mesh_box(self, Vector3(0.85, 0.05, 5.25), Vector3(4.05, 1.025, 3.3), "counter_top")
	B.box(self, Vector3(2.3, 1.0, 0.6), Vector3(5.5, 0.5, 0.7), "counter")
	B.mesh_box(self, Vector3(2.35, 0.05, 0.7), Vector3(5.5, 1.025, 0.7), "counter_top")
	B.mesh_box(self, Vector3(0.02, 0.2, 5.2), Vector3(3.64, 0.85, 3.3), "trim_green")
	var reg := RegisterScript.new()
	reg.position = Vector3(4.0, 1.05, 2.4)
	reg.rotation_degrees.y = 90
	add_child(reg)
	# decorative second register
	B.mesh_box(self, Vector3(0.4, 0.15, 0.4), Vector3(4.0, 1.12, 4.2), "trim_dark")
	B.mesh_box(self, Vector3(0.3, 0.18, 0.04), Vector3(3.9, 1.3, 4.2), "trim_dark", Vector3(0, 90, -15))
	# lotto display + impulse buys
	B.mesh_box(self, Vector3(0.2, 0.3, 0.4), Vector3(3.95, 1.2, 1.25), MatLib.color(Color(0.1, 0.2, 0.5), 0.5))
	B.quad(self, Vector2(0.27, 0.4), Vector3(3.84, 1.25, 1.25), MatLib.decal_tex("poster_lotto.png"), Vector3(0, -90, 0))
	var tickets := LevelProps.make_small_loot("lotto tickets", 150, Vector3(0.12, 0.05, 0.2), MatLib.color(Color(0.95, 0.8, 0.2), 0.6))
	tickets.position = Vector3(4.05, 1.08, 1.75)
	add_child(tickets)
	var tips := LevelProps.make_small_loot("tip jar", 35, Vector3(0.12, 0.16, 0.12), MatLib.glass(Color(0.8, 0.9, 0.85, 0.5)))
	tips.position = Vector3(3.9, 1.13, 3.2)
	add_child(tips)
	# cigarette/lotto rack behind the clerk (right wall)
	B.box(self, Vector3(0.35, 1.5, 3.6), Vector3(7.8, 1.75, 3.2), "trim_dark")
	for y in [1.15, 1.5, 1.85, 2.2]:
		var zz := 1.5
		while zz < 4.9:
			var c := rng.randi_range(0, 15)
			_add_product(c, Transform3D(Basis(Vector3.UP, deg_to_rad(-90)).scaled(Vector3(0.45, 0.4, 0.5)), Vector3(7.6, y + 0.06, zz)))
			zz += 0.11
	var panic := PanicScript.new()
	panic.position = Vector3(4.39, 0.85, 1.7)
	panic.rotation_degrees.y = 90
	add_child(panic)
	# clerk stool
	B.cylinder(self, 0.2, 0.05, Vector3(6.2, 0.7, 3.8), "trim_dark")
	B.cylinder(self, 0.03, 0.7, Vector3(6.2, 0.35, 3.8), "metal")

# ---------------------------------------------------------------- storage --
func _build_storage() -> void:
	# metal racks along the back wall with cartons
	for rx in [-7.0, -4.6, -2.2]:
		B.collider_only(self, Vector3(2.2, 2.4, 0.6), Vector3(rx, 1.2, -9.6))
		for y in [0.1, 0.9, 1.7, 2.4]:
			B.mesh_box(self, Vector3(2.2, 0.04, 0.6), Vector3(rx, y, -9.6), "metal")
		for px in [-1.08, 1.08]:
			B.mesh_box(self, Vector3(0.04, 2.45, 0.6), Vector3(rx + px, 1.22, -9.6), "metal_dark")
		for y in [0.12, 0.92, 1.72]:
			var bx: float = rx - 0.8
			while bx < rx + 0.9:
				var s := Vector3(rng.randf_range(0.35, 0.55), rng.randf_range(0.3, 0.55), 0.45)
				B.mesh_box(self, s, Vector3(bx, y + s.y / 2, -9.6), "cardboard")
				bx += s.x + 0.04
	# stacked pallets of cartons + loose physics cartons
	B.box(self, Vector3(1.2, 0.14, 1.0), Vector3(-5.6, 0.07, -6.2), "wood_light")
	B.box(self, Vector3(1.1, 0.9, 0.9), Vector3(-5.6, 0.59, -6.2), "cardboard")
	for i in 3:
		var c := LevelProps.make_carton()
		c.position = Vector3(-3.6 + i * 0.55, 0.19, -6.0 + (i % 2) * 0.1)
		add_child(c)
	var c2 := LevelProps.make_carton()
	c2.position = Vector3(-3.3, 0.56, -6.0)
	add_child(c2)
	# mop bucket, water heater, electrical panel
	B.box(self, Vector3(0.45, 0.4, 0.35), Vector3(-7.5, 0.2, -5.6), MatLib.color(Color(0.95, 0.8, 0.1), 0.6))
	B.cylinder(self, 0.02, 1.3, Vector3(-7.45, 0.9, -5.6), "wood_light", Vector3(0, 0, 10))
	var wh := StaticBody3D.new()
	wh.position = Vector3(3.4, 0.9, -9.5)
	add_child(wh)
	var whs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.32
	cyl.height = 1.8
	whs.shape = cyl
	wh.add_child(whs)
	B.cylinder(wh, 0.32, 1.8, Vector3.ZERO, "paint_white", Vector3.ZERO, 18)
	B.mesh_box(self, Vector3(0.6, 0.8, 0.12), Vector3(-0.4, 1.6, -9.94), "metal")
	B.label(self, "DANGER  480V", Vector3(-0.4, 1.85, -9.87), 24, Color(0.8, 0.1, 0.1))
	# emergency exit (fake, chained)
	var ex: Door = DoorScript.new()
	ex.width = 1.0
	ex.fake = true
	ex.panel_material = "metal_dark"
	ex.locked_message = "Emergency exit - chained shut"
	ex.position = Vector3(1.5, 0, -9.9)
	add_child(ex)
	var exl := B.label(self, "EXIT", Vector3(2.0, 2.35, -9.88), 40, Color(1, 0.2, 0.15))
	exl.modulate = Color(2.0, 0.4, 0.3)
	# key board with the office key
	B.mesh_box(self, Vector3(0.5, 0.4, 0.03), Vector3(-1.0, 1.55, -5.1), "wood")
	B.label(self, "KEYS", Vector3(-1.0, 1.82, -5.13), 24, Color(0.9, 0.9, 0.85), Vector3(0, 180, 0))
	var key := KeyScript.new()
	key.position = Vector3(-0.92, 1.5, -5.15)
	add_child(key)
	var kcs := CollisionShape3D.new()
	var kbs := BoxShape3D.new()
	kbs.size = Vector3(0.2, 0.2, 0.12)
	kcs.shape = kbs
	key.add_child(kcs)
	B.mesh_box(key, Vector3(0.025, 0.08, 0.01), Vector3(0, -0.02, 0), MatLib.color(Color(0.85, 0.7, 0.25), 0.3, 0.9))
	B.cylinder(key, 0.025, 0.01, Vector3(0, 0.035, 0), MatLib.color(Color(0.85, 0.7, 0.25), 0.3, 0.9), Vector3(90, 0, 0), 10)
	B.mesh_box(key, Vector3(0.06, 0.03, 0.005), Vector3(0, 0.08, 0), MatLib.color(Color(0.9, 0.1, 0.1)))
	# lamp
	B.mesh_box(self, Vector3(1.2, 0.05, 0.25), Vector3(-2, H - 0.03, -7.5), "lamp_warm")

# ----------------------------------------------------------------- office --
func _build_office() -> void:
	B.box(self, Vector3(1.5, 0.06, 0.75), Vector3(6.6, 0.76, -6.0), "wood")
	B.box(self, Vector3(0.06, 0.73, 0.7), Vector3(5.9, 0.37, -6.0), "wood")
	B.box(self, Vector3(0.06, 0.73, 0.7), Vector3(7.3, 0.37, -6.0), "wood")
	B.mesh_box(self, Vector3(0.5, 0.32, 0.04), Vector3(6.6, 1.0, -6.25), "trim_dark")
	var screen := B.mesh_box(self, Vector3(0.46, 0.28, 0.01), Vector3(6.6, 1.0, -6.225), MatLib.emissive(Color(0.35, 0.5, 0.45), 1.2))
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	B.label(self, "CAM 1  CAM 2\nCAM 3  CAM 4", Vector3(6.6, 1.0, -6.215), 18, Color(0.9, 1, 0.9))
	B.mesh_box(self, Vector3(0.3, 0.02, 0.4), Vector3(6.1, 0.8, -5.9), "paint_white", Vector3(0, 12, 0))
	var watch := LevelProps.make_small_loot("manager's gold watch", 400, Vector3(0.06, 0.02, 0.06), MatLib.color(Color(0.9, 0.75, 0.3), 0.25, 1.0))
	watch.position = Vector3(7.0, 0.8, -5.85)
	add_child(watch)
	# chair
	B.box(self, Vector3(0.5, 0.08, 0.5), Vector3(6.6, 0.48, -5.3), "trim_dark")
	B.mesh_box(self, Vector3(0.5, 0.55, 0.06), Vector3(6.6, 0.8, -5.05), "trim_dark")
	# filing cabinet + safe
	B.box(self, Vector3(0.5, 1.3, 0.6), Vector3(7.65, 0.65, -8.0), "metal_dark")
	var safe := SafeScript.new()
	safe.position = Vector3(6.0, 0, -9.5)
	add_child(safe)
	B.quad(self, Vector2(0.5, 0.7), Vector3(5.0, 1.8, -9.98), MatLib.decal_tex("poster_sale.png"))
	var lamp := BuildUtils.omni(self, Vector3(6.6, 2.3, -6.8), Color(1.0, 0.82, 0.6), 1.2, 5.5, true)
	lamp.name = "OfficeLight"
	B.mesh_box(self, Vector3(0.8, 0.05, 0.4), Vector3(6.2, H - 0.03, -7.2), "lamp_warm")

# --------------------------------------------------------------- exterior --
func _build_exterior() -> void:
	# sidewalk, lot, road, far sidewalk
	B.box(self, Vector3(60, 0.2, 3.0), Vector3(0, -0.1, 7.7), "concrete")
	B.box(self, Vector3(60, 0.2, 11.0), Vector3(0, -0.1, 14.7), "asphalt")
	B.box(self, Vector3(60, 0.2, 8.0), Vector3(0, -0.12, 24.2), MatLib.textured("asphalt.png", 0.15, 0.9, Color(0.75, 0.75, 0.78)))
	B.box(self, Vector3(60, 0.2, 3.0), Vector3(0, -0.1, 29.7), "concrete")
	B.mesh_box(self, Vector3(60, 0.12, 0.25), Vector3(0, 0.03, 9.2), "concrete")
	for i in range(-12, 13):
		B.mesh_box(self, Vector3(1.6, 0.01, 0.12), Vector3(i * 2.5, 0.006, 24.2), "paint_yellow")
	for i in range(-5, 6):
		B.mesh_box(self, Vector3(0.1, 0.01, 4.8), Vector3(i * 2.8 + 1.4, 0.006, 12.5), "paint_white")
	# neighbour buildings
	_neighbour(-16.4, 16.4, 5.2, "LAUNDROMAT", Color(0.4, 0.7, 1.0), "brick_dark")
	_neighbour(16.4, 16.4, 4.6, "DONUTS", Color(1.0, 0.4, 0.6), "brick")
	# boundary (invisible) + far fence
	B.collider_only(self, Vector3(0.5, 6, 30), Vector3(-24.5, 3, 16))
	B.collider_only(self, Vector3(0.5, 6, 30), Vector3(24.5, 3, 16))
	B.collider_only(self, Vector3(50, 6, 0.5), Vector3(0, 3, 31.0))
	for i in range(-12, 13):
		B.cylinder(self, 0.03, 2.0, Vector3(i * 2.0, 1.0, 30.8), "metal_dark", Vector3.ZERO, 6)
	B.mesh_box(self, Vector3(50, 1.8, 0.02), Vector3(0, 1.0, 30.8), MatLib.glass(Color(0.3, 0.32, 0.35, 0.35)))
	# street lights
	for sx in [-11.0, 11.0]:
		B.box(self, Vector3(0.18, 6.0, 0.18), Vector3(sx, 3.0, 9.6), "metal_dark")
		B.mesh_box(self, Vector3(1.4, 0.12, 0.25), Vector3(sx + (0.6 if sx < 0 else -0.6), 6.0, 9.6), "metal_dark")
		B.mesh_box(self, Vector3(0.5, 0.06, 0.25), Vector3(sx + (1.0 if sx < 0 else -1.0), 5.93, 9.6), "lamp_warm")
		var sl := SpotLight3D.new()
		sl.position = Vector3(sx + (1.0 if sx < 0 else -1.0), 5.85, 9.6)
		sl.rotation_degrees = Vector3(-90, 0, 0)
		sl.light_color = Color(1.0, 0.72, 0.42)
		sl.light_energy = 7.0
		sl.spot_range = 13.0
		sl.spot_angle = 62.0
		sl.shadow_enabled = sx < 0
		add_child(sl)
	# outdoor details: trash can, hydrant, ice chest, newspaper box, bench
	B.box(self, Vector3(0.6, 0.95, 0.6), Vector3(-2.5, 0.475, 6.8), MatLib.color(Color(0.15, 0.3, 0.2), 0.7))
	B.cylinder(self, 0.14, 0.7, Vector3(-9.4, 0.35, 8.6), MatLib.color(Color(0.8, 0.12, 0.1), 0.5))
	B.box(self, Vector3(1.6, 1.1, 0.8), Vector3(5.0, 0.55, 6.75), "paint_white")
	B.label(self, "ICE", Vector3(5.0, 0.7, 7.16), 110, Color(0.1, 0.4, 0.9))
	B.box(self, Vector3(0.5, 1.0, 0.45), Vector3(2.6, 0.5, 6.7), MatLib.color(Color(0.1, 0.25, 0.6), 0.5))
	B.box(self, Vector3(1.8, 0.1, 0.5), Vector3(-5.0, 0.45, 6.75), "wood")
	B.box(self, Vector3(1.8, 0.45, 0.08), Vector3(-5.0, 0.75, 6.55), "wood")
	for cx in [-5.8, -4.2]:
		B.mesh_box(self, Vector3(0.08, 0.45, 0.45), Vector3(cx, 0.22, 6.75), "metal_dark")
	# getaway van (cargo bay faces the store)
	var van := VanScript.new()
	van.position = Vector3(-4.5, 0, 14.0)
	van.rotation_degrees.y = -90
	van.name = "GetawayVan"
	add_child(van)
	# parked sedan (decor)
	_sedan(Vector3(5.6, 0, 13.0))
	for i in 2:
		var cone := LevelProps.make_cone()
		cone.position = Vector3(-7.0 + i * 0.9, 0.31, 10.2)
		add_child(cone)

func _neighbour(cx: float, w: float, h: float, sign_text: String, sign_col: Color, m: String) -> void:
	B.box(self, Vector3(w, h, 16.4), Vector3(cx, h / 2, -2), m)
	var fz := 6.21
	B.mesh_box(self, Vector3(w * 0.6, 2.6, 0.05), Vector3(cx, 1.3, fz), MatLib.color(Color(0.3, 0.32, 0.34), 0.5, 0.7))
	for i in 12:
		B.mesh_box(self, Vector3(w * 0.6, 0.02, 0.06), Vector3(cx, 0.2 + i * 0.2, fz + 0.01), "metal_dark")
	B.mesh_box(self, Vector3(w * 0.5, 0.6, 0.12), Vector3(cx, 3.3, fz + 0.04), "trim_dark")
	var l := B.label(self, sign_text, Vector3(cx, 3.3, fz + 0.11), 100, sign_col)
	l.modulate = Color(sign_col.r * 0.5, sign_col.g * 0.5, sign_col.b * 0.5)  # sign switched off (closed)
	B.label(self, "CLOSED", Vector3(cx, 2.0, fz + 0.04), 60, Color(0.85, 0.85, 0.8))

func _sedan(pos: Vector3) -> void:
	var car := Node3D.new()
	car.position = pos
	add_child(car)
	var paint := MatLib.color(Color(0.35, 0.05, 0.07), 0.25, 0.5)
	B.box(car, Vector3(1.8, 0.65, 4.4), Vector3(0, 0.6, 0), paint)
	B.mesh_box(car, Vector3(1.6, 0.55, 2.2), Vector3(0, 1.2, -0.2), paint)
	B.mesh_box(car, Vector3(1.62, 0.42, 2.0), Vector3(0, 1.2, -0.2), "dark_glass")
	for p in [Vector3(0.85, 0.33, 1.4), Vector3(-0.85, 0.33, 1.4), Vector3(0.85, 0.33, -1.4), Vector3(-0.85, 0.33, -1.4)]:
		B.cylinder(car, 0.33, 0.22, p, "rubber", Vector3(0, 0, 90), 16)
	B.mesh_box(car, Vector3(1.4, 0.12, 0.04), Vector3(0, 0.75, 2.21), MatLib.emissive(Color(1, 0.95, 0.85), 0.4))

# ----------------------------------------------------------------- lights --
func _build_lights() -> void:
	# ceiling light panels (emissive meshes) + a few real lights
	for x in [-6.6, -4.4, -2.0, 1.4, 5.2]:
		for z in [-3.0, 0.0, 3.0]:
			B.mesh_box(self, Vector3(0.6, 0.04, 1.2), Vector3(x, H - 0.02, z), "lamp")
	var cool := Color(0.94, 0.97, 1.0)
	BuildUtils.omni(self, Vector3(-4.8, H - 0.4, -1.5), cool, 1.1, 7.5, true)
	BuildUtils.omni(self, Vector3(-0.5, H - 0.4, 1.0), cool, 1.0, 7.0, false)
	BuildUtils.omni(self, Vector3(-4.8, H - 0.4, 4.0), cool, 0.8, 6.0, false)
	BuildUtils.omni(self, Vector3(4.5, H - 0.4, 2.5), cool, 1.1, 7.0, true)
	BuildUtils.omni(self, Vector3(4.5, H - 0.4, -2.8), cool, 0.8, 6.0, false)
	flicker_light = BuildUtils.omni(self, Vector3(-2, H - 0.4, -7.5), Color(1.0, 0.8, 0.55), 1.0, 7.5, true)
	flicker_light.name = "StorageLight"
	# sign glow onto the sidewalk
	BuildUtils.omni(self, Vector3(0, 3.0, 7.6), Color(1.0, 0.9, 0.75), 1.2, 6.0, false)
	# reflection probe for glossy floor
	var probe := ReflectionProbe.new()
	probe.size = Vector3(16, H, 11)
	probe.position = Vector3(0, H / 2, 0.5)
	probe.interior = true
	probe.box_projection = true
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	add_child(probe)

func _process(_delta: float) -> void:
	if flicker_light:
		var t := Time.get_ticks_msec() / 1000.0
		var f := 1.0
		if fmod(t, 7.3) < 0.25:
			f = 0.3 + 0.7 * float(int(t * 30) % 2)
		flicker_light.light_energy = 1.0 * f

# ---------------------------------------------------------------- batching -
func _flush_products() -> void:
	for cell in _product_xforms.keys():
		var xs: Array = _product_xforms[cell]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var bm := BoxMesh.new()
		bm.size = Vector3(0.2, 0.28, 0.08)
		mm.mesh = bm
		mm.instance_count = xs.size()
		for i in xs.size():
			mm.set_instance_transform(i, xs[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = LevelProps.product_mat_cached(cell)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
	# fridge bottles: one multimesh with per-instance colour
	var bmm := MultiMesh.new()
	bmm.transform_format = MultiMesh.TRANSFORM_3D
	bmm.use_colors = true
	var cm := CylinderMesh.new()
	cm.top_radius = 0.025
	cm.bottom_radius = 0.04
	cm.height = 0.26
	cm.radial_segments = 8
	cm.rings = 1
	bmm.mesh = cm
	bmm.instance_count = _bottle_xforms.size()
	for i in _bottle_xforms.size():
		bmm.set_instance_transform(i, _bottle_xforms[i])
		bmm.set_instance_color(i, _bottle_colors[i])
	var bm_mat := StandardMaterial3D.new()
	bm_mat.vertex_color_use_as_albedo = true
	bm_mat.roughness = 0.2
	var bmi := MultiMeshInstance3D.new()
	bmi.multimesh = bmm
	bmi.material_override = bm_mat
	bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bmi)

# -------------------------------------------------------------- waypoints --
func _add_wp(n: String, p: Vector3) -> void:
	var id := wp.size()
	wp[n] = id
	wp_pos[n] = p
	astar.add_point(id, p)

func _link(a: String, b: String) -> void:
	astar.connect_points(wp[a], wp[b])

func _build_waypoints() -> void:
	var cols := [-6.65, -4.4, -2.0, 1.2, 3.0]
	var rows := [-3.6, -0.5, 3.0, 4.9]
	for c in cols.size():
		for r in rows.size():
			_add_wp("f_%d_%d" % [c, r], Vector3(cols[c], 0, rows[r]))
	for c in cols.size():
		for r in rows.size() - 1:
			_link("f_%d_%d" % [c, r], "f_%d_%d" % [c, r + 1])
	for r in [0, 2, 3]:
		for c in cols.size() - 1:
			_link("f_%d_%d" % [c, r], "f_%d_%d" % [c + 1, r])
	_link("f_3_1", "f_4_1")
	var extra := {
		"coffee": Vector3(6.6, 0, -3.4), "counter_gap": Vector3(7.25, 0, -0.2),
		"behind_back": Vector3(7.2, 0, 1.6), "clerk": Vector3(4.85, 0, 2.4), "panic": Vector3(4.8, 0, 1.55),
		"behind_front": Vector3(5.6, 0, 5.0),
		"door_in": Vector3(0, 0, 5.0), "door_out": Vector3(0, 0, 7.4),
		"side_l": Vector3(-6.5, 0, 7.7), "side_r": Vector3(6.5, 0, 8.0), "smoke": Vector3(7.0, 0, 7.2),
		"exit_l": Vector3(-22, 0, 8.0), "exit_r": Vector3(22, 0, 8.0), "lot": Vector3(2.0, 0, 14.0),
		"st_door_s": Vector3(0.5, 0, -4.35), "st_door_n": Vector3(0.5, 0, -5.7),
		"st_mid": Vector3(-2.0, 0, -7.3), "st_west": Vector3(-6.2, 0, -7.6), "st_east": Vector3(2.6, 0, -7.4),
		"office_door": Vector3(3.3, 0, -7.5), "office_in": Vector3(5.0, 0, -7.5), "office_desk": Vector3(5.6, 0, -6.6),
	}
	for k in extra.keys():
		_add_wp(k, extra[k])
	for pair in [["coffee", "f_4_0"], ["coffee", "counter_gap"], ["counter_gap", "f_4_1"], ["counter_gap", "behind_back"],
			["behind_back", "clerk"], ["behind_back", "panic"], ["clerk", "panic"], ["clerk", "behind_front"],
			["door_in", "f_2_3"], ["door_in", "f_3_3"], ["door_in", "door_out"],
			["door_out", "side_l"], ["side_l", "exit_l"], ["door_out", "side_r"], ["side_r", "exit_r"], ["side_r", "smoke"],
			["door_out", "lot"], ["st_door_s", "f_3_0"], ["st_door_s", "f_2_0"], ["st_door_s", "st_door_n"],
			["st_door_n", "st_mid"], ["st_door_n", "st_east"], ["st_mid", "st_west"], ["st_mid", "st_east"],
			["st_east", "office_door"], ["office_door", "office_in"], ["office_in", "office_desk"]]:
		_link(pair[0], pair[1])

func nearest_wp(p: Vector3) -> int:
	return astar.get_closest_point(Vector3(p.x, 0, p.z))

func path_between(from: Vector3, to_name: String) -> PackedVector3Array:
	return astar.get_point_path(nearest_wp(from), wp[to_name])

static func is_inside_store(p: Vector3) -> bool:
	return p.x > -8.0 and p.x < 8.0 and p.z > -10.0 and p.z < 6.05
