extends Node3D
class_name NPCManager

## Manages all 9-part articulated HUMAN NPCs (real knees, elbows, torso twist & hip bob!):
## - 20 walking sidewalk pedestrians with smooth natural human gait
## - Waiting passengers at all 5 Dhaka bus stops
## - Authentic MALE Bus Helper (npc_helper.glb — NPC 01: cap, grey shirt, dark jeans):
##     * SITS calmly inside the bus while driving (never waves randomly!)
##     * At a bus stop when door opens: FIRST steps down onto the road beside the door,
##       turns toward waiting passengers, waves to call them in, waits until they board,
##       then climbs back onto the bus and sits back down!
## - Up to 12 real seated passengers visible inside Thikana_Express_bus.glb

const NPC_PATHS: Array[String] = [
	"res://assets/models/npcs/npc_01.glb",
	"res://assets/models/npcs/npc_02.glb",
	"res://assets/models/npcs/npc_03.glb",
	"res://assets/models/npcs/npc_04.glb",
	"res://assets/models/npcs/npc_05.glb",
	"res://assets/models/npcs/npc_06.glb",
]
const HELPER_PATH: String = "res://assets/models/npcs/npc_helper.glb"

# Bus local coordinates (front = -Z, door = left front -X)
const BUS_DOOR_LOCAL: Vector3 = Vector3(-1.42, 0.22, -4.18)
const BUS_INSIDE_STEP_LOCAL: Vector3 = Vector3(-0.78, 0.72, -3.55)
const HELPER_SEAT_LOCAL: Vector3 = Vector3(-0.90, 0.56, -3.12) # Seated calm inside near front door!
const HELPER_ROAD_LOCAL: Vector3 = Vector3(-1.82, 0.04, -3.95) # Stands outside calling passengers

const SEAT_LOCAL_POSITIONS: Array[Vector3] = [
	Vector3(-0.84, 0.56, -2.05),
	Vector3( 0.84, 0.56, -2.05),
	Vector3(-0.84, 0.56, -1.05),
	Vector3( 0.84, 0.56, -1.05),
	Vector3(-0.84, 0.56, -0.05),
	Vector3( 0.84, 0.56, -0.05),
	Vector3(-0.84, 0.56,  0.95),
	Vector3( 0.84, 0.56,  0.95),
	Vector3(-0.84, 0.56,  1.95),
	Vector3( 0.84, 0.56,  1.95),
	Vector3(-0.84, 0.56,  2.95),
	Vector3( 0.84, 0.56,  2.95),
]

var _npc_scenes: Array[PackedScene] = []
var _helper_scene: PackedScene
var _bus: BusController

var _walkers: Array[Dictionary] = []
var _stop_npcs: Array[Array] = []
var _boarding_npcs: Array[Dictionary] = []
var _seated_npcs: Array[Dictionary] = []
var _helper: Dictionary = {}
var _helper_state: String = "seated" # "seated" | "step_down" | "calling" | "climbing_in"
var _helper_t: float = 0.0
var _helper_call_timer: float = 0.0
var _anim_time: float = 0.0

func _ready() -> void:
	for p in NPC_PATHS:
		_npc_scenes.append(load(p) as PackedScene)
	_helper_scene = load(HELPER_PATH) as PackedScene
	_bus = get_parent().get_parent().get_node_or_null("ThikanaBus") as BusController

	_spawn_sidewalk_walkers()
	_spawn_stop_passengers()
	if _bus:
		_spawn_bus_helper()
		_reset_seated_passengers(6)

func _make_npc(scene: PackedScene, parent: Node3D) -> Dictionary:
	var root := scene.instantiate() as Node3D
	parent.add_child(root)
	return {
		"root": root,
		"torso": root.find_child("Torso", true, false) as Node3D,
		"arm_l": root.find_child("ArmL", true, false) as Node3D,
		"fore_l": root.find_child("ForeL", true, false) as Node3D,
		"arm_r": root.find_child("ArmR", true, false) as Node3D,
		"fore_r": root.find_child("ForeR", true, false) as Node3D,
		"thigh_l": root.find_child("ThighL", true, false) as Node3D,
		"shin_l": root.find_child("ShinL", true, false) as Node3D,
		"thigh_r": root.find_child("ThighR", true, false) as Node3D,
		"shin_r": root.find_child("ShinR", true, false) as Node3D,
		"base_y": 0.0,
		"phase": randf() * TAU,
	}

## Natural human walking biomechanics:
## - Hip/thigh swing ±0.40 rad
## - Knee flexion ONLY backwards during swing & push-off (never hyperextended!)
## - Counter-swinging arms with natural bent elbows
## - Subtle forward torso lean, shoulder counter-twist & soft double-frequency vertical bob
func _apply_human_walk(npc: Dictionary, phase: float, weight: float) -> void:
	var root: Node3D = npc["root"]
	var torso: Node3D = npc["torso"]
	var arm_l: Node3D = npc["arm_l"]
	var fore_l: Node3D = npc["fore_l"]
	var arm_r: Node3D = npc["arm_r"]
	var fore_r: Node3D = npc["fore_r"]
	var thigh_l: Node3D = npc["thigh_l"]
	var shin_l: Node3D = npc["shin_l"]
	var thigh_r: Node3D = npc["thigh_r"]
	var shin_r: Node3D = npc["shin_r"]

	var s: float = sin(phase)
	var s2: float = sin(phase * 2.0)

	# Thighs swing smoothly forward (+X) and back (-X)
	if thigh_l:
		thigh_l.rotation = Vector3(s * 0.40 * weight, 0.0, 0.0)
	if thigh_r:
		thigh_r.rotation = Vector3(-s * 0.40 * weight, 0.0, 0.0)

	# Real knees bend ONLY backwards (-X): strongest during forward swing lift!
	var knee_l: float = -(0.06 + maxf(0.0, sin(phase - 0.85)) * 0.62) * weight
	var knee_r: float = -(0.06 + maxf(0.0, sin(phase + PI - 0.85)) * 0.62) * weight
	if shin_l:
		shin_l.rotation = Vector3(knee_l, 0.0, 0.0)
	if shin_r:
		shin_r.rotation = Vector3(knee_r, 0.0, 0.0)

	# Arms counter-swing opposite legs with natural soft elbow bend
	if arm_l:
		arm_l.rotation = Vector3(-s * 0.28 * weight, 0.0, 0.04)
	if arm_r:
		arm_r.rotation = Vector3(s * 0.28 * weight, 0.0, -0.04)
	if fore_l:
		fore_l.rotation = Vector3((0.16 + maxf(0.0, -s) * 0.24) * weight, 0.0, 0.0)
	if fore_r:
		fore_r.rotation = Vector3((0.16 + maxf(0.0, s) * 0.24) * weight, 0.0, 0.0)

	# Torso natural posture: slight forward lean + counter-yaw shoulder twist
	if torso:
		torso.rotation = Vector3(0.045 * weight, -s * 0.065 * weight, s * 0.018 * weight)

	# Soft double-frequency bounce (feet stay planted, never hopping!)
	root.position.y = float(npc["base_y"]) + (0.018 * (s2 * 0.5 + 0.5)) * weight

func _apply_idle_pose(npc: Dictionary, breath: float) -> void:
	var torso: Node3D = npc["torso"]
	var arm_l: Node3D = npc["arm_l"]
	var fore_l: Node3D = npc["fore_l"]
	var arm_r: Node3D = npc["arm_r"]
	var fore_r: Node3D = npc["fore_r"]
	var thigh_l: Node3D = npc["thigh_l"]
	var shin_l: Node3D = npc["shin_l"]
	var thigh_r: Node3D = npc["thigh_r"]
	var shin_r: Node3D = npc["shin_r"]

	if thigh_l: thigh_l.rotation = Vector3(0.02, 0.03, 0.0)
	if thigh_r: thigh_r.rotation = Vector3(-0.02, -0.03, 0.0)
	if shin_l: shin_l.rotation = Vector3(-0.03, 0.0, 0.0)
	if shin_r: shin_r.rotation = Vector3(-0.03, 0.0, 0.0)
	if arm_l: arm_l.rotation = Vector3(0.04, 0.0, 0.05)
	if arm_r: arm_r.rotation = Vector3(0.04, 0.0, -0.05)
	if fore_l: fore_l.rotation = Vector3(0.14, 0.0, 0.0)
	if fore_r: fore_r.rotation = Vector3(0.14, 0.0, 0.0)
	if torso: torso.rotation = Vector3(0.01 + breath * 0.012, 0.0, 0.0)

func _apply_seated_pose(npc: Dictionary) -> void:
	var torso: Node3D = npc["torso"]
	var arm_l: Node3D = npc["arm_l"]
	var fore_l: Node3D = npc["fore_l"]
	var arm_r: Node3D = npc["arm_r"]
	var fore_r: Node3D = npc["fore_r"]
	var thigh_l: Node3D = npc["thigh_l"]
	var shin_l: Node3D = npc["shin_l"]
	var thigh_r: Node3D = npc["thigh_r"]
	var shin_r: Node3D = npc["shin_r"]

	# Proper 90-degree bent knees & hands resting calmly on lap!
	if thigh_l: thigh_l.rotation = Vector3(1.46, 0.05, 0.0)
	if shin_l: shin_l.rotation = Vector3(-1.46, 0.0, 0.0)
	if thigh_r: thigh_r.rotation = Vector3(1.46, -0.05, 0.0)
	if shin_r: shin_r.rotation = Vector3(-1.46, 0.0, 0.0)
	if arm_l: arm_l.rotation = Vector3(0.28, 0.0, 0.08)
	if fore_l: fore_l.rotation = Vector3(0.58, 0.0, 0.0)
	if arm_r: arm_r.rotation = Vector3(0.28, 0.0, -0.08)
	if fore_r: fore_r.rotation = Vector3(0.58, 0.0, 0.0)
	if torso: torso.rotation = Vector3(-0.02, 0.0, 0.0)

func _spawn_sidewalk_walkers() -> void:
	for i in range(20):
		var side_sign: float = -1.0 if (i % 2 == 0) else 1.0
		var wx: float = (-17.5 - randf() * 1.4) if side_sign < 0.0 else (15.5 + randf() * 2.2)
		var wz: float = -10.0 - float(i) * 26.0 - randf() * 12.0
		var dir: float = -1.0 if (i % 3 != 0) else 1.0
		var sc: PackedScene = _npc_scenes[i % _npc_scenes.size()]
		var npc := _make_npc(sc, self)
		var root: Node3D = npc["root"]
		root.position = Vector3(wx, 0.22, wz)
		root.rotation.y = 0.0 if dir < 0.0 else PI
		npc["base_y"] = 0.22
		npc["lane_x"] = wx
		npc["dir"] = dir
		# Realistic human walking speed (1.15 - 1.55 m/s)
		npc["speed"] = 1.15 + randf() * 0.40
		npc["side"] = side_sign
		_walkers.append(npc)

func _spawn_stop_passengers() -> void:
	_stop_npcs.clear()
	for idx in range(DhakaRoute.STOPS.size()):
		var group: Array = []
		if idx == 0:
			_stop_npcs.append(group)
			continue
		var st: Dictionary = DhakaRoute.STOPS[idx]
		var sz: float = float(st["z"])
		var count: int = mini(6, int(st["pax_wait"]))
		for p_i in range(count):
			var sc: PackedScene = _npc_scenes[(idx + p_i) % _npc_scenes.size()]
			var npc := _make_npc(sc, self)
			var root: Node3D = npc["root"]
			var home := Vector3(-14.4, 0.22, sz - 3.6 + float(p_i) * 1.42)
			root.position = home
			root.rotation.y = -PI * 0.5 # face road (+X toward stopped bus)
			npc["base_y"] = 0.22
			npc["home"] = home
			npc["stop_idx"] = idx
			npc["boarded"] = false
			_apply_idle_pose(npc, 0.0)
			group.append(npc)
		_stop_npcs.append(group)

func _spawn_bus_helper() -> void:
	if _helper_scene == null or _bus == null:
		return
	# Authentic MALE Dhaka bus helper (NPC 01: cap, grey shirt, dark jeans, sneakers!)
	_helper = _make_npc(_helper_scene, _bus)
	var h_root: Node3D = _helper["root"]
	h_root.position = HELPER_SEAT_LOCAL
	h_root.rotation = Vector3.ZERO # Seated calmly facing forward inside the bus!
	_helper["base_y"] = HELPER_SEAT_LOCAL.y
	_helper_state = "seated"
	_apply_seated_pose(_helper)

func _reset_seated_passengers(initial_count: int) -> void:
	for s_npc in _seated_npcs:
		var r: Node3D = s_npc["root"]
		if r:
			r.queue_free()
	_seated_npcs.clear()

	if _bus == null:
		return
	for i in range(SEAT_LOCAL_POSITIONS.size()):
		var sc: PackedScene = _npc_scenes[i % _npc_scenes.size()]
		var npc := _make_npc(sc, _bus)
		var root: Node3D = npc["root"]
		root.position = SEAT_LOCAL_POSITIONS[i]
		root.rotation = Vector3.ZERO
		npc["base_y"] = SEAT_LOCAL_POSITIONS[i].y
		_apply_seated_pose(npc)
		root.visible = (i < initial_count)
		_seated_npcs.append(npc)

func _reveal_next_seat() -> void:
	for npc in _seated_npcs:
		var root: Node3D = npc["root"]
		if root and not root.visible:
			root.visible = true
			return

# --- Public API called by GameManager ---

func start_boarding(stop_idx: int) -> void:
	if stop_idx <= 0 or stop_idx >= _stop_npcs.size() or _bus == null:
		return

	# Helper FIRST steps down off the bus to call passengers!
	_helper_state = "step_down"
	_helper_t = 0.0
	_helper_call_timer = 0.0

	var group: Array = _stop_npcs[stop_idx]
	for i in range(group.size()):
		var npc: Dictionary = group[i]
		if bool(npc["boarded"]):
			continue
		npc["boarded"] = true
		# Passengers wait ~0.85s while helper steps down and waves, THEN walk up one-by-one!
		npc["delay"] = 0.85 + float(i) * 0.28
		npc["climb_t"] = 0.0
		npc["stage"] = "walk"
		_boarding_npcs.append(npc)

func reset_all(initial_seated: int = 6) -> void:
	_boarding_npcs.clear()
	_helper_state = "seated"
	_helper_t = 0.0
	if not _helper.is_empty():
		var h_root: Node3D = _helper["root"]
		h_root.position = HELPER_SEAT_LOCAL
		h_root.rotation = Vector3.ZERO
		_helper["base_y"] = HELPER_SEAT_LOCAL.y
		_apply_seated_pose(_helper)
	for idx in range(1, _stop_npcs.size()):
		var group: Array = _stop_npcs[idx]
		for npc in group:
			var root: Node3D = npc["root"]
			root.visible = true
			root.position = npc["home"]
			root.rotation.y = -PI * 0.5
			npc["boarded"] = false
			_apply_idle_pose(npc, 0.0)
	_reset_seated_passengers(initial_seated)

func _process(delta: float) -> void:
	_anim_time += delta
	var bz: float = _bus.global_position.z if _bus else 0.0

	# 1. Sidewalk pedestrians with natural human stride matched to speed (no skating!)
	for npc in _walkers:
		var root: Node3D = npc["root"]
		var dir: float = float(npc["dir"])
		var spd: float = float(npc["speed"])
		root.position.z += dir * spd * delta
		# Cycle speed calibrated to 1.35m stride -> completely natural cadence!
		var ph: float = float(npc["phase"]) + delta * spd * 3.1
		npc["phase"] = ph
		_apply_human_walk(npc, ph, 1.0)

		var rel: float = root.position.z - bz
		if rel > 75.0 or rel < -290.0:
			root.position.z = clampf(bz - randf_range(65.0, 260.0), DhakaRoute.ROAD_MIN_Z + 80.0, 40.0)
			root.position.x = float(npc["lane_x"])

	# 2. Calm standing breathing at bus stops
	for idx in range(1, _stop_npcs.size()):
		var group: Array = _stop_npcs[idx]
		for npc in group:
			if bool(npc["boarded"]):
				continue
			var root: Node3D = npc["root"]
			if absf(root.position.z - bz) < 110.0:
				var breath: float = sin(_anim_time * 1.9 + float(npc["phase"]))
				_apply_idle_pose(npc, breath)

	# 3. Boarding sequence: passengers walk AFTER helper steps down & calls them!
	if _bus and not _boarding_npcs.is_empty():
		var door_world: Vector3 = _bus.to_global(BUS_DOOR_LOCAL)
		var step_inside: Vector3 = _bus.to_global(BUS_INSIDE_STEP_LOCAL)
		var remaining: Array[Dictionary] = []
		for npc in _boarding_npcs:
			var d_wait: float = float(npc["delay"])
			if d_wait > 0.0:
				npc["delay"] = d_wait - delta
				remaining.append(npc)
				continue
			var root: Node3D = npc["root"]
			var stage: String = String(npc["stage"])
			if stage == "walk":
				var to_door: Vector3 = Vector3(door_world.x - root.position.x, 0.0, door_world.z - root.position.z)
				var dist: float = to_door.length()
				if dist < 0.35:
					npc["stage"] = "climb"
					npc["climb_from"] = root.position
					npc["climb_t"] = 0.0
				else:
					var dir_v: Vector3 = to_door / dist
					var w_spd: float = 1.65
					root.position += dir_v * minf(dist, w_spd * delta)
					root.rotation.y = lerp_angle(root.rotation.y, atan2(-dir_v.x, -dir_v.z), minf(1.0, delta * 7.0))
					var ph2: float = float(npc["phase"]) + delta * w_spd * 3.4
					npc["phase"] = ph2
					_apply_human_walk(npc, ph2, 1.0)
				remaining.append(npc)
			elif stage == "climb":
				var ct: float = float(npc["climb_t"]) + delta * 1.85
				npc["climb_t"] = ct
				var from_p: Vector3 = npc["climb_from"]
				root.position = from_p.lerp(step_inside, clampf(ct, 0.0, 1.0))
				var ph3: float = float(npc["phase"]) + delta * 5.0
				npc["phase"] = ph3
				_apply_human_walk(npc, ph3, 0.72)
				if ct >= 1.0:
					root.visible = false
					_reveal_next_seat()
				else:
					remaining.append(npc)
		_boarding_npcs = remaining

	# 4. Bus Helper state machine (sits calmly while driving -> steps down & calls at stop -> climbs back & sits!)
	if _bus and not _helper.is_empty():
		var h_root: Node3D = _helper["root"]
		var arm_r: Node3D = _helper["arm_r"]
		var fore_r: Node3D = _helper["fore_r"]
		var arm_l: Node3D = _helper["arm_l"]
		var fore_l: Node3D = _helper["fore_l"]
		var torso: Node3D = _helper["torso"]

		if _helper_state == "seated":
			h_root.position = h_root.position.lerp(HELPER_SEAT_LOCAL, minf(1.0, delta * 6.0))
			h_root.rotation.y = lerp_angle(h_root.rotation.y, 0.0, minf(1.0, delta * 5.0))
			_helper["base_y"] = HELPER_SEAT_LOCAL.y
			_apply_seated_pose(_helper)
			if torso:
				var bus_sway: float = sin(_anim_time * 2.4) * clampf(_bus.linear_velocity.length() / 16.0, 0.0, 1.0) * 0.025
				torso.rotation.z = bus_sway

		elif _helper_state == "step_down":
			_helper_t += delta / 0.85
			var t_dn: float = clampf(_helper_t, 0.0, 1.0)
			if t_dn < 0.45:
				var p1: float = t_dn / 0.45
				h_root.position = HELPER_SEAT_LOCAL.lerp(BUS_INSIDE_STEP_LOCAL, p1)
				h_root.rotation.y = lerp_angle(h_root.rotation.y, 0.55, minf(1.0, delta * 7.0))
			else:
				var p2: float = (t_dn - 0.45) / 0.55
				h_root.position = BUS_INSIDE_STEP_LOCAL.lerp(HELPER_ROAD_LOCAL, p2)
				h_root.rotation.y = lerp_angle(h_root.rotation.y, 1.38, minf(1.0, delta * 7.0))
			_helper["base_y"] = h_root.position.y
			var ph_h: float = float(_helper["phase"]) + delta * 6.2
			_helper["phase"] = ph_h
			_apply_human_walk(_helper, ph_h, 0.85)
			if t_dn >= 1.0:
				_helper_state = "calling"
				_helper_t = 0.0
				_helper_call_timer = 0.0

		elif _helper_state == "calling":
			_helper_call_timer += delta
			h_root.position = HELPER_ROAD_LOCAL
			_helper["base_y"] = HELPER_ROAD_LOCAL.y
			# Faces the waiting passengers on the left sidewalk (+PI/2)
			h_root.rotation.y = lerp_angle(h_root.rotation.y, PI * 0.5, minf(1.0, delta * 6.0))
			_apply_idle_pose(_helper, sin(_anim_time * 2.5))
			# Calls passengers politely with his right hand waving!
			if arm_r:
				arm_r.rotation = Vector3(1.15, 0.0, -0.35 + sin(_anim_time * 5.8) * 0.22)
			if fore_r:
				fore_r.rotation = Vector3(0.65 + sin(_anim_time * 5.8) * 0.25, 0.0, 0.0)
			if arm_l:
				arm_l.rotation = Vector3(0.08, 0.0, 0.08)
			if fore_l:
				fore_l.rotation = Vector3(0.22, 0.0, 0.0)
			# Once all passengers are inside (and min 2.2s elapsed), climb back on!
			if _boarding_npcs.is_empty() and _helper_call_timer > 2.2:
				_helper_state = "climbing_in"
				_helper_t = 0.0

		elif _helper_state == "climbing_in":
			_helper_t += delta / 0.85
			var t_up: float = clampf(_helper_t, 0.0, 1.0)
			if t_up < 0.55:
				var q1: float = t_up / 0.55
				h_root.position = HELPER_ROAD_LOCAL.lerp(BUS_INSIDE_STEP_LOCAL, q1)
				h_root.rotation.y = lerp_angle(h_root.rotation.y, -1.35, minf(1.0, delta * 7.0))
			else:
				var q2: float = (t_up - 0.55) / 0.45
				h_root.position = BUS_INSIDE_STEP_LOCAL.lerp(HELPER_SEAT_LOCAL, q2)
				h_root.rotation.y = lerp_angle(h_root.rotation.y, 0.0, minf(1.0, delta * 7.0))
			_helper["base_y"] = h_root.position.y
			var ph_h2: float = float(_helper["phase"]) + delta * 6.0
			_helper["phase"] = ph_h2
			_apply_human_walk(_helper, ph_h2, 0.82)
			if t_up >= 1.0:
				_helper_state = "seated"
				h_root.position = HELPER_SEAT_LOCAL
				h_root.rotation = Vector3.ZERO
				_helper["base_y"] = HELPER_SEAT_LOCAL.y
				_apply_seated_pose(_helper)

	# 5. Subtle natural sway for seated passengers inside the moving bus
	if _bus:
		var sway: float = sin(_anim_time * 2.4) * clampf(_bus.linear_velocity.length() / 16.0, 0.0, 1.0) * 0.025
		for npc in _seated_npcs:
			var r: Node3D = npc["root"]
			if r and r.visible:
				var t_n: Node3D = npc["torso"]
				if t_n:
					t_n.rotation.z = sway
