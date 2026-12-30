extends Node3D
class_name NPCManager

## Manages all 9-part articulated HUMAN NPCs (real knees, elbows, torso twist & hip bob!):
## - 20 walking sidewalk pedestrians with smooth natural human gait
## - Waiting passengers at all 5 Dhaka bus stops
## - Authentic MALE Bus Helper (npc_helper.glb — NPC 01: cap, grey shirt, dark jeans):
##     * OPEN DOORWAY: stands on the doorway step holding the vertical grey grab pole,
##       leaning half his body out looking forward toward the road!
##     * At a bus stop: FIRST steps down onto the road, waves to waiting passengers,
##       waits while passengers climb the 3 real stairs & walk down the aisle to their seats,
##       then climbs back onto the doorway step & grabs the pole again!
## - Bus starts COMPLETELY EMPTY (0 passengers)! Every passenger boards realistically!

const NPC_PATHS: Array[String] = [
	"res://assets/models/npcs/npc_01.glb",
	"res://assets/models/npcs/npc_02.glb",
	"res://assets/models/npcs/npc_03.glb",
	"res://assets/models/npcs/npc_04.glb",
	"res://assets/models/npcs/npc_05.glb",
	"res://assets/models/npcs/npc_06.glb",
]
const HELPER_PATH: String = "res://assets/models/npcs/npc_helper.glb"

# Bus local coordinates (front = -Z, open doorway = left front -X)
const BUS_DOOR_FOOT_LOCAL: Vector3 = Vector3(-1.58, 0.04, -4.18)
const BUS_STEP1_LOCAL: Vector3 = Vector3(-1.24, 0.30, -4.08)
const BUS_STEP2_LOCAL: Vector3 = Vector3(-0.96, 0.56, -3.84)
const BUS_DECK_LOCAL: Vector3 = Vector3(-0.62, 0.72, -3.42)
const BUS_AISLE_ENTRY_LOCAL: Vector3 = Vector3(0.0, 0.62, -2.80)

# Authentic Dhaka local bus helper stance: standing on step behind grey grab pole, half-leaning out!
const HELPER_HANG_LOCAL: Vector3 = Vector3(-1.32, 0.32, -4.04)
const HELPER_ROAD_LOCAL: Vector3 = Vector3(-1.90, 0.04, -4.18)

# 12 real passenger seats inside Thikana_Express_bus.glb (hips sit cleanly on seat cushion!)
const SEAT_LOCAL_POSITIONS: Array[Vector3] = [
	Vector3(-0.82, 0.46, -2.05),
	Vector3( 0.82, 0.46, -2.05),
	Vector3(-0.82, 0.46, -1.05),
	Vector3( 0.82, 0.46, -1.05),
	Vector3(-0.82, 0.46, -0.05),
	Vector3( 0.82, 0.46, -0.05),
	Vector3(-0.82, 0.46,  0.95),
	Vector3( 0.82, 0.46,  0.95),
	Vector3(-0.82, 0.46,  1.95),
	Vector3( 0.82, 0.46,  1.95),
	Vector3(-0.82, 0.46,  2.95),
	Vector3( 0.82, 0.46,  2.95),
]

var _npc_scenes: Array[PackedScene] = []
var _helper_scene: PackedScene
var _bus: BusController

var _walkers: Array[Dictionary] = []
var _stop_npcs: Array[Array] = []
var _boarding_npcs: Array[Dictionary] = []
var _seated_npcs: Array[Dictionary] = []
var _next_seat_idx: int = 0
var _helper: Dictionary = {}
var _helper_state: String = "hanging" # "hanging" | "step_down" | "calling" | "climbing_in"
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
		_next_seat_idx = 0 # Bus starts COMPLETELY EMPTY! Zero pre-seated passengers!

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

	if thigh_l: thigh_l.rotation = Vector3(s * 0.40 * weight, 0.0, 0.0)
	if thigh_r: thigh_r.rotation = Vector3(-s * 0.40 * weight, 0.0, 0.0)
	var knee_l: float = -(0.06 + maxf(0.0, sin(phase - 0.85)) * 0.62) * weight
	var knee_r: float = -(0.06 + maxf(0.0, sin(phase + PI - 0.85)) * 0.62) * weight
	if shin_l: shin_l.rotation = Vector3(knee_l, 0.0, 0.0)
	if shin_r: shin_r.rotation = Vector3(knee_r, 0.0, 0.0)
	if arm_l: arm_l.rotation = Vector3(-s * 0.28 * weight, 0.0, 0.04)
	if arm_r: arm_r.rotation = Vector3(s * 0.28 * weight, 0.0, -0.04)
	if fore_l: fore_l.rotation = Vector3((0.16 + maxf(0.0, -s) * 0.24) * weight, 0.0, 0.0)
	if fore_r: fore_r.rotation = Vector3((0.16 + maxf(0.0, s) * 0.24) * weight, 0.0, 0.0)
	if torso: torso.rotation = Vector3(0.045 * weight, -s * 0.065 * weight, s * 0.018 * weight)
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

## Iconic Dhaka bus helper stance: left hand gripping the vertical grab pole, leaning slightly out looking forward!
func _apply_helper_hang_pose(npc: Dictionary, wind_sway: float) -> void:
	var torso: Node3D = npc["torso"]
	var arm_l: Node3D = npc["arm_l"]
	var fore_l: Node3D = npc["fore_l"]
	var arm_r: Node3D = npc["arm_r"]
	var fore_r: Node3D = npc["fore_r"]
	var thigh_l: Node3D = npc["thigh_l"]
	var shin_l: Node3D = npc["shin_l"]
	var thigh_r: Node3D = npc["thigh_r"]
	var shin_r: Node3D = npc["shin_r"]

	if thigh_l: thigh_l.rotation = Vector3(0.06, 0.0, -0.04)
	if shin_l: shin_l.rotation = Vector3(-0.10, 0.0, 0.0)
	if thigh_r: thigh_r.rotation = Vector3(-0.08, 0.0, 0.04)
	if shin_r: shin_r.rotation = Vector3(-0.06, 0.0, 0.0)
	# Left arm reaching UP and gripping the vertical grab pole firmly!
	if arm_l: arm_l.rotation = Vector3(1.18, 0.0, -0.18)
	if fore_l: fore_l.rotation = Vector3(0.55, 0.0, 0.0)
	# Right arm relaxed holding side doorframe
	if arm_r: arm_r.rotation = Vector3(0.45, 0.0, 0.12)
	if fore_r: fore_r.rotation = Vector3(0.35, 0.0, 0.0)
	# Leaning half-body slightly out (-Z forward, -X out) watching road ahead!
	if torso: torso.rotation = Vector3(0.12, -0.12, 0.14 + wind_sway * 0.025)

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
	# 12 crisp walking pedestrians placed on the REAL curving sidewalks (super fast!)
	for i in range(12):
		var side_sign: float = -1.0 if (i % 2 == 0) else 1.0
		var lat: float = (-17.5 - randf() * 1.2) if side_sign < 0.0 else (15.5 + randf() * 2.0)
		var ws: float = 18.0 + float(i) * 32.0
		var dir: float = 1.0 if (i % 3 != 0) else -1.0
		var sc: PackedScene = _npc_scenes[i % _npc_scenes.size()]
		var npc := _make_npc(sc, self)
		var root: Node3D = npc["root"]
		var fr: Dictionary = DhakaRoute.sample(ws)
		root.position = (fr["pos"] as Vector3) + (fr["right"] as Vector3) * lat + Vector3(0.0, 0.22, 0.0)
		root.rotation.y = float(fr["yaw"]) + (0.0 if dir > 0.0 else PI)
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(mi as MeshInstance3D).visibility_range_end = 95.0
		npc["base_y"] = 0.22
		npc["s"] = ws
		npc["lat"] = lat
		npc["dir"] = dir
		npc["speed"] = 1.15 + randf() * 0.35
		_walkers.append(npc)

func _spawn_stop_passengers() -> void:
	_stop_npcs.clear()
	for idx in range(DhakaRoute.STOPS.size()):
		var group: Array = []
		if idx == 0:
			_stop_npcs.append(group); continue
		var st: Dictionary = DhakaRoute.STOPS[idx]
		var ss: float = float(st["s"])
		var fr: Dictionary = DhakaRoute.sample(ss)
		var count: int = mini(5, int(st["pax_wait"]))
		for p_i in range(count):
			var sc: PackedScene = _npc_scenes[(idx + p_i) % _npc_scenes.size()]
			var npc := _make_npc(sc, self)
			var root: Node3D = npc["root"]
			var home: Vector3 = (fr["pos"] as Vector3) - (fr["right"] as Vector3) * 14.4 + (fr["fwd"] as Vector3) * (-3.2 + float(p_i) * 1.45) + Vector3(0.0, 0.22, 0.0)
			root.position = home
			root.rotation.y = float(fr["yaw"]) - PI * 0.5
			for mi in root.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				(mi as MeshInstance3D).visibility_range_end = 105.0
			npc["base_y"] = 0.22
			npc["home"] = home
			npc["stop_s"] = ss
			npc["home_yaw"] = root.rotation.y
			npc["stop_idx"] = idx
			npc["boarded"] = false
			_apply_idle_pose(npc, 0.0)
			group.append(npc)
		_stop_npcs.append(group)

func _spawn_bus_helper() -> void:
	if _helper_scene == null or _bus == null:
		return
	_helper = _make_npc(_helper_scene, _bus)
	var h_root: Node3D = _helper["root"]
	h_root.position = HELPER_HANG_LOCAL
	h_root.rotation = Vector3(0.0, -0.22, 0.0) # Looks forward down the road, half body out doorway!
	_helper["base_y"] = HELPER_HANG_LOCAL.y
	_helper_state = "hanging"
	_apply_helper_hang_pose(_helper, 0.0)

# --- Public API called by GameManager ---

func start_boarding(stop_idx: int) -> void:
	if stop_idx <= 0 or stop_idx >= _stop_npcs.size() or _bus == null:
		return

	_helper_state = "step_down"
	_helper_t = 0.0
	_helper_call_timer = 0.0

	var group: Array = _stop_npcs[stop_idx]
	for i in range(group.size()):
		var npc: Dictionary = group[i]
		if bool(npc["boarded"]):
			continue
		npc["boarded"] = true
		npc["delay"] = 0.75 + float(i) * 0.45
		npc["stage"] = "walk"
		npc["t"] = 0.0
		var seat_i: int = mini(_next_seat_idx, SEAT_LOCAL_POSITIONS.size() - 1)
		_next_seat_idx = mini(_next_seat_idx + 1, SEAT_LOCAL_POSITIONS.size())
		npc["seat_pos"] = SEAT_LOCAL_POSITIONS[seat_i]
		_boarding_npcs.append(npc)

func reset_all() -> void:
	_boarding_npcs.clear()
	for s_npc in _seated_npcs:
		var r: Node3D = s_npc["root"]
		if r:
			r.queue_free()
	_seated_npcs.clear()
	_next_seat_idx = 0

	_helper_state = "hanging"
	_helper_t = 0.0
	if not _helper.is_empty():
		var h_root: Node3D = _helper["root"]
		h_root.position = HELPER_HANG_LOCAL
		h_root.rotation = Vector3(0.0, -0.22, 0.0)
		_helper["base_y"] = HELPER_HANG_LOCAL.y
		_apply_helper_hang_pose(_helper, 0.0)

	for idx in range(1, _stop_npcs.size()):
		var group: Array = _stop_npcs[idx]
		for npc in group:
			var root: Node3D = npc["root"]
			if root.get_parent() != self:
				root.reparent(self, true)
			root.visible = true
			root.position = npc["home"]
			root.rotation = Vector3(0.0, float(npc["home_yaw"]), 0.0)
			npc["boarded"] = false
			_apply_idle_pose(npc, 0.0)

func _process(delta: float) -> void:
	_anim_time += delta
	var bus_s: float = 0.0
	if _bus:
		bus_s = float(DhakaRoute.world_to_spline(_bus.global_position)["s"])

	# 1. Sidewalk pedestrians walking along the REAL curving sidewalks (culled past 95m!)
	for npc in _walkers:
		var root: Node3D = npc["root"]
		var ws: float = float(npc["s"]) + float(npc["dir"]) * float(npc["speed"]) * delta
		if ws < bus_s - 50.0 or ws > bus_s + 170.0:
			ws = clampf(bus_s + randf_range(35.0, 145.0), 10.0, DhakaRoute.ROAD_MAX_S - 20.0)
		npc["s"] = ws
		if absf(ws - bus_s) > 95.0:
			continue
		var fr: Dictionary = DhakaRoute.sample(ws)
		root.position = (fr["pos"] as Vector3) + (fr["right"] as Vector3) * float(npc["lat"]) + Vector3(0.0, 0.22, 0.0)
		root.rotation.y = float(fr["yaw"]) + (0.0 if float(npc["dir"]) > 0.0 else PI)
		var ph: float = float(npc["phase"]) + delta * float(npc["speed"]) * 3.1
		npc["phase"] = ph
		_apply_human_walk(npc, ph, 1.0)

	# 2. Calm idle breathing ONLY for nearby stop passengers (huge CPU save!)
	for idx in range(1, _stop_npcs.size()):
		var group: Array = _stop_npcs[idx]
		for npc in group:
			if bool(npc["boarded"]): continue
			if absf(float(npc["stop_s"]) - bus_s) < 90.0:
				_apply_idle_pose(npc, sin(_anim_time * 1.9 + float(npc["phase"])))

	# 3. Real stair-climb -> aisle-walk -> sit-down boarding sequence!
	if _bus and not _boarding_npcs.is_empty():
		var door_foot_w: Vector3 = _bus.to_global(BUS_DOOR_FOOT_LOCAL)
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
				var to_door := Vector3(door_foot_w.x - root.position.x, 0.0, door_foot_w.z - root.position.z)
				var dist: float = to_door.length()
				if dist < 0.25:
					# Attach onto bus frame so passenger climbs the real stairs cleanly even if bus sways!
					root.reparent(_bus, false)
					root.position = BUS_DOOR_FOOT_LOCAL
					root.rotation = Vector3(0.0, -PI * 0.5, 0.0)
					npc["stage"] = "climb_stairs"
					npc["t"] = 0.0
				else:
					var dir_v: Vector3 = to_door / dist
					var w_spd: float = 1.75
					root.position += dir_v * minf(dist, w_spd * delta)
					root.rotation.y = lerp_angle(root.rotation.y, atan2(-dir_v.x, -dir_v.z), minf(1.0, delta * 7.0))
					var ph2: float = float(npc["phase"]) + delta * w_spd * 3.4
					npc["phase"] = ph2
					_apply_human_walk(npc, ph2, 1.0)
				remaining.append(npc)

			elif stage == "climb_stairs":
				var tt: float = float(npc["t"]) + delta / 1.15
				npc["t"] = tt
				var p_local: Vector3
				if tt < 0.35:
					p_local = BUS_DOOR_FOOT_LOCAL.lerp(BUS_STEP1_LOCAL, tt / 0.35)
				elif tt < 0.70:
					p_local = BUS_STEP1_LOCAL.lerp(BUS_STEP2_LOCAL, (tt - 0.35) / 0.35)
				else:
					p_local = BUS_STEP2_LOCAL.lerp(BUS_DECK_LOCAL, clampf((tt - 0.70) / 0.30, 0.0, 1.0))
				root.position = p_local
				npc["base_y"] = p_local.y
				root.rotation.y = lerp_angle(root.rotation.y, -2.05, minf(1.0, delta * 6.0))
				var ph3: float = float(npc["phase"]) + delta * 5.6
				npc["phase"] = ph3
				_apply_human_walk(npc, ph3, 0.90)
				if tt >= 1.0:
					npc["stage"] = "walk_aisle"
					npc["t"] = 0.0
					npc["aisle_from"] = BUS_DECK_LOCAL
				remaining.append(npc)

			elif stage == "walk_aisle":
				var seat_pos: Vector3 = npc["seat_pos"]
				var aisle_row := Vector3(0.0, 0.56, seat_pos.z)
				var from_p: Vector3 = npc["aisle_from"]
				var dist_a: float = from_p.distance_to(aisle_row)
				var spd_a: float = 1.65
				var tt2: float = float(npc["t"]) + delta * (spd_a / maxf(0.4, dist_a))
				npc["t"] = tt2
				var cur_p: Vector3 = from_p.lerp(aisle_row, clampf(tt2, 0.0, 1.0))
				root.position = cur_p
				npc["base_y"] = cur_p.y
				# Face rear (+Z = PI) while walking down the center aisle!
				root.rotation.y = lerp_angle(root.rotation.y, PI, minf(1.0, delta * 6.0))
				var ph4: float = float(npc["phase"]) + delta * 5.2
				npc["phase"] = ph4
				_apply_human_walk(npc, ph4, 0.85)
				if tt2 >= 1.0:
					npc["stage"] = "sit_down"
					npc["t"] = 0.0
					npc["sit_from"] = aisle_row
				remaining.append(npc)

			elif stage == "sit_down":
				var seat_pos2: Vector3 = npc["seat_pos"]
				var sit_from: Vector3 = npc["sit_from"]
				var ts: float = float(npc["t"]) + delta / 0.55
				npc["t"] = ts
				var c_t: float = clampf(ts, 0.0, 1.0)
				root.position = sit_from.lerp(seat_pos2, c_t)
				npc["base_y"] = root.position.y
				# Turn cleanly to face forward (-Z = 0.0) as they sit!
				root.rotation.y = lerp_angle(root.rotation.y, 0.0, minf(1.0, delta * 8.0))
				_apply_seated_pose(npc)
				if ts >= 1.0:
					root.position = seat_pos2
					root.rotation = Vector3.ZERO
					_seated_npcs.append(npc)
				else:
					remaining.append(npc)
		_boarding_npcs = remaining

	# 4. Authentic Dhaka MALE Bus Helper state machine!
	if _bus and not _helper.is_empty():
		var h_root: Node3D = _helper["root"]
		var arm_r: Node3D = _helper["arm_r"]
		var fore_r: Node3D = _helper["fore_r"]
		var arm_l: Node3D = _helper["arm_l"]
		var fore_l: Node3D = _helper["fore_l"]

		if _helper_state == "hanging":
			h_root.position = h_root.position.lerp(HELPER_HANG_LOCAL, minf(1.0, delta * 6.0))
			h_root.rotation.y = lerp_angle(h_root.rotation.y, -0.22, minf(1.0, delta * 6.0))
			_helper["base_y"] = HELPER_HANG_LOCAL.y
			var wind: float = sin(_anim_time * 2.8) * clampf(_bus.linear_velocity.length() / 12.0, 0.2, 1.0)
			_apply_helper_hang_pose(_helper, wind)

		elif _helper_state == "step_down":
			# Immediately grab back onto the bus pole if driver accelerates away!
			if _bus.linear_velocity.length() * 3.6 > 2.5:
				_helper_state = "hanging"
				h_root.position = HELPER_HANG_LOCAL
				h_root.rotation = Vector3(0.0, -0.22, 0.0)
				_helper["base_y"] = HELPER_HANG_LOCAL.y
				_apply_helper_hang_pose(_helper, 0.0)
				return
			_helper_t += delta / 0.72
			var t_dn: float = clampf(_helper_t, 0.0, 1.0)
			h_root.position = HELPER_HANG_LOCAL.lerp(HELPER_ROAD_LOCAL, t_dn)
			h_root.rotation.y = lerp_angle(h_root.rotation.y, PI * 0.5, minf(1.0, delta * 7.0))
			_helper["base_y"] = h_root.position.y
			var ph_h: float = float(_helper["phase"]) + delta * 6.2
			_helper["phase"] = ph_h
			_apply_human_walk(_helper, ph_h, 0.85)
			if t_dn >= 1.0:
				_helper_state = "calling"
				_helper_t = 0.0
				_helper_call_timer = 0.0

		elif _helper_state == "calling":
			# NEVER stand frozen on the road while the bus moves away!
			if _bus.linear_velocity.length() * 3.6 > 2.5:
				_helper_state = "climbing_in"
				_helper_t = 0.45
				return
			_helper_call_timer += delta
			h_root.position = HELPER_ROAD_LOCAL
			_helper["base_y"] = HELPER_ROAD_LOCAL.y
			h_root.rotation.y = lerp_angle(h_root.rotation.y, PI * 0.5, minf(1.0, delta * 6.0))
			_apply_idle_pose(_helper, sin(_anim_time * 2.5))
			# Waves right hand beckoning waiting passengers onto the bus!
			if arm_r: arm_r.rotation = Vector3(1.15, 0.0, -0.30 + sin(_anim_time * 5.8) * 0.22)
			if fore_r: fore_r.rotation = Vector3(0.65 + sin(_anim_time * 5.8) * 0.25, 0.0, 0.0)
			if arm_l: arm_l.rotation = Vector3(0.08, 0.0, 0.08)
			if fore_l: fore_l.rotation = Vector3(0.22, 0.0, 0.0)
			if _boarding_npcs.is_empty() and _helper_call_timer > 1.8:
				_helper_state = "climbing_in"
				_helper_t = 0.0

		elif _helper_state == "climbing_in":
			_helper_t += delta / 0.72
			var t_up: float = clampf(_helper_t, 0.0, 1.0)
			h_root.position = HELPER_ROAD_LOCAL.lerp(HELPER_HANG_LOCAL, t_up)
			h_root.rotation.y = lerp_angle(h_root.rotation.y, -0.22, minf(1.0, delta * 7.0))
			_helper["base_y"] = h_root.position.y
			var ph_h2: float = float(_helper["phase"]) + delta * 6.0
			_helper["phase"] = ph_h2
			_apply_human_walk(_helper, ph_h2, 0.82)
			if t_up >= 1.0:
				_helper_state = "hanging"
				h_root.position = HELPER_HANG_LOCAL
				h_root.rotation = Vector3(0.0, -0.22, 0.0)
				_helper["base_y"] = HELPER_HANG_LOCAL.y
				_apply_helper_hang_pose(_helper, 0.0)

	# 5. Subtle natural sway for seated passengers inside the moving bus
	if _bus:
		var sway: float = sin(_anim_time * 2.4) * clampf(_bus.linear_velocity.length() / 16.0, 0.0, 1.0) * 0.025
		for npc in _seated_npcs:
			var r: Node3D = npc["root"]
			if r and r.visible:
				var t_n: Node3D = npc["torso"]
				if t_n:
					t_n.rotation.z = sway
