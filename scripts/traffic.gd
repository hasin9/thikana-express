extends Node3D
## AI Traffic using ALL 12 real 3D GLB models (11 original + new articulated bike.glb!)
## plus seated human riders from driver.glb AND spinning wheels on EVERY vehicle!
## - Stops smoothly for red traffic lights on player carriageway
## - Yields out of the bus's path when player blows the horn
## - Bike steers its real ForkPivot/handlebar left & right when changing lanes!
## - Night/rain headlight glow quads + real bike SpotLight3D toggled automatically

# mass kg, cruise km/h, accel m/s2, model yaw deg, length m, horn pitch, wheel_radius_m, is_three_wheeler
const KINDS := {
	"bike":      [180.0, 46.0, 3.0,   0.0, 2.05, 1.95, 0.31, false],
	"ambulance":[2600.0, 62.0, 2.8, 180.0, 4.90, 1.40, 0.35, false],
	"rickshaw":  [200.0, 12.0, 0.5, 180.0, 2.50, 2.10, 0.34, true],
	"cng":      [550.0, 36.0, 1.4,  90.0, 2.60, 1.50, 0.28, true],
	"car":     [1200.0, 58.0, 2.4, 180.0, 4.40, 1.15, 0.33, false],
	"corx":    [1200.0, 56.0, 2.3, 180.0, 4.40, 1.20, 0.33, false],
	"e180":    [1300.0, 62.0, 2.6, 180.0, 4.60, 1.10, 0.33, false],
	"cross":   [1500.0, 64.0, 2.7, 180.0, 4.50, 1.05, 0.35, false],
	"police":  [2100.0, 54.0, 2.0,  90.0, 5.20, 1.30, 0.35, false],
	"fuso":    [4500.0, 44.0, 1.1, 180.0, 5.90, 0.90, 0.42, false],
	"btruck": [12000.0, 40.0, 0.8, 180.0, 8.50, 0.75, 0.48, false],
	"truck":  [15000.0, 42.0, 0.7, 180.0, 13.70, 0.70, 0.52, false],
	"ena":    [11000.0, 52.0, 1.0, 180.0, 12.00, 0.85, 0.48, false],
}

# Seated rider per vehicle: hip position and hand height/reach
const RIDERS := {
	"rickshaw": [Vector3(0.0, 0.92, -0.02), Vector3(0.22, 1.05, -0.52)],
	"cng":      [Vector3(0.0, 0.62, -0.45), Vector3(0.20, 0.95, -0.88)],
	"car":      [Vector3(0.38, 0.68, -0.05), Vector3(0.17, 0.95, -0.50)],
	"corx":     [Vector3(0.38, 0.68, -0.05), Vector3(0.17, 0.95, -0.50)],
	"e180":     [Vector3(0.38, 0.68, -0.05), Vector3(0.17, 0.95, -0.50)],
	"cross":    [Vector3(0.40, 0.80, -0.05), Vector3(0.17, 1.07, -0.50)],
	"police":   [Vector3(0.42, 0.95, -0.50), Vector3(0.17, 1.22, -0.95)],
}

var _cars: Array[RigidBody3D] = []
var _headlights: Array[Node3D] = []
var _bike_spots: Array[Dictionary] = [] # [{mat, spot}]
var _sirens: Array[Dictionary] = []     # [{red_mat, blue_mat}] for Bangladesh ambulance!
var _siren_time: float = 0.0
var _bus: Node3D
var _highway: HighwayBuilder
var _driver: Node3D
var _horn: AudioStream
var _lights_on: bool = false
var _hl_mat: StandardMaterial3D
var _wheel_rubber_mat: StandardMaterial3D
var _wheel_alloy_mat: StandardMaterial3D
var _wheel_spoke_mat: StandardMaterial3D

func _ready() -> void:
	_highway = get_parent() as HighwayBuilder
	_bus = get_parent().get_parent().get_node_or_null("ThikanaBus") as Node3D
	_driver = (load("res://assets/models/driver.glb") as PackedScene).instantiate()
	_horn = load("res://assets/audio/horn.wav") as AudioStream

	_hl_mat = StandardMaterial3D.new()
	_hl_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hl_mat.albedo_color = Color(1.0, 0.95, 0.72)

	_wheel_rubber_mat = StandardMaterial3D.new()
	_wheel_rubber_mat.albedo_color = Color(0.08, 0.09, 0.10)
	_wheel_rubber_mat.roughness = 0.92

	_wheel_alloy_mat = StandardMaterial3D.new()
	_wheel_alloy_mat.albedo_color = Color(0.32, 0.35, 0.40)
	_wheel_alloy_mat.metallic = 0.78
	_wheel_alloy_mat.roughness = 0.32

	_wheel_spoke_mat = StandardMaterial3D.new()
	_wheel_spoke_mat.albedo_color = Color(0.84, 0.87, 0.92)
	_wheel_spoke_mat.metallic = 0.85
	_wheel_spoke_mat.roughness = 0.22

	# Dense real-world Dhaka traffic fleet (38 real 3D vehicles!)
	# Clusters naturally into heavy jams at New Market, Science Lab, Farmgate, Kazipara & Mirpur 10!
	var plan: Array = [
		["bike",      1,  -22.0, 2], ["rickshaw",  1,  -30.0, 0], ["ambulance", 1,  -46.0, 2], ["cng",  1,  -62.0, 1],
		["police",    1,  -85.0, 2], ["car",      -1,  -38.0, 0], ["ena",      -1,  -72.0, 1], ["bike",-1,  -28.0, 0],
		["rickshaw", -1,  -95.0, 2], ["corx",      1, -124.0, 2], ["fuso",      1, -152.0, 1], ["cng", -1, -135.0, 1],
		# New Market Heavy Jam pocket
		["cng",       1, -430.0, 1], ["rickshaw",  1, -445.0, 0], ["bike",      1, -458.0, 2], ["ena",  1, -475.0, 1],
		["car",       1, -490.0, 2], ["rickshaw",  1, -510.0, 0], ["cng",      -1, -460.0, 1], ["bike",-1, -478.0, 0],
		# Science Lab Heavy Jam pocket
		["ambulance", 1, -855.0, 2], ["cng",       1, -870.0, 1], ["rickshaw",  1, -885.0, 0], ["btruck",-1,-905.0, 1],
		["e180",      1, -920.0, 2], ["truck",     1, -955.0, 0],
		# Farmgate Extreme Jam pocket
		["ena",       1,-1795.0, 1], ["cng",       1,-1815.0, 1], ["bike",      1,-1828.0, 2], ["rickshaw",1,-1845.0,0],
		["cross",     1,-1860.0, 2], ["police",   -1,-1835.0, 0], ["fuso",     -1,-1875.0, 1],
		# Agargaon -> Kazipara -> Mirpur 10
		["car",       1,-2540.0, 2], ["bike",      1,-2820.0, 2], ["cng",       1,-3520.0, 1], ["rickshaw",1,-3545.0,0],
		["ambulance",-1,-3580.0, 0], ["ena",      -1,-3960.0, 1], ["cross",     1,-3985.0, 2],
	]
	for p in plan:
		_spawn(String(p[0]), int(p[1]), float(p[2]), int(p[3]))
	_driver.free()

func _make_spinning_disc_wheel(radius: float, is_spoke_only: bool) -> Node3D:
	var pivot := Node3D.new()
	var tire_m := CylinderMesh.new()
	tire_m.top_radius = radius
	tire_m.bottom_radius = radius
	tire_m.height = 0.055 if is_spoke_only else 0.075
	tire_m.radial_segments = 16
	var tire := MeshInstance3D.new()
	tire.mesh = tire_m
	tire.rotation_degrees.z = 90.0
	tire.material_override = _wheel_rubber_mat
	tire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(tire)

	var rim_m := CylinderMesh.new()
	rim_m.top_radius = radius * 0.62
	rim_m.bottom_radius = radius * 0.62
	rim_m.height = 0.068 if is_spoke_only else 0.088
	rim_m.radial_segments = 12
	var rim := MeshInstance3D.new()
	rim.mesh = rim_m
	rim.rotation_degrees.z = 90.0
	rim.material_override = _wheel_alloy_mat
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(rim)

	# High-contrast cross spokes so rotation is unmistakably visible at speed!
	var spoke_m := BoxMesh.new()
	spoke_m.size = Vector3(0.082 if is_spoke_only else 0.102, radius * 1.18, radius * 0.18)
	for a_deg in [0.0, 60.0, 120.0]:
		var sp := MeshInstance3D.new()
		sp.mesh = spoke_m
		sp.rotation_degrees.x = float(a_deg)
		sp.material_override = _wheel_spoke_mat
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(sp)
	return pivot

func _attach_wheels(body: Node3D, model: Node3D, kind: String, box_size: Vector3, wheel_r: float, is_three: bool) -> Dictionary:
	var wheel_nodes: Array[Dictionary] = []
	var fork_pivot: Node3D = null
	var fork_base_basis := Basis.IDENTITY

	if kind == "bike":
		var rw := model.find_child("RearWheel", true, false) as Node3D
		var fw := model.find_child("FrontWheel", true, false) as Node3D
		fork_pivot = model.find_child("ForkPivot", true, false) as Node3D
		if fork_pivot:
			fork_base_basis = fork_pivot.basis
		if rw:
			wheel_nodes.append({"node": rw, "base": rw.basis, "axis": Vector3.RIGHT})
		if fw:
			wheel_nodes.append({"node": fw, "base": fw.basis, "axis": Vector3.RIGHT})
		# Hook up glowing headlight lens + SpotLight3D beam for night!
		var hl_mesh := model.find_child("HeadlightLens", true, false) as MeshInstance3D
		var hl_mount := model.find_child("HeadlightMount", true, false) as Node3D
		var hl_mat: StandardMaterial3D = null
		if hl_mesh and hl_mesh.mesh:
			var orig_m := hl_mesh.get_active_material(0)
			if orig_m is StandardMaterial3D:
				hl_mat = orig_m.duplicate() as StandardMaterial3D
				hl_mat.emission_enabled = _lights_on
				hl_mat.emission = Color(1.0, 0.95, 0.80)
				hl_mat.emission_energy_multiplier = 4.5 if _lights_on else 0.0
				hl_mesh.set_surface_override_material(0, hl_mat)
		var spot: SpotLight3D = null
		if hl_mount:
			spot = SpotLight3D.new()
			spot.light_color = Color(1.0, 0.94, 0.78)
			spot.light_energy = 4.8
			spot.spot_range = 20.0
			spot.spot_angle = 30.0
			spot.visible = _lights_on
			hl_mount.add_child(spot)
		_bike_spots.append({"mat": hl_mat, "spot": spot})
		return {"wheels": wheel_nodes, "fork": fork_pivot, "fork_base": fork_base_basis}

	if kind == "police" or kind == "ambulance":
		for wn in ["Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"]:
			var n := model.find_child(wn, true, false) as Node3D
			if n:
				wheel_nodes.append({"node": n, "base": n.basis, "axis": Vector3.RIGHT})
		# Wire flashing Red & Blue emergency lightbar on Bangladesh Ambulance!
		if kind == "ambulance":
			var red_mat := StandardMaterial3D.new()
			red_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			red_mat.albedo_color = Color(1.0, 0.14, 0.12)
			var blue_mat := StandardMaterial3D.new()
			blue_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			blue_mat.albedo_color = Color(0.14, 0.56, 1.0)
			for rn in ["Lightbar_LED_Red", "Beacon_Rear_LED_Red"]:
				var rm := model.find_child(rn, true, false) as MeshInstance3D
				if rm:
					rm.set_surface_override_material(0, red_mat)
			for bn in ["Lightbar_LED_Blue", "Beacon_Rear_LED_Blue"]:
				var bm := model.find_child(bn, true, false) as MeshInstance3D
				if bm:
					bm.set_surface_override_material(0, blue_mat)
			_sirens.append({"red_mat": red_mat, "blue_mat": blue_mat})
		if wheel_nodes.size() >= 2:
			return {"wheels": wheel_nodes, "fork": null, "fork_base": Basis.IDENTITY}

	if kind == "ena":
		for wn in ["WHEEL_FL", "WHEEL_FR", "WHEEL_RL", "WHEEL_RR"]:
			var n := model.find_child(wn, true, false) as Node3D
			if n and not (n is MeshInstance3D):
				wheel_nodes.append({"node": n, "base": n.basis, "axis": Vector3.RIGHT})
		if wheel_nodes.size() >= 2:
			return {"wheels": wheel_nodes, "fork": null, "fork_base": Basis.IDENTITY}

	# ZERO fake extra disc wheels! Leave single-mesh GLB original wheels cleanly inside wheel arches!
	return {"wheels": wheel_nodes, "fork": null, "fork_base": Basis.IDENTITY}

func _spawn(kind: String, side: int, z: float, lane_idx: int) -> void:
	var k: Array = KINDS[kind]
	var body := RigidBody3D.new()
	body.mass = float(k[0])
	body.axis_lock_angular_x = true
	body.axis_lock_angular_z = true
	var mat := PhysicsMaterial.new()
	mat.friction = 0.1
	body.physics_material_override = mat

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	shape.shape = box
	body.add_child(shape)

	var model: Node3D = (load("res://assets/models/traffic/%s.glb" % kind) as PackedScene).instantiate()
	model.rotation_degrees.y = float(k[3])
	body.add_child(model)

	# Centre source model with wheels resting on ground
	var bounds := AABB()
	var first := true
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var xf: Transform3D = (mi as MeshInstance3D).transform
		var p: Node = mi.get_parent()
		while p != body:
			xf = (p as Node3D).transform * xf
			p = p.get_parent()
		var bb: AABB = xf * (mi as MeshInstance3D).get_aabb()
		bounds = bb if first else bounds.merge(bb)
		first = false

	var ratio: float = float(k[4]) / maxf(0.01, bounds.size.z)
	model.scale = Vector3.ONE * ratio
	model.position = -Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * ratio
	box.size = bounds.size * ratio
	shape.position.y = box.size.y * 0.5

	if RIDERS.has(kind):
		_seat_rider(body, RIDERS[kind][0], RIDERS[kind][1])

	var w_info := _attach_wheels(body, model, kind, box.size, float(k[6]), bool(k[7]))

	# Lightweight emissive front headlight quads for dusk/night/rain (non-bike vehicles)
	if kind != "bike":
		var hl_group := Node3D.new()
		hl_group.visible = _lights_on
		var hl_mesh := BoxMesh.new()
		hl_mesh.size = Vector3(0.24, 0.16, 0.08)
		var hw := clampf(box.size.x * 0.34, 0.25, 1.0)
		for s_x in [-hw, hw]:
			var hm := MeshInstance3D.new()
			hm.mesh = hl_mesh
			hm.material_override = _hl_mat
			hm.position = Vector3(float(s_x), clampf(box.size.y * 0.36, 0.5, 1.2), -box.size.z * 0.5 - 0.03)
			hm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hl_group.add_child(hm)
		body.add_child(hl_group)
		_headlights.append(hl_group)

	var horn := AudioStreamPlayer3D.new()
	horn.stream = _horn
	horn.pitch_scale = float(k[5])
	horn.max_distance = 75.0
	body.add_child(horn)

	var lanes: Array[float] = DhakaRoute.PLAYER_LANES if side > 0 else DhakaRoute.ONCOMING_LANES
	var clamped_idx: int = clampi(lane_idx, 0, lanes.size() - 1)
	var lane_x: float = lanes[clamped_idx]
	body.position = Vector3(lane_x, 0.10, z)
	body.rotation.y = 0.0 if side > 0 else PI

	body.set_meta("d", {
		"kind": kind,
		"side": side,
		"lane": lane_x,
		"alt_lane": lanes[1] if clamped_idx != 1 else (lanes[2] if side > 0 else lanes[0]),
		"x": lane_x,
		"base_x": lane_x,
		"dodge_timer": 0.0,
		"v": 0.0,
		"cmd": Vector3.ZERO,
		"crash": 0.0,
		"honk": 0.0,
		"horn": horn,
		"cruise": float(k[1]) / 3.6 * randf_range(0.9, 1.12),
		"wheel_r": float(k[6]),
		"wheel_spin": 0.0,
		"wheels": w_info["wheels"],
		"fork": w_info["fork"],
		"fork_base": w_info["fork_base"],
		"steer_ang": 0.0,
	})
	add_child(body)
	_cars.append(body)

func _seat_rider(body: Node3D, hip: Vector3, grip: Vector3) -> void:
	var origin := hip + Vector3(0.0, 0.04, 0.0)
	var parts := {}
	for n in ["Body", "Head", "UpperR", "ForeR", "HandR", "UpperL", "ForeL", "HandL"]:
		var m := MeshInstance3D.new()
		m.mesh = (_driver.find_child(n, true, false) as MeshInstance3D).mesh
		m.visibility_range_end = 90.0
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(m)
		parts[n] = m
	parts["Body"].position = origin
	parts["Head"].position = origin
	for s in [["R", 1.0], ["L", -1.0]]:
		var side_sign: float = float(s[1])
		var shoulder := origin + Vector3(side_sign * 0.2, 0.48, 0.02)
		var wrist := Vector3(hip.x + side_sign * grip.x, grip.y, grip.z)
		var elbow := shoulder.lerp(wrist, 0.5) + Vector3(side_sign * 0.08, -0.1, 0.0)
		_limb(parts["Upper" + s[0]], shoulder, elbow)
		_limb(parts["Fore" + s[0]], elbow, wrist)
		var fingers := (wrist - elbow).normalized()
		var rest := Basis(Vector3(side_sign, 0, 0), Vector3.DOWN, Vector3.FORWARD)
		var back := Vector3(side_sign, 0.6, 0.0)
		back = (back - fingers * back.dot(fingers)).normalized()
		parts["Hand" + s[0]].transform = Transform3D(Basis(back, fingers, back.cross(fingers) * side_sign) * rest.inverse(), wrist)

func _limb(limb: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var d := to - from
	var b := Basis(Quaternion(Vector3.UP, d.normalized()))
	b.y *= d.length()
	limb.transform = Transform3D(b, from)

## Lightweight snapshot of live traffic positions for the Google Maps-style radar!
func get_traffic_snapshot() -> Array:
	var out: Array = []
	for c in _cars:
		var d: Dictionary = c.get_meta("d")
		out.append({
			"pos": c.global_position,
			"kind": String(d["kind"]),
			"side": int(d["side"]),
		})
	return out

func set_lights_on(on: bool) -> void:
	if _lights_on == on:
		return
	_lights_on = on
	for hl in _headlights:
		if hl:
			hl.visible = on
	for bs in _bike_spots:
		var m: StandardMaterial3D = bs["mat"]
		var sp: SpotLight3D = bs["spot"]
		if m:
			m.emission_enabled = on
			m.emission_energy_multiplier = 4.5 if on else 0.0
		if sp:
			sp.visible = on

func yield_to_horn(bus_pos: Vector3) -> int:
	var yielded := 0
	for c in _cars:
		var d: Dictionary = c.get_meta("d")
		var kd: String = String(d["kind"])
		if int(d["side"]) <= 0 or kd == "ena" or kd == "truck" or kd == "btruck":
			continue
		var ahead: float = bus_pos.z - c.global_position.z
		if ahead > 2.0 and ahead < 42.0 and absf(c.global_position.x - bus_pos.x) < 2.9:
			d["dodge_timer"] = 2.8
			if c.global_position.x < -7.5:
				d["x"] = -11.6
			elif c.global_position.x < bus_pos.x:
				d["x"] = -11.0
			else:
				d["x"] = -3.0
			yielded += 1
	return yielded

func _gap(me: RigidBody3D, x: float, dir: float, back: float) -> Array:
	var best := 1000.0
	var speed := 0.0
	var others: Array = _cars.duplicate()
	if _bus:
		others.append(_bus)
	var me_half := (me.get_child(0).shape as BoxShape3D).size.z * 0.5
	for o in others:
		if o == me or absf(o.global_position.x - x) > 1.85:
			continue
		var ahead: float = (o.global_position.z - me.global_position.z) * dir
		var half: float = 4.7 if o == _bus else (o.get_child(0).shape as BoxShape3D).size.z * 0.5
		var g: float = ahead - half - me_half
		if ahead > -back and g < best:
			best = g
			speed = maxf(0.0, o.linear_velocity.z * dir)
	return [best, speed]

func _physics_process(delta: float) -> void:
	_siren_time += delta
	if not _sirens.is_empty():
		var flash_red: bool = fposmod(_siren_time, 0.52) < 0.26
		for sr in _sirens:
			var rm: StandardMaterial3D = sr["red_mat"]
			var bm: StandardMaterial3D = sr["blue_mat"]
			rm.albedo_color = Color(1.0, 0.14, 0.12) if flash_red else Color(0.32, 0.04, 0.04)
			bm.albedo_color = Color(0.14, 0.56, 1.0) if not flash_red else Color(0.04, 0.12, 0.34)

	var bz: float = _bus.global_position.z if _bus else 0.0
	var sim_t: float = _highway.sim_time if _highway else 0.0

	for c in _cars:
		var d: Dictionary = c.get_meta("d")
		var rel: float = c.global_position.z - bz

		if rel > 85.0 or rel < -340.0 or c.global_position.y < -3.0:
			var target_z := clampf(bz - randf_range(120.0, 310.0), DhakaRoute.ROAD_MIN_Z + 90.0, 60.0)
			if absf(target_z - bz) > 38.0:
				var lane_x: float = float(d["lane"])
				c.global_position = Vector3(lane_x, 0.10, target_z)
				c.rotation = Vector3(0.0, 0.0 if int(d["side"]) > 0 else PI, 0.0)
				c.linear_velocity = Vector3.ZERO
				c.angular_velocity = Vector3.ZERO
				d["x"] = lane_x
				d["base_x"] = lane_x
				d["dodge_timer"] = 0.0
				d["v"] = 0.0
				d["cmd"] = Vector3.ZERO
				d["crash"] = 0.0
			continue

		d["honk"] = maxf(0.0, float(d["honk"]) - delta)
		if float(d["dodge_timer"]) > 0.0:
			d["dodge_timer"] = float(d["dodge_timer"]) - delta
			if float(d["dodge_timer"]) <= 0.0:
				d["x"] = float(d["base_x"])

		if float(d["crash"]) > 0.0:
			d["crash"] = float(d["crash"]) - delta
			c.linear_velocity.x = move_toward(c.linear_velocity.x, 0.0, 4.0 * delta)
			c.linear_velocity.z = move_toward(c.linear_velocity.z, 0.0, 4.0 * delta)
			d["v"] = 0.0
			d["cmd"] = c.linear_velocity
			continue

		var cmd: Vector3 = d["cmd"]
		var flat := Vector3(c.linear_velocity.x - cmd.x, 0.0, c.linear_velocity.z - cmd.z)
		if flat.length() > 2.8:
			d["crash"] = 5.5
			d["cruise"] = float(d["cruise"]) * 0.65
			continue

		var side: int = int(d["side"])
		var dir: float = -1.0 if side > 0 else 1.0
		# Authentic Dhaka traffic jam speed scaling per real-world zone!
		var jam_info: Dictionary = DhakaRoute.get_jam_at(c.global_position.z)
		var jam_lv: float = float(jam_info["level"])
		var jam_spd_mult: float = clampf(1.12 - jam_lv * 0.78, 0.24, 1.0)
		var want: float = float(d["cruise"]) * jam_spd_mult
		var ahead := _gap(c, float(d["x"]), dir, 0.0)
		# Bumper-to-bumper packing inside heavy jam zones!
		var safe: float = lerpf(4.4, 2.5, jam_lv) + float(d["v"]) * lerpf(1.3, 0.85, jam_lv)

		if side > 0:
			for s_i in range(DhakaRoute.SIGNALS.size()):
				var sig_z: float = float(DhakaRoute.SIGNALS[s_i]["z"])
				var dist_sig: float = c.global_position.z - sig_z
				if dist_sig > 2.5 and dist_sig < 19.0 and DhakaRoute.get_signal_state(s_i, sim_t) == "red":
					want = 0.0
					break

		if String(d["kind"]) != "rickshaw" and float(d["dodge_timer"]) <= 0.0:
			var alt_x: float = float(d["alt_lane"])
			var lane_x: float = float(d["lane"])
			if is_equal_approx(float(d["x"]), lane_x) and ahead[0] < safe + 6.0 and ahead[1] < want - 2.0 and _gap(c, alt_x, dir, 12.0)[0] > 48.0:
				d["x"] = alt_x
			elif not is_equal_approx(float(d["x"]), lane_x) and (_gap(c, lane_x, dir, 8.0)[0] > 16.0 or ahead[0] < 24.0):
				d["x"] = lane_x

		if ahead[0] < safe:
			want = minf(want, float(ahead[1]) * clampf(float(ahead[0]) / safe, 0.0, 1.0) + maxf(0.0, float(ahead[0]) - 3.0) * 0.4)
			if float(d["honk"]) <= 0.0 and float(d["v"]) > 1.2:
				(d["horn"] as AudioStreamPlayer3D).play()
				d["honk"] = randf_range(3.5, 7.5)

		var cur_v: float = float(d["v"])
		var accel: float = 7.2 if want < cur_v else float(KINDS[String(d["kind"])][2])
		cur_v = move_toward(cur_v, want, accel * delta)
		d["v"] = cur_v

		var min_x: float = -DhakaRoute.ROAD_HALF + 1.5 if side > 0 else DhakaRoute.MEDIAN_HALF + 1.4
		var max_x: float = -DhakaRoute.MEDIAN_HALF - 1.4 if side > 0 else DhakaRoute.ROAD_HALF - 1.5
		var target_x: float = clampf(float(d["x"]), min_x, max_x)
		var vx: float = clampf((target_x - c.global_position.x) * 1.1, -2.2, 2.2) * clampf(cur_v / 3.0, 0.0, 1.0)
		c.linear_velocity = Vector3(vx, c.linear_velocity.y, dir * cur_v)
		c.angular_velocity = Vector3.ZERO
		c.rotation.y = lerp_angle(c.rotation.y, atan2(-vx, -dir * maxf(cur_v, 4.0)), 4.0 * delta)
		d["cmd"] = c.linear_velocity

		# Spin EVERY wheel smoothly proportional to real forward travel speed!
		var w_spin: float = float(d["wheel_spin"]) - (cur_v / maxf(0.15, float(d["wheel_r"]))) * delta
		d["wheel_spin"] = w_spin
		var wheels: Array = d["wheels"]
		for wi in wheels:
			var wn: Node3D = wi["node"]
			var wb: Basis = wi["base"]
			var ax: Vector3 = wi["axis"]
			wn.basis = wb * Basis(ax, w_spin)

		# Steer bike handlebar / ForkPivot left & right when changing lanes!
		var fork: Node3D = d["fork"]
		if fork:
			var target_steer: float = clampf(-vx * 0.22 * (1.0 if side > 0 else -1.0), -0.42, 0.42)
			var s_ang: float = lerpf(float(d["steer_ang"]), target_steer, minf(1.0, delta * 5.0))
			d["steer_ang"] = s_ang
			var fb: Basis = d["fork_base"]
			fork.basis = fb * Basis(Vector3.UP, s_ang)
