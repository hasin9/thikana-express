extends Node3D

## AI Traffic powered 100% by user's `game` file vehicles (`taj_body.glb`, `shamoli_body.glb`, `cng_body.glb`)
## with SEPARATE spinning `game_wheel.glb` wheels along the REAL 3D Cox's Bazar highway spline!

const KINDS := {
	"shamoli": [11000.0, 56.0, 1.0, 12.0, 0.482],
	"taj":     [11000.0, 52.0, 0.9, 12.8, 0.482],
	"cng":       [550.0, 34.0, 1.4,  3.8, 0.24],
}

var _cars: Array[Dictionary] = []
var _headlights: Array[Node3D] = []
var _bus: Node3D
var _highway: HighwayBuilder
var _lights_on: bool = false
var _hl_mat: StandardMaterial3D
var _tire_mat: StandardMaterial3D
var _rim_mat: StandardMaterial3D
var _wheel_scene: PackedScene
var _scenes: Dictionary = {}

func _ready() -> void:
	_highway = get_parent() as HighwayBuilder
	_bus = get_parent().get_parent().get_node_or_null("ThikanaBus") as Node3D

	_hl_mat = StandardMaterial3D.new()
	_hl_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hl_mat.albedo_color = Color(1.0, 0.95, 0.72)

	_tire_mat = StandardMaterial3D.new()
	_tire_mat.albedo_color = Color(0.08, 0.08, 0.09)
	_tire_mat.roughness = 0.92

	_rim_mat = StandardMaterial3D.new()
	_rim_mat.albedo_color = Color(0.76, 0.79, 0.84)
	_rim_mat.metallic = 0.78
	_rim_mat.roughness = 0.28

	_wheel_scene = load("res://assets/models/game_pack/game_wheel.glb") as PackedScene
	_scenes["shamoli"] = load("res://assets/models/game_pack/shamoli_body.glb") as PackedScene
	_scenes["taj"] = load("res://assets/models/game_pack/taj_body.glb") as PackedScene
	_scenes["cng"] = load("res://assets/models/game_pack/cng_body.glb") as PackedScene

	var plan: Array = [
		["cng",      1,  90.0, 0],
		["taj",      1, 165.0, 1],
		["cng",      1, 240.0, 0],
		["shamoli",  1, 330.0, 2],
		["taj",      1, 440.0, 1],
		["cng",      1, 520.0, 0],
		["shamoli",  1, 630.0, 2],
		["taj",      1, 740.0, 1],
		["cng",     -1, 140.0, 0],
		["shamoli", -1, 220.0, 1],
		["taj",     -1, 310.0, 2],
		["cng",     -1, 410.0, 0],
		["shamoli", -1, 520.0, 1],
		["taj",     -1, 660.0, 2],
		["cng",     -1, 770.0, 0],
		["shamoli", -1, 890.0, 1],
	]
	for p in plan:
		_spawn(String(p[0]), int(p[1]), float(p[2]), int(p[3]))

func _make_cng_wheel(r: float) -> Node3D:
	var piv := Node3D.new()
	var t := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r; cm.bottom_radius = r; cm.height = 0.14; cm.radial_segments = 12
	t.mesh = cm; t.material_override = _tire_mat
	t.rotation_degrees.z = 90.0
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piv.add_child(t)
	var rim := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = r * 0.56; rm.bottom_radius = r * 0.56; rm.height = 0.16; rm.radial_segments = 8
	rim.mesh = rm; rim.material_override = _rim_mat
	rim.rotation_degrees.z = 90.0
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piv.add_child(rim)
	return piv

func _spawn(kind: String, dir: int, s_offset: float, lane_idx: int) -> void:
	var sc: PackedScene = _scenes.get(kind) as PackedScene
	if sc == null:
		return
	var spec: Array = KINDS[kind]
	var root := Node3D.new()
	add_child(root)

	var body := sc.instantiate() as Node3D
	_opt_vis(body, 280.0)
	root.add_child(body)

	var wheels: Array[Node3D] = []
	var w_rad: float = float(spec[4])
	if kind == "cng":
		var cng_pos: Array[Vector3] = [Vector3(0.0, w_rad, -1.35), Vector3(-0.92, w_rad, 0.72), Vector3(0.92, w_rad, 0.72)]
		for wp in cng_pos:
			var w := _make_cng_wheel(w_rad)
			w.position = wp
			root.add_child(w)
			wheels.append(w)
	else:
		var wz_f: float = -3.135 if kind == "shamoli" else -3.35
		var wz_r: float = 2.50 if kind == "shamoli" else 2.68
		var bus_pos: Array = [
			[Vector3(-1.14, 0.48, wz_f), false],
			[Vector3( 1.14, 0.48, wz_f), true],
			[Vector3(-1.14, 0.48, wz_r), false],
			[Vector3( 1.14, 0.48, wz_r), true],
		]
		for bp in bus_pos:
			var w := _wheel_scene.instantiate() as Node3D
			w.position = bp[0]
			if bool(bp[1]):
				w.rotation.y = PI
			_opt_vis(w, 230.0)
			root.add_child(w)
			wheels.append(w)

	var hl_grp := Node3D.new()
	var hl_m := BoxMesh.new(); hl_m.size = Vector3(0.32, 0.16, 0.08)
	var front_z: float = -5.96 if kind != "cng" else -1.92
	var hx: float = 0.96 if kind != "cng" else 0.56
	for sx in [-hx, hx]:
		var b := MeshInstance3D.new()
		b.mesh = hl_m; b.material_override = _hl_mat
		b.position = Vector3(sx, 1.10 if kind != "cng" else 0.85, front_z)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hl_grp.add_child(b)
	hl_grp.visible = _lights_on
	root.add_child(hl_grp)
	_headlights.append(hl_grp)

	var lanes: Array[float] = DhakaRoute.PLAYER_LANES if dir > 0 else DhakaRoute.ONCOMING_LANES
	var lat: float = lanes[clampi(lane_idx, 0, lanes.size() - 1)]
	var s_now: float = clampf(s_offset, 25.0, DhakaRoute.ROUTE_END_S - 60.0)
	_cars.append({
		"node": root,
		"kind": kind,
		"dir": dir,
		"s": s_now,
		"lat": lat,
		"speed": float(spec[1]) / 3.6 * 0.72,
		"cruise": float(spec[1]) / 3.6,
		"accel": float(spec[2]),
		"len": float(spec[3]),
		"w_rad": w_rad,
		"wheels": wheels,
		"yield_t": 0.0,
	})

func _opt_vis(node: Node, dist: float) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = dist
	for ch in node.get_children():
		_opt_vis(ch, dist)

func yield_to_horn(horn_pos: Vector3) -> int:
	var count: int = 0
	for c in _cars:
		var n := c["node"] as Node3D
		if n.global_position.distance_to(horn_pos) < 38.0:
			c["yield_t"] = 2.6
			count += 1
	return count

func get_traffic_snapshot() -> Array:
	var out: Array = []
	for c in _cars:
		out.append({"s": c["s"], "lat": c["lat"], "kind": c["kind"]})
	return out

func _physics_process(delta: float) -> void:
	if _highway:
		var want_l: bool = _highway.are_lamps_on()
		if want_l != _lights_on:
			_lights_on = want_l
			for h in _headlights:
				h.visible = _lights_on

	var bus_s: float = -9999.0
	var bus_lat: float = 0.0
	if _bus:
		var bsp: Dictionary = DhakaRoute.world_to_spline(_bus.global_position)
		bus_s = float(bsp["s"])
		bus_lat = float(bsp["lat"])

	for c in _cars:
		var dir: int = int(c["dir"])
		var s: float = float(c["s"])
		var lat: float = float(c["lat"])
		var cruise: float = float(c["cruise"])
		var target_spd: float = cruise
		var yt: float = maxf(0.0, float(c["yield_t"]) - delta)
		c["yield_t"] = yt

		# Respect player bus gap cleanly (never needlessly ram the player!)
		var ds_bus: float = (bus_s - s) * float(dir)
		if ds_bus > 0.0 and ds_bus < float(c["len"]) + 14.0 and absf(bus_lat - lat) < 3.4:
			target_spd = 0.0
		elif yt > 0.0 and absf(bus_s - s) < 28.0:
			target_spd = cruise * 0.32

		# Respect traffic signals
		if _highway:
			for si in range(DhakaRoute.SIGNALS.size()):
				var sg: Dictionary = DhakaRoute.SIGNALS[si]
				var d_sig: float = (float(sg["s"]) - s) * float(dir)
				if d_sig > 2.0 and d_sig < 18.0 and DhakaRoute.get_signal_state(si, _highway.sim_time) != "green":
					target_spd = 0.0

		var spd: float = move_toward(float(c["speed"]), target_spd, float(c["accel"]) * delta * (3.2 if target_spd < float(c["speed"]) else 1.2))
		c["speed"] = spd
		s += spd * float(dir) * delta

		# Recycle smoothly near player bus along the 7.5 km highway
		if s > DhakaRoute.ROUTE_END_S - 60.0:
			s = 40.0
		elif s < 30.0:
			s = DhakaRoute.ROUTE_END_S - 80.0
		if _bus and absf(s - bus_s) > 460.0:
			s = clampf(bus_s + (260.0 if dir < 0 else 180.0), 40.0, DhakaRoute.ROUTE_END_S - 80.0)
		c["s"] = s

		var fr: Dictionary = DhakaRoute.sample(s)
		var root := c["node"] as Node3D
		root.position = (fr["pos"] as Vector3) + (fr["right"] as Vector3) * lat
		root.rotation.y = float(fr["yaw"]) + (0.0 if dir > 0 else PI)

		# Spin EVERY wheel smoothly according to ground speed!
		var d_ang: float = (spd * delta) / maxf(0.1, float(c["w_rad"]))
		for w in (c["wheels"] as Array[Node3D]):
			w.rotation.x -= d_ang
