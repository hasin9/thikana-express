extends Node3D
class_name NPCManager

## Manages all articulated NPCs from 20_npc_characters_pack_-_lowpoly.glb:
## - 20 walking sidewalk pedestrians with real swinging legs & arms
## - Real waiting passengers at all 5 upcoming Dhaka bus stops
## - Walk-to-door boarding animation when player opens the bus door at a stop
## - Up to 12 real seated passengers visible inside Thikana_Express_bus.glb
## - Dedicated Bus Helper (npc_helper.glb) standing by the front door & waving!

const NPC_PATHS: Array[String] = [
	"res://assets/models/npcs/npc_01.glb",
	"res://assets/models/npcs/npc_02.glb",
	"res://assets/models/npcs/npc_03.glb",
	"res://assets/models/npcs/npc_04.glb",
	"res://assets/models/npcs/npc_05.glb",
	"res://assets/models/npcs/npc_06.glb",
]
const HELPER_PATH: String = "res://assets/models/npcs/npc_helper.glb"

# Bus local door target where boarding NPCs walk to climb inside
const BUS_DOOR_LOCAL: Vector3 = Vector3(-1.42, 0.22, -4.18)
# Helper standing inside right next to front left door (roof ~3.04m)
const HELPER_LOCAL: Vector3 = Vector3(-0.88, 0.72, -3.55)
# 12 visible passenger seat anchors inside Thikana_Express_bus.glb
const SEAT_LOCAL_POSITIONS: Array[Vector3] = [
	Vector3(-0.84, 0.62, -2.05),
	Vector3( 0.84, 0.62, -2.05),
	Vector3(-0.84, 0.62, -1.05),
	Vector3( 0.84, 0.62, -1.05),
	Vector3(-0.84, 0.62, -0.05),
	Vector3( 0.84, 0.62, -0.05),
	Vector3(-0.84, 0.62,  0.95),
	Vector3( 0.84, 0.62,  0.95),
	Vector3(-0.84, 0.62,  1.95),
	Vector3( 0.84, 0.62,  1.95),
	Vector3(-0.84, 0.62,  2.95),
	Vector3( 0.84, 0.62,  2.95),
]

var _npc_scenes: Array[PackedScene] = []
var _helper_scene: PackedScene
var _bus: BusController

var _walkers: Array[Dictionary] = []
var _stop_npcs: Array[Array] = []       # per stop idx -> Array[Dictionary]
var _boarding_npcs: Array[Dictionary] = []
var _seated_npcs: Array[Dictionary] = []
var _helper: Dictionary = {}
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
		"leg_l": root.find_child("LegL", true, false) as Node3D,
		"leg_r": root.find_child("LegR", true, false) as Node3D,
		"arm_l": root.find_child("ArmL", true, false) as Node3D,
		"arm_r": root.find_child("ArmR", true, false) as Node3D,
		"base_y": 0.0,
		"phase": randf() * TAU,
	}

func _apply_walk_pose(npc: Dictionary, phase: float, speed_weight: float) -> void:
	var root: Node3D = npc["root"]
	var sw: float = sin(phase) * speed_weight
	var leg_l: Node3D = npc["leg_l"]
	var leg_r: Node3D = npc["leg_r"]
	var arm_l: Node3D = npc["arm_l"]
	var arm_r: Node3D = npc["arm_r"]
	if leg_l:
		leg_l.rotation.x = sw * 0.50
	if leg_r:
		leg_r.rotation.x = -sw * 0.50
	if arm_l:
		arm_l.rotation.x = -sw * 0.42
	if arm_r:
		arm_r.rotation.x = sw * 0.42
	root.position.y = float(npc["base_y"]) + absf(sin(phase)) * 0.048 * speed_weight

func _apply_seated_pose(npc: Dictionary) -> void:
	var leg_l: Node3D = npc["leg_l"]
	var leg_r: Node3D = npc["leg_r"]
	var arm_l: Node3D = npc["arm_l"]
	var arm_r: Node3D = npc["arm_r"]
	# Positive X rotation bends lower limbs forward toward -Z
	if leg_l:
		leg_l.rotation = Vector3(1.36, 0.05, 0.0)
	if leg_r:
		leg_r.rotation = Vector3(1.36, -0.05, 0.0)
	if arm_l:
		arm_l.rotation = Vector3(0.45, 0.0, 0.08)
	if arm_r:
		arm_r.rotation = Vector3(0.45, 0.0, -0.08)

func _spawn_sidewalk_walkers() -> void:
	# 20 living pedestrians strolling along both Dhaka sidewalks!
	for i in range(20):
		var side_sign: float = -1.0 if (i % 2 == 0) else 1.0
		# Keep left walkers slightly clear of bus stop shelters (-14.2..-16.2)
		var wx: float = (-17.4 - randf() * 1.4) if side_sign < 0.0 else (15.4 + randf() * 2.2)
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
		npc["speed"] = 1.25 + randf() * 0.55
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
			root.rotation.y = -PI * 0.5 # face road (+X toward stopped bus!)
			npc["base_y"] = 0.22
			npc["home"] = home
			npc["stop_idx"] = idx
			npc["boarded"] = false
			group.append(npc)
		_stop_npcs.append(group)

func _spawn_bus_helper() -> void:
	if _helper_scene == null or _bus == null:
		return
	_helper = _make_npc(_helper_scene, _bus)
	var h_root: Node3D = _helper["root"]
	h_root.position = HELPER_LOCAL
	h_root.rotation_degrees = Vector3(0.0, 72.0, 0.0) # faces front-left passenger door
	_helper["base_y"] = HELPER_LOCAL.y

	# Distinctive Dhaka Bus Helper badge + green cap so he stands out clearly!
	var cap := MeshInstance3D.new()
	var cap_m := CylinderMesh.new()
	cap_m.top_radius = 0.115
	cap_m.bottom_radius = 0.125
	cap_m.height = 0.08
	cap_m.radial_segments = 12
	cap.mesh = cap_m
	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = Color(0.04, 0.56, 0.34)
	cap_mat.roughness = 0.6
	cap.material_override = cap_mat
	cap.position = Vector3(0.0, 1.66, 0.0)
	h_root.add_child(cap)

	var visor := MeshInstance3D.new()
	var v_m := BoxMesh.new()
	v_m.size = Vector3(0.16, 0.02, 0.10)
	visor.mesh = v_m
	visor.material_override = cap_mat
	visor.position = Vector3(0.0, 1.63, -0.11)
	h_root.add_child(visor)

	var vest := MeshInstance3D.new()
	var vest_m := BoxMesh.new()
	vest_m.size = Vector3(0.32, 0.34, 0.24)
	vest.mesh = vest_m
	var vest_mat := StandardMaterial3D.new()
	vest_mat.albedo_color = Color(0.95, 0.72, 0.08) # bright yellow-gold conductor vest!
	vest_mat.roughness = 0.7
	vest.material_override = vest_mat
	vest.position = Vector3(0.0, 1.24, 0.0)
	h_root.add_child(vest)

	var torso_node: Node3D = h_root.find_child("Torso", true, false) as Node3D
	if torso_node:
		cap.reparent(torso_node, true)
		visor.reparent(torso_node, true)
		vest.reparent(torso_node, true)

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
		root.rotation = Vector3.ZERO # seated facing forward (-Z)!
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
	var group: Array = _stop_npcs[stop_idx]
	for i in range(group.size()):
		var npc: Dictionary = group[i]
		if bool(npc["boarded"]):
			continue
		npc["boarded"] = true
		npc["delay"] = float(i) * 0.28 # walk one-by-one into the door!
		npc["climb_t"] = 0.0
		npc["stage"] = "walk"
		_boarding_npcs.append(npc)

func reset_all(initial_seated: int = 6) -> void:
	_boarding_npcs.clear()
	for idx in range(1, _stop_npcs.size()):
		var group: Array = _stop_npcs[idx]
		for npc in group:
			var root: Node3D = npc["root"]
			root.visible = true
			root.position = npc["home"]
			root.rotation.y = -PI * 0.5
			npc["boarded"] = false
			_apply_walk_pose(npc, 0.0, 0.0)
	_reset_seated_passengers(initial_seated)

func _process(delta: float) -> void:
	_anim_time += delta
	var bz: float = _bus.global_position.z if _bus else 0.0

	# 1. Animate walking sidewalk pedestrians
	for npc in _walkers:
		var root: Node3D = npc["root"]
		var dir: float = float(npc["dir"])
		var spd: float = float(npc["speed"])
		root.position.z += dir * spd * delta
		var ph: float = float(npc["phase"]) + delta * spd * 4.4
		npc["phase"] = ph
		_apply_walk_pose(npc, ph, 1.0)

		# Recycle pedestrians ahead of bus along the 2.6 km Dhaka avenue
		var rel: float = root.position.z - bz
		if rel > 75.0 or rel < -290.0:
			var nz: float = clampf(bz - randf_range(65.0, 260.0), DhakaRoute.ROAD_MIN_Z + 80.0, 40.0)
			root.position.z = nz
			root.position.x = float(npc["lane_x"])

	# 2. Idle breathing for waiting stop passengers
	for idx in range(1, _stop_npcs.size()):
		var group: Array = _stop_npcs[idx]
		for npc in group:
			if bool(npc["boarded"]):
				continue
			var root: Node3D = npc["root"]
			if absf(root.position.z - bz) < 110.0:
				var breath: float = sin(_anim_time * 2.1 + float(npc["phase"])) * 0.015
				root.position.y = float(npc["base_y"]) + breath

	# 3. Walk -> Climb steps -> Sit inside bus boarding animation!
	if _bus and not _boarding_npcs.is_empty():
		var door_world: Vector3 = _bus.to_global(BUS_DOOR_LOCAL)
		var step_inside: Vector3 = _bus.to_global(Vector3(-0.78, 0.85, -3.65))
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
					root.position += dir_v * minf(dist, 2.8 * delta)
					root.rotation.y = atan2(-dir_v.x, -dir_v.z)
					var ph2: float = float(npc["phase"]) + delta * 10.5
					npc["phase"] = ph2
					_apply_walk_pose(npc, ph2, 1.0)
				remaining.append(npc)
			elif stage == "climb":
				var ct: float = float(npc["climb_t"]) + delta * 2.2
				npc["climb_t"] = ct
				var from_p: Vector3 = npc["climb_from"]
				root.position = from_p.lerp(step_inside, clampf(ct, 0.0, 1.0))
				var ph3: float = float(npc["phase"]) + delta * 8.0
				npc["phase"] = ph3
				_apply_walk_pose(npc, ph3, 0.6)
				if ct >= 1.0:
					root.visible = false
					_reveal_next_seat()
				else:
					remaining.append(npc)
		_boarding_npcs = remaining

	# 4. Animate Bus Helper (waves right arm calling passengers when door is open!)
	if _bus and not _helper.is_empty():
		var h_root: Node3D = _helper["root"]
		var arm_r: Node3D = _helper["arm_r"]
		var arm_l: Node3D = _helper["arm_l"]
		var spd_ms: float = _bus.linear_velocity.length()
		if _bus.door_open or spd_ms < 2.2:
			h_root.rotation_degrees.y = lerpf(h_root.rotation_degrees.y, 92.0, minf(1.0, delta * 4.5))
			if arm_r:
				# Raise right arm out & wave calling passengers in!
				arm_r.rotation = Vector3(-0.35, 0.0, 2.05 + sin(_anim_time * 7.5) * 0.28)
			if arm_l:
				arm_l.rotation = Vector3(0.25, 0.0, -0.15)
		else:
			h_root.rotation_degrees.y = lerpf(h_root.rotation_degrees.y, 35.0, minf(1.0, delta * 3.0))
			if arm_r:
				arm_r.rotation = Vector3(0.32 + sin(_anim_time * 2.4) * 0.05, 0.0, 0.08)
			if arm_l:
				arm_l.rotation = Vector3(0.20, 0.0, -0.10)
		h_root.position.y = float(_helper["base_y"]) + sin(_anim_time * 3.2) * 0.012

	# 5. Subtle bus sway for seated passengers while moving
	if _bus:
		var sway: float = sin(_anim_time * 2.6) * clampf(_bus.linear_velocity.length() / 16.0, 0.0, 1.0) * 0.035
		for npc in _seated_npcs:
			var r: Node3D = npc["root"]
			if r and r.visible:
				r.rotation.z = sway
