extends Node3D
## AI traffic: lane keeping, overtaking, horn, knock-about on impact.

const LANE := -2.5 # keep left, as in Bangladesh
# mass kg, cruise km/h, accel m/s2, model yaw deg, length m, horn pitch
const KINDS := {
	"rickshaw": [200.0, 11.0, 0.5, 180.0, 2.5, 2.1],
	"cng": [550.0, 36.0, 1.4, 90.0, 2.6, 1.5],
	"car": [1200.0, 62.0, 2.4, 180.0, 4.4, 1.15],
	"corx": [1200.0, 60.0, 2.3, 180.0, 4.4, 1.2],
	"e180": [1300.0, 66.0, 2.6, 180.0, 4.6, 1.1],
	"cross": [1500.0, 68.0, 2.7, 180.0, 4.5, 1.05],
	"police": [2100.0, 56.0, 2.0, 90.0, 5.2, 1.3],
	"fuso": [4500.0, 46.0, 1.1, 180.0, 5.9, 0.9],
	"btruck": [12000.0, 42.0, 0.8, 180.0, 8.5, 0.75],
	"truck": [15000.0, 44.0, 0.7, 180.0, 13.7, 0.7],
	"ena": [11000.0, 58.0, 1.0, 180.0, 12.0, 0.85],
}
# Seated rider per vehicle: hip position and hand height/reach
const RIDERS := {
	"rickshaw": [Vector3(0.0, 0.92, -0.02), Vector3(0.22, 1.05, -0.52)],
	"cng": [Vector3(0.0, 0.62, -0.45), Vector3(0.2, 0.95, -0.88)],
	"car": [Vector3(0.38, 0.68, -0.05), Vector3(0.17, 0.95, -0.5)],
	"corx": [Vector3(0.38, 0.68, -0.05), Vector3(0.17, 0.95, -0.5)],
	"e180": [Vector3(0.38, 0.68, -0.05), Vector3(0.17, 0.95, -0.5)],
	"cross": [Vector3(0.4, 0.8, -0.05), Vector3(0.17, 1.07, -0.5)],
	"police": [Vector3(0.42, 0.95, -0.5), Vector3(0.17, 1.22, -0.95)],
}

var _cars: Array[RigidBody3D] = []
var _bus: Node3D
var _driver: Node3D
var _horn: AudioStream

func _ready() -> void:
	_bus = get_parent().get_parent().get_node_or_null("ThikanaBus")
	_driver = (load("res://assets/models/driver.glb") as PackedScene).instantiate()
	_horn = load("res://assets/audio/horn.wav")
	var plan := [["rickshaw", 1, -28.0], ["cng", 1, -55.0], ["car", -1, -80.0], ["truck", -1, -160.0],
		["corx", 1, -120.0], ["cng", -1, -45.0], ["rickshaw", -1, -100.0], ["btruck", 1, -175.0], ["e180", 1, 35.0],
		["ena", -1, -260.0], ["police", -1, -30.0], ["fuso", 1, -230.0], ["cross", -1, -210.0]]
	for p in plan:
		_spawn(p[0], p[1], p[2])
	_driver.free()

func _spawn(kind: String, side: int, z: float) -> void:
	var k: Array = KINDS[kind]
	var body := RigidBody3D.new()
	body.mass = k[0]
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
	model.rotation_degrees.y = k[3]
	body.add_child(model)
	# Source models have arbitrary origins: centre them with the wheels on the ground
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
	# Scale to the real vehicle length
	var ratio: float = k[4] / bounds.size.z
	model.scale = Vector3.ONE * ratio
	model.position = -Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * ratio
	box.size = bounds.size * ratio
	shape.position.y = box.size.y * 0.5
	if RIDERS.has(kind):
		_seat_rider(body, RIDERS[kind][0], RIDERS[kind][1])
	var horn := AudioStreamPlayer3D.new()
	horn.stream = _horn
	horn.pitch_scale = k[5]
	horn.max_distance = 80.0
	body.add_child(horn)
	var lane := LANE * side + (signf(LANE * side) * 1.4 if kind == "rickshaw" else 0.0)
	body.position = Vector3(lane, 0.1, z)
	body.rotation.y = 0.0 if side > 0 else PI
	body.set_meta("d", {"kind": kind, "side": side, "lane": lane, "x": lane, "v": 0.0,
		"cmd": Vector3.ZERO, "crash": 0.0, "honk": 0.0, "horn": horn, "cruise": k[1] / 3.6 * randf_range(0.9, 1.1)})
	add_child(body)
	_cars.append(body)

func _seat_rider(body: Node3D, hip: Vector3, grip: Vector3) -> void:
	var origin := hip + Vector3(0.0, 0.04, 0.0)
	var parts := {}
	for n in ["Body", "Head", "UpperR", "ForeR", "HandR", "UpperL", "ForeL", "HandL"]:
		var m := MeshInstance3D.new()
		m.mesh = (_driver.find_child(n, true, false) as MeshInstance3D).mesh
		m.visibility_range_end = 90.0
		body.add_child(m)
		parts[n] = m
	parts["Body"].position = origin
	parts["Head"].position = origin
	for s in [["R", 1.0], ["L", -1.0]]:
		var shoulder := origin + Vector3(s[1] * 0.2, 0.48, 0.02)
		var wrist := Vector3(hip.x + s[1] * grip.x, grip.y, grip.z)
		var elbow := shoulder.lerp(wrist, 0.5) + Vector3(s[1] * 0.08, -0.1, 0.0)
		_limb(parts["Upper" + s[0]], shoulder, elbow)
		_limb(parts["Fore" + s[0]], elbow, wrist)
		var fingers := (wrist - elbow).normalized()
		var rest := Basis(Vector3(s[1], 0, 0), Vector3.DOWN, Vector3.FORWARD)
		var back := Vector3(s[1], 0.6, 0.0)
		back = (back - fingers * back.dot(fingers)).normalized()
		parts["Hand" + s[0]].transform = Transform3D(Basis(back, fingers, back.cross(fingers) * s[1]) * rest.inverse(), wrist)

func _limb(limb: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var d := to - from
	var b := Basis(Quaternion(Vector3.UP, d.normalized()))
	b.y *= d.length()
	limb.transform = Transform3D(b, from)

## Gap to the nearest vehicle ahead (and a little behind) near lane x.
func _gap(me: RigidBody3D, x: float, dir: float, back: float) -> Array:
	var best := 1000.0
	var speed := 0.0
	var others: Array = _cars.duplicate()
	if _bus:
		others.append(_bus)
	for o in others:
		if o == me or absf(o.global_position.x - x) > 1.8:
			continue
		var ahead: float = (o.global_position.z - me.global_position.z) * dir
		var half: float = 4.7 if o == _bus else (o.get_child(0).shape as BoxShape3D).size.z * 0.5
		var g: float = ahead - half - (me.get_child(0).shape as BoxShape3D).size.z * 0.5
		if ahead > -back and g < best:
			best = g
			speed = maxf(0.0, (o.linear_velocity.z) * dir)
	return [best, speed]

func _physics_process(delta: float) -> void:
	var bz: float = _bus.global_position.z if _bus else 0.0
	for c in _cars:
		var d: Dictionary = c.get_meta("d")
		var rel: float = c.global_position.z - bz
		if rel > 140.0 or rel < -320.0 or c.global_position.y < -3.0:
			var z := clampf(bz - randf_range(120.0, 300.0), -1100.0, 40.0)
			if absf(z - bz) > 40.0:
				c.global_position = Vector3(d.lane, 0.1, z)
				c.rotation = Vector3(0.0, 0.0 if d.side > 0 else PI, 0.0)
				c.linear_velocity = Vector3.ZERO
				c.angular_velocity = Vector3.ZERO
				d.x = d.lane
				d.v = 0.0
				d.cmd = Vector3.ZERO
				d.crash = 0.0
			continue
		d.honk = maxf(0.0, d.honk - delta)
		if d.crash > 0.0: # hit: pure physics until the driver recovers
			d.crash -= delta
			c.linear_velocity.x = move_toward(c.linear_velocity.x, 0.0, 4.0 * delta)
			c.linear_velocity.z = move_toward(c.linear_velocity.z, 0.0, 4.0 * delta)
			d.v = 0.0
			d.cmd = c.linear_velocity
			continue
		var flat := Vector3(c.linear_velocity.x - d.cmd.x, 0.0, c.linear_velocity.z - d.cmd.z)
		if flat.length() > 2.5:
			d.crash = 6.0
			d.cruise *= 0.6 # damaged vehicles stay slower
			continue
		var dir := -1.0 if d.side > 0 else 1.0
		var want: float = d.cruise
		var ahead := _gap(c, d.x, dir, 0.0)
		var safe: float = 4.0 + d.v * 1.3
		if d.kind != "rickshaw":
			var other: float = -d.lane
			# Overtake if the other lane is clear, come back once the own lane is
			if d.x == d.lane and ahead[0] < safe + 6.0 and ahead[1] < want - 2.0 and _gap(c, other, dir, 12.0)[0] > 90.0:
				d.x = other
			elif d.x != d.lane and (_gap(c, d.lane, dir, 8.0)[0] > 15.0 or ahead[0] < 40.0):
				d.x = d.lane
			# Does not like being overtaken
			if _bus and absf(rel) < 9.0 and absf(_bus.global_position.x - c.global_position.x) > 2.5 and _bus.linear_velocity.z * dir > 3.0:
				want *= 1.2
		if ahead[0] < safe:
			want = minf(want, ahead[1] * clampf(ahead[0] / safe, 0.0, 1.0) + maxf(0.0, ahead[0] - 3.0) * 0.4)
			if d.honk <= 0.0 and d.v > 1.0:
				(d.horn as AudioStreamPlayer3D).play()
				d.honk = randf_range(3.0, 7.0)
		d.v = move_toward(d.v, want, (7.0 if want < d.v else KINDS[d.kind][2]) * delta)
		var vx := clampf((d.x - c.global_position.x) * 0.9, -2.0, 2.0) * clampf(d.v / 3.0, 0.0, 1.0)
		c.linear_velocity = Vector3(vx, c.linear_velocity.y, dir * d.v)
		c.angular_velocity = Vector3.ZERO
		c.rotation.y = lerp_angle(c.rotation.y, atan2(-vx, -dir * maxf(d.v, 4.0)), 4.0 * delta)
		d.cmd = c.linear_velocity
