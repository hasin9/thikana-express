extends Node3D
## Spline-following AI Traffic along the REAL curving Azimpur -> Mirpur 10 road!
## - 18 buttery-smooth optimized vehicles (ZERO lag, ZERO fake extra wheels!)
## - ZERO horn spam: global 11s cooldown, per-vehicle 28s cooldown, only if stuck > 2.5s!
## - ZERO needless ramming: true spline (s, lat) gap detection + polite braking for player bus!
## - Articulated bike steering + spinning original wheels on bike/ambulance/police/ena!

# mass kg, cruise km/h, accel m/s2, model yaw deg, length m, horn pitch, wheel_radius_m
const KINDS := {
	"bike":      [180.0, 44.0, 2.8,   0.0, 2.05, 1.95, 0.31],
	"ambulance":[2600.0, 56.0, 2.4, 180.0, 4.90, 1.40, 0.35],
	"rickshaw":  [200.0, 12.0, 0.5, 180.0, 2.50, 2.10, 0.34],
	"cng":       [550.0, 34.0, 1.4,  90.0, 2.60, 1.50, 0.28],
	"car":      [1200.0, 54.0, 2.2, 180.0, 4.40, 1.15, 0.33],
	"corx":     [1200.0, 52.0, 2.1, 180.0, 4.40, 1.20, 0.33],
	"e180":     [1300.0, 58.0, 2.4, 180.0, 4.60, 1.10, 0.33],
	"cross":    [1500.0, 58.0, 2.5, 180.0, 4.50, 1.05, 0.35],
	"police":   [2100.0, 50.0, 1.9,  90.0, 5.20, 1.30, 0.35],
	"fuso":     [4500.0, 42.0, 1.1, 180.0, 5.90, 0.90, 0.42],
	"ena":     [11000.0, 48.0, 0.9, 180.0,12.00, 0.85, 0.48],
}

var _cars: Array[Dictionary] = []
var _headlights: Array[Node3D] = []
var _bike_spots: Array[Dictionary] = []
var _sirens: Array[Dictionary] = []
var _siren_time: float = 0.0
var _global_horn_cd: float = 8.0
var _bus: Node3D
var _highway: HighwayBuilder
var _horn: AudioStream
var _lights_on: bool = false
var _hl_mat: StandardMaterial3D

func _ready() -> void:
	_highway = get_parent() as HighwayBuilder
	_bus = get_parent().get_parent().get_node_or_null("ThikanaBus") as Node3D
	_horn = load("res://assets/audio/horn.wav") as AudioStream

	_hl_mat = StandardMaterial3D.new()
	_hl_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hl_mat.albedo_color = Color(1.0, 0.95, 0.72)

	# 18 lightweight varied vehicles (only 1 ambulance = huge FPS boost!)
	var plan: Array = [
		["bike",       1,  28.0, 2],
		["rickshaw",   1,  48.0, 0],
		["cng",        1,  72.0, 1],
		["car",        1, 108.0, 2],
		["ambulance",  1, 145.0, 2],
		["bike",      -1,  36.0, 0],
		["cng",       -1,  78.0, 1],
		["ena",       -1, 128.0, 1],
		["rickshaw",  -1,  62.0, 2],
		["police",     1, 185.0, 2],
		["corx",       1, 215.0, 2],
		["fuso",       1, 260.0, 1],
		["e180",      -1, 195.0, 0],
		["cross",     -1, 240.0, 0],
		["cng",        1, 295.0, 1],
		["bike",       1, 330.0, 2],
		["ena",        1, 380.0, 1],
		["rickshaw",   1, 420.0, 0],
	]
	for p in plan:
		_spawn(String(p[0]), int(p[1]), float(p[2]), int(p[3]))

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
		m_i.visibility_range_end = 145.0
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

	if kind == "bike":
		var rw := model.find_child("RearWheel", true, false) as Node3D
		var fw := model.find_child("FrontWheel", true, false) as Node3D
		fork_pivot = model.find_child("ForkPivot", true, false) as Node3D
		if fork_pivot: fork_base = fork_pivot.basis
		if rw: wheel_nodes.append({"node": rw, "base": rw.basis})
		if fw: wheel_nodes.append({"node": fw, "base": fw.basis})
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
	elif kind == "police" or kind == "ambulance":
		for wn in ["Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"]:
			var n := model.find_child(wn, true, false) as Node3D
			if n: wheel_nodes.append({"node": n, "base": n.basis})
		if kind == "ambulance":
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
	elif kind == "ena":
		for wn in ["WHEEL_FL", "WHEEL_FR", "WHEEL_RL", "WHEEL_RR"]:
			var n := model.find_child(wn, true, false) as Node3D
			if n and not (n is MeshInstance3D): wheel_nodes.append({"node": n, "base": n.basis})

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
	horn.volume_db = -14.0 # Gentle realistic distant traffic horn!
	horn.max_distance = 55.0
	body.add_child(horn)

	var lanes: Array[float] = DhakaRoute.PLAYER_LANES if side > 0 else DhakaRoute.ONCOMING_LANES
	var lat: float = lanes[clampi(lane_idx, 0, lanes.size() - 1)]
	var fr: Dictionary = DhakaRoute.sample(start_s)
	body.position = (fr["pos"] as Vector3) + (fr["right"] as Vector3) * lat + Vector3(0.0, 0.05, 0.0)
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
		"cruise": float(k[1]) / 3.6 * randf_range(0.9, 1.1),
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

func yield_to_horn(bus_pos: Vector3) -> int:
	var bus_sp: Dictionary = DhakaRoute.world_to_spline(bus_pos)
	var bs: float = float(bus_sp["s"])
	var bl: float = float(bus_sp["lat"])
	var yielded: int = 0
	for c in _cars:
		if int(c["side"]) <= 0 or String(c["kind"]) == "ena": continue
		var ds: float = float(c["s"]) - bs
		if ds > 3.0 and ds < 38.0 and absf(float(c["lat"]) - bl) < 2.8:
			c["dodge_t"] = 3.0
			c["target_lat"] = -11.4 if float(c["lat"]) < -7.5 else (-10.8 if float(c["lat"]) < bl else -3.0)
			yielded += 1
	return yielded

func get_traffic_snapshot() -> Array:
	var out: Array = []
	for c in _cars:
		out.append({"s": float(c["s"]), "lat": float(c["lat"]), "kind": String(c["kind"]), "side": int(c["side"])})
	return out

func _physics_process(delta: float) -> void:
	_siren_time += delta
	_global_horn_cd = maxf(0.0, _global_horn_cd - delta)
	if not _sirens.is_empty():
		var flash_red: bool = fposmod(_siren_time, 0.52) < 0.26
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

		# Seamless recycling ahead of the player along the real 4.0 km curve!
		var rel: float = cs - bus_s
		if rel < -65.0 or rel > 290.0 or cs < 10.0 or cs > DhakaRoute.ROAD_MAX_S - 20.0:
			var ns: float = clampf(bus_s + randf_range(95.0, 260.0), 40.0, DhakaRoute.ROAD_MAX_S - 40.0)
			if absf(ns - bus_s) > 45.0:
				c["s"] = ns
				c["lat"] = float(c["base_lat"])
				c["target_lat"] = float(c["base_lat"])
				c["v"] = float(c["cruise"]) * 0.55
				c["blocked_t"] = 0.0
			continue

		if float(c["dodge_t"]) > 0.0:
			c["dodge_t"] = float(c["dodge_t"]) - delta
			if float(c["dodge_t"]) <= 0.0:
				c["target_lat"] = float(c["base_lat"])

		var jam_lv: float = float(DhakaRoute.get_jam_at_s(cs)["level"])
		var want: float = float(c["cruise"]) * clampf(1.08 - jam_lv * 0.72, 0.28, 1.0)
		var safe_gap: float = lerpf(6.5, 4.2, jam_lv) + float(c["v"]) * 1.15

		# Red light stopping on player carriageway
		if side > 0:
			for si in range(DhakaRoute.SIGNALS.size()):
				var ds_sig: float = float(DhakaRoute.SIGNALS[si]["s"]) - cs
				if ds_sig > 2.5 and ds_sig < 22.0 and DhakaRoute.get_signal_state(si, sim_t) == "red":
					want = 0.0; break

		# Strict spline gap check against ALL other vehicles + PLAYER BUS (NO RAMMING!)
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

		# Check player bus cleanly so AI ALWAYS stops well behind player bus!
		if _bus and side > 0 and absf(bus_lat - clat) < hw + 1.95:
			var ds_bus: float = (bus_s - cs) - hl - 5.2
			if ds_bus > -1.5 and ds_bus < min_gap:
				min_gap = ds_bus
				leader_v = bus_spd

		if min_gap < safe_gap:
			want = minf(want, maxf(0.0, leader_v * clampf((min_gap - 1.5) / safe_gap, 0.0, 1.0)))
			if min_gap < 2.2:
				want = 0.0

		# Rare polite horn ONLY if genuinely stuck > 2.5s (NO spam!)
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
		body.position = (fr["pos"] as Vector3) + (fr["right"] as Vector3) * clat + Vector3(0.0, 0.05, 0.0)
		var steer_yaw: float = clampf(-d_lat * 0.14, -0.25, 0.25) * dir
		body.rotation.y = float(fr["yaw"]) + (0.0 if side > 0 else PI) + steer_yaw

		# Real wheel spin!
		var w_spin: float = float(c["wheel_spin"]) - (cv / maxf(0.15, float(c["wheel_r"]))) * delta
		c["wheel_spin"] = w_spin
		for wi in (c["wheels"] as Array):
			(wi["node"] as Node3D).basis = (wi["base"] as Basis) * Basis(Vector3.RIGHT, w_spin)

		# Bike handlebar steering on curves & lane changes!
		var fork: Node3D = c["fork"]
		if fork:
			var sa: float = lerpf(float(c["steer_ang"]), clampf(steer_yaw * 1.8, -0.45, 0.45), minf(1.0, delta * 5.0))
			c["steer_ang"] = sa
			fork.basis = (c["fork_base"] as Basis) * Basis(Vector3.UP, sa)
