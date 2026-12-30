extends Node3D
## Spline-following AI Traffic along the REAL curving Azimpur -> Mirpur 10 road!
## - 26 smooth optimized vehicles (ZERO lag, realistic Dhaka traffic & jam density!)
## - Custom sleek spinning wheels for ALL merged models (rickshaw, cng, car, corx, e180, cross, fuso, ena)
## - Correct per-axis wheel spinning for police (Z axis!), ambulance (X axis!), bike (X axis!)
## - Authentic Bangladeshi rickshaw puller wearing checkered lungi, genji & red gamcha, pedaling!
## - ZERO horn spam & strict spline gap checks so AI NEVER needlessly rams the player bus!

# mass kg, cruise km/h, accel m/s2, model yaw deg, length m, horn pitch, wheel_radius_m
const KINDS := {
	"bike":      [180.0, 44.0, 2.8,   0.0, 2.05, 1.95, 0.31],
	"ambulance":[2600.0, 56.0, 2.4, 180.0, 4.90, 1.40, 0.347],
	"rickshaw":  [200.0, 12.0, 0.5, 180.0, 2.50, 2.10, 0.345],
	"cng":       [550.0, 34.0, 1.4,  90.0, 2.60, 1.50, 0.22],
	"car":      [1200.0, 54.0, 2.2, 180.0, 4.40, 1.15, 0.315],
	"corx":     [1200.0, 52.0, 2.1, 180.0, 4.40, 1.20, 0.315],
	"e180":     [1300.0, 58.0, 2.4, 180.0, 4.60, 1.10, 0.305],
	"cross":    [1500.0, 58.0, 2.5, 180.0, 4.50, 1.05, 0.335],
	"police":   [2100.0, 50.0, 1.9,  90.0, 5.20, 1.30, 0.346],
	"fuso":     [4500.0, 42.0, 1.1, 180.0, 5.90, 0.90, 0.415],
	"ena":     [11000.0, 48.0, 0.9, 180.0,12.00, 0.85, 0.505],
}

# Exact wheel placements measured from normalized vehicle bodies:
# [x, radius, z, width, style, dual_rear]
const CUSTOM_WHEELS := {
	"rickshaw": [
		[ 0.00, 0.34, -0.90, 0.055, "wire",  false],
		[-0.50, 0.35,  0.78, 0.055, "wire",  false],
		[ 0.50, 0.35,  0.78, 0.055, "wire",  false],
	],
	"cng": [
		[ 0.00, 0.22, -1.07, 0.11, "cng", false],
		[-0.59, 0.22,  0.99, 0.13, "cng", false],
		[ 0.59, 0.22,  0.99, 0.13, "cng", false],
	],
	"car": [
		[-0.73, 0.315, -1.31, 0.20, "alloy", false],
		[ 0.73, 0.315, -1.31, 0.20, "alloy", false],
		[-0.70, 0.315,  1.31, 0.20, "alloy", false],
		[ 0.70, 0.315,  1.31, 0.20, "alloy", false],
	],
	"corx": [
		[-0.73, 0.315, -1.32, 0.20, "alloy", false],
		[ 0.73, 0.315, -1.32, 0.20, "alloy", false],
		[-0.71, 0.315,  1.31, 0.20, "alloy", false],
		[ 0.71, 0.315,  1.31, 0.20, "alloy", false],
	],
	"e180": [
		[-0.76, 0.305, -1.31, 0.21, "alloy", false],
		[ 0.76, 0.305, -1.31, 0.21, "alloy", false],
		[-0.76, 0.305,  1.38, 0.21, "alloy", false],
		[ 0.76, 0.305,  1.38, 0.21, "alloy", false],
	],
	"cross": [
		[-0.79, 0.335, -1.27, 0.22, "alloy", false],
		[ 0.79, 0.335, -1.27, 0.22, "alloy", false],
		[-0.79, 0.335,  1.38, 0.22, "alloy", false],
		[ 0.79, 0.335,  1.38, 0.22, "alloy", false],
	],
	"fuso": [
		[-0.72, 0.415, -1.73, 0.24, "truck", false],
		[ 0.72, 0.415, -1.73, 0.24, "truck", false],
		[-0.76, 0.415,  1.42, 0.20, "truck", true],
		[ 0.76, 0.415,  1.42, 0.20, "truck", true],
	],
	"ena": [
		[-1.05, 0.505, -3.33, 0.28, "truck", false],
		[ 1.05, 0.505, -3.33, 0.28, "truck", false],
		[-0.96, 0.505,  2.84, 0.24, "truck", true],
		[ 0.96, 0.505,  2.84, 0.24, "truck", true],
	],
}

var _cars: Array[Dictionary] = []
var _headlights: Array[Node3D] = []
var _bike_spots: Array[Dictionary] = []
var _sirens: Array[Dictionary] = []
var _siren_time: float = 0.0
var _global_horn_cd: float = 9.0
var _bus: Node3D
var _highway: HighwayBuilder
var _horn: AudioStream
var _lights_on: bool = false

# Shared lightweight wheel & lungi materials (minimal GPU memory!)
var _hl_mat: StandardMaterial3D
var _tire_mat: StandardMaterial3D
var _alloy_mat: StandardMaterial3D
var _chrome_mat: StandardMaterial3D
var _steel_mat: StandardMaterial3D
var _hub_dark_mat: StandardMaterial3D
var _brass_mat: StandardMaterial3D
var _cng_rim_mat: StandardMaterial3D
var _skin_mat: StandardMaterial3D
var _hair_mat: StandardMaterial3D
var _shirt_mats: Array[StandardMaterial3D] = []
var _lungi_mats: Array[StandardMaterial3D] = []
var _gamcha_mat: StandardMaterial3D

func _ready() -> void:
	_highway = get_parent() as HighwayBuilder
	_bus = get_parent().get_parent().get_node_or_null("ThikanaBus") as Node3D
	_horn = load("res://assets/audio/horn.wav") as AudioStream
	_init_shared_mats()

	# 26 lively authentic Dhaka vehicles (still only 1 ambulance + 1 fuso = ultra smooth!)
	var plan: Array = [
		["rickshaw",   1,  26.0, 0],
		["bike",       1,  34.0, 2],
		["cng",        1,  52.0, 1],
		["car",        1,  78.0, 2],
		["rickshaw",   1,  96.0, 0],
		["cng",        1, 118.0, 1],
		["ambulance",  1, 146.0, 2],
		["bike",       1, 168.0, 1],
		["corx",       1, 198.0, 2],
		["rickshaw",   1, 218.0, 0],
		["police",     1, 242.0, 2],
		["e180",       1, 272.0, 1],
		["fuso",       1, 304.0, 1],
		["cng",        1, 332.0, 0],
		["ena",        1, 368.0, 1],
		["bike",       1, 396.0, 2],
		["bike",      -1,  32.0, 0],
		["rickshaw",  -1,  58.0, 2],
		["cng",       -1,  84.0, 1],
		["ena",       -1, 128.0, 1],
		["car",       -1, 162.0, 0],
		["cross",     -1, 198.0, 0],
		["cng",       -1, 234.0, 1],
		["rickshaw",  -1, 266.0, 2],
		["e180",      -1, 302.0, 0],
		["corx",      -1, 344.0, 1],
	]
	for p in plan:
		_spawn(String(p[0]), int(p[1]), float(p[2]), int(p[3]))

func _init_shared_mats() -> void:
	_hl_mat = StandardMaterial3D.new()
	_hl_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hl_mat.albedo_color = Color(1.0, 0.95, 0.72)

	_tire_mat = _pmat(Color(0.08, 0.08, 0.09), 0.92, 0.04)
	_alloy_mat = _pmat(Color(0.76, 0.79, 0.84), 0.26, 0.82)
	_chrome_mat = _pmat(Color(0.88, 0.90, 0.93), 0.16, 0.92)
	_steel_mat = _pmat(Color(0.56, 0.59, 0.62), 0.36, 0.72)
	_hub_dark_mat = _pmat(Color(0.18, 0.19, 0.21), 0.62, 0.38)
	_brass_mat = _pmat(Color(0.78, 0.64, 0.26), 0.34, 0.75)
	_cng_rim_mat = _pmat(Color(0.82, 0.84, 0.82), 0.38, 0.60)
	_skin_mat = _pmat(Color(0.46, 0.27, 0.17), 0.78, 0.0)
	_hair_mat = _pmat(Color(0.08, 0.07, 0.06), 0.88, 0.0)
	_gamcha_mat = _pmat(Color(0.82, 0.14, 0.16), 0.86, 0.0)

	for sc in [Color(0.92, 0.93, 0.90), Color(0.66, 0.82, 0.92), Color(0.82, 0.86, 0.78)]:
		_shirt_mats.append(_pmat(sc, 0.86, 0.0))

	# Authentic checkered Bangladeshi lungi textures!
	var palettes: Array = [
		[Color(0.10, 0.32, 0.56), Color(0.86, 0.90, 0.95), Color(0.08, 0.22, 0.40)],
		[Color(0.10, 0.44, 0.30), Color(0.90, 0.92, 0.84), Color(0.06, 0.30, 0.20)],
		[Color(0.56, 0.14, 0.20), Color(0.94, 0.88, 0.78), Color(0.38, 0.09, 0.13)],
	]
	for pal in palettes:
		var lm := StandardMaterial3D.new()
		lm.albedo_texture = _make_lungi_tex(pal[0], pal[1], pal[2])
		lm.roughness = 0.88
		_lungi_mats.append(lm)

func _pmat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col; m.roughness = rough; m.metallic = metal
	return m

func _make_lungi_tex(base_c: Color, stripe_c: Color, dark_c: Color) -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in range(64):
		for x in range(64):
			var gx: int = x % 16
			var gy: int = y % 16
			var c: Color = base_c
			if gx == 7 or gx == 8 or gy == 7 or gy == 8:
				c = stripe_c
			elif gx < 2 or gy < 2:
				c = dark_c
			elif ((x / 16) + (y / 16)) % 2 == 0:
				c = base_c.darkened(0.14)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

func _build_custom_wheel(radius: float, width: float, style: String, dual: bool) -> Node3D:
	var pivot := Node3D.new()
	var offsets: Array[float] = [-width * 0.56, width * 0.56] if dual else [0.0]

	for ox in offsets:
		var sub := Node3D.new()
		sub.position.x = ox
		pivot.add_child(sub)

		if style == "wire":
			# Authentic thin spoked bicycle rickshaw wheel!
			var tire := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = radius - 0.036
			tm.outer_radius = radius
			tm.rings = 16; tm.ring_segments = 8
			tire.mesh = tm; tire.material_override = _tire_mat
			tire.rotation_degrees.z = 90.0
			tire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tire.visibility_range_end = 120.0
			sub.add_child(tire)

			var rim := MeshInstance3D.new()
			var rm := TorusMesh.new()
			rm.inner_radius = radius - 0.052
			rm.outer_radius = radius - 0.032
			rm.rings = 16; rm.ring_segments = 6
			rim.mesh = rm; rim.material_override = _chrome_mat
			rim.rotation_degrees.z = 90.0
			rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rim.visibility_range_end = 100.0
			sub.add_child(rim)

			# 6 crisp crossed wire spokes so wheel spin reads unmistakably!
			var spoke_m := BoxMesh.new()
			spoke_m.size = Vector3(0.012, radius * 1.80, 0.010)
			for si in range(6):
				var sp := MeshInstance3D.new()
				sp.mesh = spoke_m; sp.material_override = _chrome_mat
				sp.rotation.x = float(si) * PI / 6.0
				sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				sp.visibility_range_end = 85.0
				sub.add_child(sp)

			var hub := MeshInstance3D.new()
			var hm := CylinderMesh.new()
			hm.top_radius = 0.042; hm.bottom_radius = 0.042; hm.height = width * 1.5; hm.radial_segments = 8
			hub.mesh = hm; hub.material_override = _brass_mat
			hub.rotation_degrees.z = 90.0
			hub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sub.add_child(hub)
		else:
			# Rubber tire cylinder (clean flat tread + sidewall!)
			var tire_c := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = radius; cm.bottom_radius = radius
			cm.height = width; cm.radial_segments = 16
			tire_c.mesh = cm; tire_c.material_override = _tire_mat
			tire_c.rotation_degrees.z = 90.0
			tire_c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tire_c.visibility_range_end = 135.0
			sub.add_child(tire_c)

			var rim_r: float = radius * (0.62 if style == "alloy" else (0.56 if style == "truck" else 0.54))
			var rim_mat: Material = _alloy_mat if style == "alloy" else (_steel_mat if style == "truck" else _cng_rim_mat)

			# Dark recessed wheel dish
			var dish := MeshInstance3D.new()
			var dm := CylinderMesh.new()
			dm.top_radius = rim_r; dm.bottom_radius = rim_r
			dm.height = width + 0.012; dm.radial_segments = 14
			dish.mesh = dm; dish.material_override = _hub_dark_mat
			dish.rotation_degrees.z = 90.0
			dish.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			dish.visibility_range_end = 120.0
			sub.add_child(dish)

			# Outer metallic rim lip ring
			var lip := MeshInstance3D.new()
			var lm := TorusMesh.new()
			lm.inner_radius = rim_r * 0.84; lm.outer_radius = rim_r * 1.03
			lm.rings = 14; lm.ring_segments = 6
			lip.mesh = lm; lip.material_override = rim_mat
			lip.rotation_degrees.z = 90.0
			lip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lip.visibility_range_end = 110.0
			sub.add_child(lip)

			# Distinct rotating spokes / lug bar so rotation is crystal clear!
			var spk_cnt: int = 5 if style == "alloy" else (3 if style == "cng" else 6)
			var sp_box := BoxMesh.new()
			sp_box.size = Vector3(width + 0.022, rim_r * 0.24, rim_r * 1.82)
			for si in range(spk_cnt):
				var spk := MeshInstance3D.new()
				spk.mesh = sp_box; spk.material_override = rim_mat
				spk.rotation.x = float(si) * PI / float(spk_cnt)
				spk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				spk.visibility_range_end = 95.0
				sub.add_child(spk)

			# Center hub cap
			var cap := MeshInstance3D.new()
			var capm := CylinderMesh.new()
			capm.top_radius = rim_r * 0.26; capm.bottom_radius = rim_r * 0.26
			capm.height = width + 0.032; capm.radial_segments = 8
			cap.mesh = capm; cap.material_override = _chrome_mat if style == "alloy" else _brass_mat
			cap.rotation_degrees.z = 90.0
			cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sub.add_child(cap)
	return pivot

## Authentic seated Bangladeshi rickshaw puller wearing checkered lungi, genji & red gamcha!
func _build_rickshaw_puller(variant_idx: int) -> Dictionary:
	var root := Node3D.new()
	# Seated on rickshaw saddle at (0, 0.89, -0.13), leaning slightly forward toward handlebar (z=-0.56)
	root.position = Vector3(0.0, 0.90, -0.13)

	var lungi_m: Material = _lungi_mats[variant_idx % _lungi_mats.size()]
	var shirt_m: Material = _shirt_mats[variant_idx % _shirt_mats.size()]

	# Hips / draped lungi waist
	var hips := MeshInstance3D.new()
	var hm := CylinderMesh.new(); hm.top_radius = 0.145; hm.bottom_radius = 0.165; hm.height = 0.22; hm.radial_segments = 10
	hips.mesh = hm; hips.material_override = lungi_m
	hips.position = Vector3(0.0, 0.08, 0.0)
	hips.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(hips)

	# Forward-leaning torso (genji/half-sleeve shirt)
	var torso := MeshInstance3D.new()
	var tm := CylinderMesh.new(); tm.top_radius = 0.15; tm.bottom_radius = 0.135; tm.height = 0.44; tm.radial_segments = 10
	torso.mesh = tm; torso.material_override = shirt_m
	torso.position = Vector3(0.0, 0.36, -0.09)
	torso.rotation_degrees.x = -24.0
	torso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(torso)

	# Classic red gamcha draped over left shoulder!
	var gamcha := MeshInstance3D.new()
	var gm := BoxMesh.new(); gm.size = Vector3(0.085, 0.34, 0.18)
	gamcha.mesh = gm; gamcha.material_override = _gamcha_mat
	gamcha.position = Vector3(-0.11, 0.42, -0.11)
	gamcha.rotation_degrees = Vector3(-22.0, 0.0, 8.0)
	gamcha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(gamcha)

	# Head & short dark hair
	var head := MeshInstance3D.new()
	var hdm := SphereMesh.new(); hdm.radius = 0.105; hdm.height = 0.22
	head.mesh = hdm; head.material_override = _skin_mat
	head.position = Vector3(0.0, 0.67, -0.20)
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(head)

	var hair := MeshInstance3D.new()
	var hrm := SphereMesh.new(); hrm.radius = 0.110; hrm.height = 0.12
	hair.mesh = hrm; hair.material_override = _hair_mat
	hair.position = Vector3(0.0, 0.72, -0.19)
	hair.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(hair)

	# Both arms gripping handlebar at (+-0.28, 0.08, -0.43) relative to saddle
	var arm_m := CylinderMesh.new(); arm_m.top_radius = 0.042; arm_m.bottom_radius = 0.036; arm_m.height = 0.46; arm_m.radial_segments = 8
	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		var arm := MeshInstance3D.new()
		arm.mesh = arm_m; arm.material_override = _skin_mat
		var sh := Vector3(side * 0.17, 0.50, -0.15)
		var grip := Vector3(side * 0.27, 0.09, -0.43)
		var mid := (sh + grip) * 0.5
		arm.position = mid
		var dir_v := (grip - sh).normalized()
		arm.basis = Basis(Quaternion(Vector3.UP, dir_v))
		arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(arm)

	# Animated pedaling legs draped in checkered lungi!
	var thigh_m := CylinderMesh.new(); thigh_m.top_radius = 0.072; thigh_m.bottom_radius = 0.068; thigh_m.height = 0.34; thigh_m.radial_segments = 8
	var calf_m := CylinderMesh.new(); calf_m.top_radius = 0.044; calf_m.bottom_radius = 0.035; calf_m.height = 0.34; calf_m.radial_segments = 8
	var foot_m := BoxMesh.new(); foot_m.size = Vector3(0.08, 0.045, 0.16)
	var leg_pivots: Array[Node3D] = []
	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		var hip_p := Node3D.new()
		hip_p.position = Vector3(side * 0.11, 0.04, -0.04)
		root.add_child(hip_p)

		var thigh := MeshInstance3D.new()
		thigh.mesh = thigh_m; thigh.material_override = lungi_m
		thigh.position = Vector3(0.0, -0.16, -0.08)
		thigh.rotation_degrees.x = -38.0
		thigh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hip_p.add_child(thigh)

		var calf := MeshInstance3D.new()
		calf.mesh = calf_m; calf.material_override = _skin_mat
		calf.position = Vector3(0.0, -0.44, -0.12)
		calf.rotation_degrees.x = 12.0
		calf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hip_p.add_child(calf)

		var foot := MeshInstance3D.new()
		foot.mesh = foot_m; foot.material_override = _tire_mat
		foot.position = Vector3(0.0, -0.60, -0.16)
		foot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hip_p.add_child(foot)

		leg_pivots.append(hip_p)

	return {"root": root, "legs": leg_pivots}

func _spawn(kind: String, side: int, start_s: float, lane_idx: int) -> void:
	var k: Array = KINDS[kind]
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	shape.shape = box
	body.add_child(shape)

	var model: Node3D = (load("res://assets/models/traffic/%s.glb" % kind) as PackedScene).instantiate()
	model.rotation_degrees.y = float(k[3])
	body.add_child(model)

	var bounds := AABB()
	var first := true
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m_i := mi as MeshInstance3D
		m_i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m_i.visibility_range_end = 135.0
		var xf: Transform3D = m_i.transform
		var p: Node = m_i.get_parent()
		while p != body:
			xf = (p as Node3D).transform * xf
			p = p.get_parent()
		var bb: AABB = xf * m_i.get_aabb()
		bounds = bb if first else bounds.merge(bb)
		first = false

	var ratio: float = float(k[4]) / maxf(0.01, bounds.size.z)
	model.scale = Vector3.ONE * ratio
	model.position = -Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * ratio
	box.size = bounds.size * ratio
	shape.position.y = box.size.y * 0.5

	var wheel_nodes: Array[Dictionary] = []
	var fork_pivot: Node3D = null
	var fork_base := Basis.IDENTITY
	var rider_legs: Array = []

	# 1. Custom sleek spinning wheels for ALL 8 carved GLB models!
	if CUSTOM_WHEELS.has(kind):
		var wdefs: Array = CUSTOM_WHEELS[kind]
		for wd in wdefs:
			var wn := _build_custom_wheel(float(wd[1]), float(wd[3]), String(wd[4]), bool(wd[5]))
			wn.position = Vector3(float(wd[0]), float(wd[1]), float(wd[2]))
			body.add_child(wn)
			wheel_nodes.append({"node": wn, "base": wn.basis, "axis": Vector3.RIGHT, "sign": -1.0})

	# 2. Rickshaw puller wearing checkered lungi & red gamcha!
	if kind == "rickshaw":
		var puller := _build_rickshaw_puller(_cars.size())
		body.add_child(puller["root"] as Node3D)
		rider_legs = puller["legs"]

	# 3. Existing cleanly rigged wheels on bike, ambulance & police (FIXED PER-AXIS!)
	if kind == "bike":
		var rw := model.find_child("RearWheel", true, false) as Node3D
		var fw := model.find_child("FrontWheel", true, false) as Node3D
		fork_pivot = model.find_child("ForkPivot", true, false) as Node3D
		if fork_pivot: fork_base = fork_pivot.basis
		if rw: wheel_nodes.append({"node": rw, "base": rw.basis, "axis": Vector3.RIGHT, "sign": -1.0})
		if fw: wheel_nodes.append({"node": fw, "base": fw.basis, "axis": Vector3.RIGHT, "sign": -1.0})
		var hl_mesh := model.find_child("HeadlightLens", true, false) as MeshInstance3D
		var hl_mat: StandardMaterial3D = null
		if hl_mesh and hl_mesh.mesh:
			var om := hl_mesh.get_active_material(0)
			if om is StandardMaterial3D:
				hl_mat = om.duplicate() as StandardMaterial3D
				hl_mat.emission_enabled = _lights_on
				hl_mat.emission = Color(1.0, 0.95, 0.80)
				hl_mat.emission_energy_multiplier = 4.5 if _lights_on else 0.0
				hl_mesh.set_surface_override_material(0, hl_mat)
		_bike_spots.append({"mat": hl_mat})
	elif kind == "ambulance":
		for wn in ["Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"]:
			var n := model.find_child(wn, true, false) as Node3D
			if n: wheel_nodes.append({"node": n, "base": n.basis, "axis": Vector3.RIGHT, "sign": 1.0})
		var red_mat := StandardMaterial3D.new()
		red_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		red_mat.albedo_color = Color(1.0, 0.14, 0.12)
		var blue_mat := StandardMaterial3D.new()
		blue_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		blue_mat.albedo_color = Color(0.14, 0.56, 1.0)
		for rn in ["Lightbar_LED_Red", "Beacon_Rear_LED_Red"]:
			var rm := model.find_child(rn, true, false) as MeshInstance3D
			if rm: rm.set_surface_override_material(0, red_mat)
		for bn in ["Lightbar_LED_Blue", "Beacon_Rear_LED_Blue"]:
			var bm := model.find_child(bn, true, false) as MeshInstance3D
			if bm: bm.set_surface_override_material(0, blue_mat)
		_sirens.append({"red_mat": red_mat, "blue_mat": blue_mat})
	elif kind == "police":
		# police.glb wheels are oriented with thin axis along LOCAL Z (Vector3.BACK)!
		# FR/RR have 180 deg Y rotation -> opposite spin sign so all 4 roll forward cleanly!
		for pair in [["Wheel_FL", -1.0], ["Wheel_FR", 1.0], ["Wheel_RL", -1.0], ["Wheel_RR", 1.0]]:
			var n := model.find_child(String(pair[0]), true, false) as Node3D
			if n: wheel_nodes.append({"node": n, "base": n.basis, "axis": Vector3.BACK, "sign": float(pair[1])})

	if kind != "bike":
		var hl_group := Node3D.new(); hl_group.visible = _lights_on
		var hl_mesh := BoxMesh.new(); hl_mesh.size = Vector3(0.24, 0.16, 0.08)
		var hw := clampf(box.size.x * 0.34, 0.25, 1.0)
		for s_x in [-hw, hw]:
			var hm := MeshInstance3D.new(); hm.mesh = hl_mesh; hm.material_override = _hl_mat
			hm.position = Vector3(float(s_x), clampf(box.size.y * 0.36, 0.5, 1.2), -box.size.z * 0.5 - 0.03)
			hm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hl_group.add_child(hm)
		body.add_child(hl_group)
		_headlights.append(hl_group)

	var horn := AudioStreamPlayer3D.new()
	horn.stream = _horn
	horn.pitch_scale = float(k[5])
	horn.volume_db = -14.0
	horn.max_distance = 55.0
	body.add_child(horn)

	var lanes: Array[float] = DhakaRoute.PLAYER_LANES if side > 0 else DhakaRoute.ONCOMING_LANES
	var lat: float = lanes[clampi(lane_idx, 0, lanes.size() - 1)]
	var fr: Dictionary = DhakaRoute.sample(start_s)
	body.position = (fr["pos"] as Vector3) + (fr["right"] as Vector3) * lat + Vector3(0.0, 0.04, 0.0)
	body.rotation.y = float(fr["yaw"]) + (0.0 if side > 0 else PI)
	add_child(body)

	_cars.append({
		"body": body,
		"kind": kind,
		"side": side,
		"s": start_s,
		"lat": lat,
		"base_lat": lat,
		"target_lat": lat,
		"half_len": box.size.z * 0.5,
		"half_w": box.size.x * 0.5,
		"v": 0.0,
		"cruise": float(k[1]) / 3.6 * randf_range(0.9, 1.12),
		"blocked_t": 0.0,
		"honk_cd": randf_range(12.0, 26.0),
		"horn": horn,
		"dodge_t": 0.0,
		"wheel_r": float(k[6]),
		"wheel_spin": 0.0,
		"wheels": wheel_nodes,
		"fork": fork_pivot,
		"fork_base": fork_base,
		"steer_ang": 0.0,
		"legs": rider_legs,
	})

func set_lights_on(on: bool) -> void:
	if _lights_on == on: return
	_lights_on = on
	for hl in _headlights:
		if hl: hl.visible = on
	for bs in _bike_spots:
		var m: StandardMaterial3D = bs["mat"]
		if m:
			m.emission_enabled = on
			m.emission_energy_multiplier = 4.5 if on else 0.0

func yield_to_horn(pos: Vector3) -> int:
	var yielded: int = 0
	var bsp: Dictionary = DhakaRoute.world_to_spline(pos)
	var bs: float = float(bsp["s"])
	var bl: float = float(bsp["lat"])
	for c in _cars:
		if int(c["side"]) < 0: continue
		var ds: float = float(c["s"]) - bs
		if ds > 2.0 and ds < 34.0 and absf(float(c["lat"]) - bl) < 3.6:
			var kind := String(c["kind"])
			var tgt: float = -10.8 if (kind == "rickshaw" or kind == "bike" or kind == "cng") else (-3.6 if bl < -6.8 else -10.4)
			c["target_lat"] = tgt
			c["dodge_t"] = 3.2
			yielded += 1
	return yielded

func get_traffic_snapshot() -> Array:
	var out: Array = []
	for c in _cars:
		out.append({"s": float(c["s"]), "lat": float(c["lat"]), "kind": String(c["kind"])})
	return out

func _physics_process(delta: float) -> void:
	_siren_time += delta
	_global_horn_cd = maxf(0.0, _global_horn_cd - delta)
	if not _sirens.is_empty():
		var flash_red: bool = fposmod(_siren_time, 0.44) < 0.22
		for sr in _sirens:
			(sr["red_mat"] as StandardMaterial3D).albedo_color = Color(1.0, 0.14, 0.12) if flash_red else Color(0.32, 0.04, 0.04)
			(sr["blue_mat"] as StandardMaterial3D).albedo_color = Color(0.14, 0.56, 1.0) if not flash_red else Color(0.04, 0.12, 0.34)

	var bus_s: float = 0.0
	var bus_lat: float = -7.0
	var bus_spd: float = 0.0
	if _bus:
		var bsp: Dictionary = DhakaRoute.world_to_spline(_bus.global_position)
		bus_s = float(bsp["s"])
		bus_lat = float(bsp["lat"])
		bus_spd = _bus.linear_velocity.length()

	var sim_t: float = _highway.sim_time if _highway else 0.0

	for c in _cars:
		var side: int = int(c["side"])
		var dir: float = 1.0 if side > 0 else -1.0
		var cs: float = float(c["s"])
		var clat: float = float(c["lat"])

		# Seamless recycling along the real 4.0 km curve (tighter pack ahead in jam zones!)
		var rel: float = cs - bus_s
		if rel < -65.0 or rel > 270.0 or cs < 10.0 or cs > DhakaRoute.ROAD_MAX_S - 20.0:
			var ns: float = clampf(bus_s + randf_range(80.0, 235.0), 36.0, DhakaRoute.ROAD_MAX_S - 36.0)
			if absf(ns - bus_s) > 40.0:
				c["s"] = ns
				c["lat"] = float(c["base_lat"])
				c["target_lat"] = float(c["base_lat"])
				c["v"] = float(c["cruise"]) * 0.52
				c["blocked_t"] = 0.0
			continue

		if float(c["dodge_t"]) > 0.0:
			c["dodge_t"] = float(c["dodge_t"]) - delta
			if float(c["dodge_t"]) <= 0.0:
				c["target_lat"] = float(c["base_lat"])

		var jam_lv: float = float(DhakaRoute.get_jam_at_s(cs)["level"])
		var want: float = float(c["cruise"]) * clampf(1.10 - jam_lv * 0.78, 0.24, 1.0)
		var safe_gap: float = lerpf(5.8, 3.6, jam_lv) + float(c["v"]) * 1.10

		if side > 0:
			for si in range(DhakaRoute.SIGNALS.size()):
				var ds_sig: float = float(DhakaRoute.SIGNALS[si]["s"]) - cs
				if ds_sig > 2.5 and ds_sig < 22.0 and DhakaRoute.get_signal_state(si, sim_t) == "red":
					want = 0.0; break

		var min_gap: float = 999.0
		var leader_v: float = want
		var hw: float = float(c["half_w"])
		var hl: float = float(c["half_len"])

		for o in _cars:
			if o == c or int(o["side"]) != side: continue
			if absf(float(o["lat"]) - clat) > hw + float(o["half_w"]) + 0.55: continue
			var ds: float = (float(o["s"]) - cs) * dir - hl - float(o["half_len"])
			if ds > -1.0 and ds < min_gap:
				min_gap = ds
				leader_v = float(o["v"])

		if _bus and side > 0 and absf(bus_lat - clat) < hw + 1.95:
			var ds_bus: float = (bus_s - cs) - hl - 5.2
			if ds_bus > -1.5 and ds_bus < min_gap:
				min_gap = ds_bus
				leader_v = bus_spd

		if min_gap < safe_gap:
			want = minf(want, maxf(0.0, leader_v * clampf((min_gap - 1.4) / safe_gap, 0.0, 1.0)))
			if min_gap < 2.2:
				want = 0.0

		c["honk_cd"] = maxf(0.0, float(c["honk_cd"]) - delta)
		if want < 1.0 and min_gap < safe_gap and float(c["v"]) < 1.5:
			c["blocked_t"] = float(c["blocked_t"]) + delta
			if float(c["blocked_t"]) > 2.8 and float(c["honk_cd"]) <= 0.0 and _global_horn_cd <= 0.0:
				(c["horn"] as AudioStreamPlayer3D).play()
				c["honk_cd"] = randf_range(26.0, 40.0)
				_global_horn_cd = randf_range(10.0, 16.0)
				c["blocked_t"] = 0.0
		else:
			c["blocked_t"] = maxf(0.0, float(c["blocked_t"]) - delta * 2.0)

		var cv: float = float(c["v"])
		var accel: float = 9.5 if want < cv else float(KINDS[String(c["kind"])][2])
		cv = move_toward(cv, want, accel * delta)
		c["v"] = cv

		cs += dir * cv * delta
		c["s"] = cs

		var tgt_lat: float = clampf(float(c["target_lat"]), -DhakaRoute.ROAD_HALF + 1.5 if side > 0 else DhakaRoute.MEDIAN_HALF + 1.5,
			-DhakaRoute.MEDIAN_HALF - 1.5 if side > 0 else DhakaRoute.ROAD_HALF - 1.5)
		var d_lat: float = tgt_lat - clat
		var lat_step: float = clampf(d_lat * 1.4, -2.0, 2.0) * clampf(cv / 2.5, 0.0, 1.0) * delta
		clat += lat_step
		c["lat"] = clat

		var fr: Dictionary = DhakaRoute.sample(cs)
		var body: Node3D = c["body"]
		body.position = (fr["pos"] as Vector3) + (fr["right"] as Vector3) * clat + Vector3(0.0, 0.04, 0.0)
		var steer_yaw: float = clampf(-d_lat * 0.14, -0.25, 0.25) * dir
		body.rotation.y = float(fr["yaw"]) + (0.0 if side > 0 else PI) + steer_yaw

		# Animate wheels, rickshaw pedaling & bike handlebars ONLY within 75m of player (60 FPS!)
		if absf(rel) < 75.0:
			var w_spin: float = float(c["wheel_spin"]) + (cv / maxf(0.15, float(c["wheel_r"]))) * delta
			c["wheel_spin"] = w_spin
			for wi in (c["wheels"] as Array):
				var ax: Vector3 = wi["axis"]
				var sg: float = float(wi["sign"])
				(wi["node"] as Node3D).basis = (wi["base"] as Basis) * Basis(ax, w_spin * sg)

			var legs: Array = c["legs"]
			if legs.size() == 2 and cv > 0.15:
				var p_ang: float = w_spin * 1.65
				(legs[0] as Node3D).rotation.x = sin(p_ang) * 0.36
				(legs[1] as Node3D).rotation.x = sin(p_ang + PI) * 0.36

			var fork: Node3D = c["fork"]
			if fork:
				var sa: float = lerpf(float(c["steer_ang"]), clampf(steer_yaw * 1.8, -0.45, 0.45), minf(1.0, delta * 5.0))
				c["steer_ang"] = sa
				fork.basis = (c["fork_base"] as Basis) * Basis(Vector3.UP, sa)
