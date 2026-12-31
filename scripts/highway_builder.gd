extends Node3D
class_name HighwayBuilder

## REAL Cox's Bazar Highway World Builder (100% extracted from user's `game` file!)
## - Loads `cox_roads.glb` (P1..P7) & `cox_tunnel.glb` (P3 tunnel) with REAL 3D trimesh road collision!
## - Loads `cox_dividers.glb` & `cox_ground_planes.glb`
## - Places REAL landmarks from `game`:
##     * Police Toll Plaza (`police_toll_plaza.glb`)
##     * Cox's Bazar Toll Plaza (`coxbazar_toll_plaza.glb`)
##     * Bangladeshi Jame Mosque (`mosque.glb`)
##     * Roadside Dokan / Tea Stalls (`dokan_shop.glb`)
##     * Coastal Market / Hotel Buildings (`main_building.glb`)
##     * B.Baria Roundabout Monuments (`bbaria_roundabout.glb`)
##     * Scenic Coconut Palms (`coconut_palm.glb`)
## - Dynamic traffic signals, bus stop bays, street lamps, rain & smooth auto day/night cycle!

@export var env_preset: String = "auto"

var sim_time: float = 0.0
var traffic_node: Node3D
var npc_node: Node3D
var _world_env: WorldEnvironment
var _sun: DirectionalLight3D
var _bus: Node3D

var _signal_lamps: Array[Dictionary] = []
var _stop_visuals: Array[Dictionary] = []
var _lamp_bulb_mat: StandardMaterial3D
var _lamp_pool_mat: StandardMaterial3D
var _lamp_pools: Array[Node3D] = []
var _rain_particles: CPUParticles3D
var _mat_on_red: StandardMaterial3D
var _mat_off_red: StandardMaterial3D
var _mat_on_yel: StandardMaterial3D
var _mat_off_yel: StandardMaterial3D
var _mat_on_grn: StandardMaterial3D
var _mat_off_grn: StandardMaterial3D

var _current_env: String = "auto"
var _auto_mode: bool = true
var _day_phase: float = 0.42
var _auto_tick: float = 0.0
var _auto_label: String = "AUTO 10:04"
var _is_night: bool = false
var _lamps_on: bool = false
var _is_rain: bool = false
var _pulse_time: float = 0.0
var _proc_sky_mat: ProceduralSkyMaterial

func _ready() -> void:
	_world_env = get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment
	_sun = get_parent().get_node_or_null("Sun") as DirectionalLight3D
	_bus = get_parent().get_node_or_null("ThikanaBus") as Node3D

	_init_shared_materials()
	_init_skies()
	_build_safety_ground()
	_load_real_cox_bazar_map()
	_build_real_landmarks_and_palms()
	_build_street_lamps()
	_build_bus_stops()
	_build_traffic_signals()
	_build_rain_system()

	traffic_node = Node3D.new()
	traffic_node.name = "Traffic"
	traffic_node.set_script(load("res://scripts/traffic.gd"))
	add_child(traffic_node)

	npc_node = Node3D.new()
	npc_node.name = "NPCs"
	npc_node.set_script(load("res://scripts/npc_manager.gd"))
	add_child(npc_node)

	set_environment_preset(env_preset)

func _seeded(n: float) -> float:
	var x := sin(n * 12.9898 + 78.233) * 43758.5453
	return x - floor(x)

func _make_mat(color: Color, roughness: float = 0.9, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m

func _make_emissive_mat(color: Color, energy: float = 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.roughness = 0.25
	return m

func _init_shared_materials() -> void:
	_mat_on_red = _make_emissive_mat(Color(1.0, 0.14, 0.12), 4.0)
	_mat_off_red = _make_mat(Color(0.24, 0.06, 0.06), 0.5)
	_mat_on_yel = _make_emissive_mat(Color(1.0, 0.80, 0.12), 3.6)
	_mat_off_yel = _make_mat(Color(0.24, 0.19, 0.05), 0.5)
	_mat_on_grn = _make_emissive_mat(Color(0.14, 0.95, 0.34), 3.8)
	_mat_off_grn = _make_mat(Color(0.05, 0.22, 0.09), 0.5)

	_lamp_bulb_mat = StandardMaterial3D.new()
	_lamp_bulb_mat.albedo_color = Color(1.0, 0.95, 0.80)
	_lamp_bulb_mat.roughness = 0.3

	_lamp_pool_mat = StandardMaterial3D.new()
	_lamp_pool_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lamp_pool_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_lamp_pool_mat.albedo_color = Color(1.0, 0.82, 0.44, 0.20)
	_lamp_pool_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

func _init_skies() -> void:
	if _world_env and _world_env.environment and _world_env.environment.sky:
		_proc_sky_mat = _world_env.environment.sky.sky_material as ProceduralSkyMaterial

## Wide lightweight green safety terrain far beneath the highway so there is never an empty void
func _build_safety_ground() -> void:
	var body := StaticBody3D.new()
	body.name = "SafetyGround"
	var col := CollisionShape3D.new()
	var plane := WorldBoundaryShape3D.new()
	col.shape = plane
	col.position = Vector3(0.0, -7.5, 0.0)
	body.add_child(col)
	add_child(body)

	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(14000.0, 14000.0)
	mi.mesh = pm
	mi.position = Vector3(-2000.0, -7.4, -1400.0)
	mi.material_override = _make_mat(Color(0.22, 0.36, 0.16), 0.98)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

## Recursively build static trimesh collision on road asphalt & tunnel decks!
func _attach_trimesh_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.create_trimesh_collision()
	for ch in node.get_children():
		_attach_trimesh_recursive(ch)

func _opt_static(root: Node, vis_end: float, shadows: bool = false) -> void:
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if vis_end > 0.0:
			mi.visibility_range_end = vis_end
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	for ch in root.get_children():
		_opt_static(ch, vis_end, shadows)

func _load_real_cox_bazar_map() -> void:
	var roads_sc := load("res://assets/models/game_pack/cox_roads.glb") as PackedScene
	if roads_sc:
		var roads := roads_sc.instantiate() as Node3D
		roads.name = "CoxRoads"
		add_child(roads)
		_attach_trimesh_recursive(roads)

	var tun_sc := load("res://assets/models/game_pack/cox_tunnel.glb") as PackedScene
	if tun_sc:
		var tun := tun_sc.instantiate() as Node3D
		tun.name = "CoxTunnel"
		add_child(tun)
		_attach_trimesh_recursive(tun)

	var div_sc := load("res://assets/models/game_pack/cox_dividers.glb") as PackedScene
	if div_sc:
		var divs := div_sc.instantiate() as Node3D
		divs.name = "CoxDividers"
		add_child(divs)
		_opt_static(divs, 0.0, false)

	var gp_sc := load("res://assets/models/game_pack/cox_ground_planes.glb") as PackedScene
	if gp_sc:
		var gps := gp_sc.instantiate() as Node3D
		gps.name = "CoxGroundPlanes"
		add_child(gps)
		_opt_static(gps, 0.0, false)

func _place_model(sc: PackedScene, s: float, lat: float, y_off: float, yaw_add_deg: float, scale_v: float, vis_end: float) -> Node3D:
	if sc == null:
		return null
	var fr: Dictionary = DhakaRoute.sample(s)
	var node := sc.instantiate() as Node3D
	node.position = (fr["pos"] as Vector3) + (fr["right"] as Vector3) * lat + Vector3(0.0, y_off, 0.0)
	node.rotation.y = float(fr["yaw"]) + deg_to_rad(yaw_add_deg)
	node.scale = Vector3(scale_v, scale_v, scale_v)
	_opt_static(node, vis_end, false)
	add_child(node)
	return node

func _build_real_landmarks_and_palms() -> void:
	var police_toll_sc := load("res://assets/models/game_pack/police_toll_plaza.glb") as PackedScene
	var cox_toll_sc := load("res://assets/models/game_pack/coxbazar_toll_plaza.glb") as PackedScene
	var mosque_sc := load("res://assets/models/game_pack/mosque.glb") as PackedScene
	var dokan_sc := load("res://assets/models/game_pack/dokan_shop.glb") as PackedScene
	var bld_sc := load("res://assets/models/game_pack/main_building.glb") as PackedScene
	var rnd_sc := load("res://assets/models/game_pack/bbaria_roundabout.glb") as PackedScene
	var palm_sc := load("res://assets/models/game_pack/coconut_palm.glb") as PackedScene

	# Highway Toll Plazas (spanning cleanly over shoulders / side gates!)
	_place_model(police_toll_sc, 1340.0, -24.0, 0.0, 90.0, 1.3, 420.0)
	_place_model(cox_toll_sc, 3740.0, 0.0, 0.0, 90.0, 0.92, 480.0)

	# Bangladeshi Jame Mosques placed beside the highway
	for ms in [820.0, 2980.0, 5340.0]:
		_place_model(mosque_sc, float(ms), -34.0, 0.0, 90.0, 0.95, 420.0)

	# B.Baria Roundabout monuments near P4 & P7 roundabouts
	_place_model(rnd_sc, 4420.0, 28.0, 0.0, 0.0, 0.65, 420.0)
	_place_model(rnd_sc, DhakaRoute.ROUTE_END_S - 40.0, 24.0, 0.0, 0.0, 0.65, 420.0)

	# Roadside Dokan / Tea stalls clustered around bus stops (safe off-road setback!)
	for i in range(1, DhakaRoute.STOPS.size()):
		var st_s: float = float(DhakaRoute.STOPS[i]["s"])
		_place_model(dokan_sc, st_s - 20.0, -26.5, 0.0, 90.0, 1.15, 290.0)
		_place_model(dokan_sc, st_s + 22.0, -27.5, 0.0, 90.0, 1.05, 290.0)
		_place_model(dokan_sc, st_s + 10.0, 27.5, 0.0, -90.0, 1.12, 290.0)

	# Coastal buildings & market blocks lining both sides of Cox's Bazar highway
	var bs: float = 160.0
	while bs < DhakaRoute.ROUTE_END_S - 120.0:
		var side: float = -1.0 if _seeded(bs * 0.13) < 0.5 else 1.0
		var lat: float = side * (36.0 + _seeded(bs * 0.27) * 14.0)
		_place_model(bld_sc, bs, lat, 0.0, 90.0 if side < 0.0 else -90.0, 0.95, 360.0)
		bs += 240.0

	# Scenic Coconut Palms lining BOTH sides of the Cox's Bazar highway (strictly clear of road asphalt!)
	var ps: float = 55.0
	var p_idx: int = 0
	while ps < DhakaRoute.ROUTE_END_S - 40.0:
		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			if _seeded(float(p_idx) * 3.17 + side) > 0.24:
				var p_lat: float = side * (23.5 + _seeded(float(p_idx) * 7.41 + side * 2.0) * 14.0)
				var p_sc: float = 0.85 + _seeded(float(p_idx) * 5.23 + side) * 0.38
				var p_yaw: float = _seeded(float(p_idx) * 11.1 + side) * 360.0
				_place_model(palm_sc, ps, p_lat, 0.0, p_yaw, p_sc, 290.0)
		p_idx += 1
		ps += 72.0

func _build_street_lamps() -> void:
	var pole_mat := _make_mat(Color(0.24, 0.27, 0.30), 0.55, 0.65)
	var pole_m := CylinderMesh.new()
	pole_m.top_radius = 0.09; pole_m.bottom_radius = 0.13; pole_m.height = 8.4; pole_m.radial_segments = 6
	var arm_m := BoxMesh.new()
	arm_m.size = Vector3(2.4, 0.12, 0.14)
	var bulb_m := BoxMesh.new()
	bulb_m.size = Vector3(0.65, 0.14, 0.34)
	var pool_m := QuadMesh.new()
	pool_m.size = Vector2(10.0, 8.0)

	var s: float = 90.0
	while s < DhakaRoute.ROUTE_END_S - 60.0:
		var fr: Dictionary = DhakaRoute.sample(s)
		var rp: Vector3 = fr["pos"]
		var rt: Vector3 = fr["right"]
		var yaw: float = float(fr["yaw"])
		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			var lp := Node3D.new()
			lp.position = rp + rt * (side * 19.2)
			lp.rotation.y = yaw
			add_child(lp)

			var pole := MeshInstance3D.new()
			pole.mesh = pole_m; pole.material_override = pole_mat
			pole.position.y = 4.2
			pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pole.visibility_range_end = 240.0
			lp.add_child(pole)

			var arm := MeshInstance3D.new()
			arm.mesh = arm_m; arm.material_override = pole_mat
			arm.position = Vector3(-side * 1.1, 8.35, 0.0)
			arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			arm.visibility_range_end = 200.0
			lp.add_child(arm)

			var bulb := MeshInstance3D.new()
			bulb.mesh = bulb_m; bulb.material_override = _lamp_bulb_mat
			bulb.position = Vector3(-side * 2.1, 8.22, 0.0)
			bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bulb.visibility_range_end = 200.0
			lp.add_child(bulb)

			var pool := MeshInstance3D.new()
			pool.mesh = pool_m; pool.material_override = _lamp_pool_mat
			pool.rotation_degrees.x = -90.0
			pool.position = Vector3(-side * 4.5, 0.09, 0.0)
			pool.visible = _lamps_on
			pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lp.add_child(pool)
			_lamp_pools.append(pool)
		s += 110.0

func _build_bus_stops() -> void:
	var bay_mat := StandardMaterial3D.new()
	bay_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bay_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bay_mat.albedo_color = Color(0.10, 0.85, 0.45, 0.34)
	bay_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var bay_m := QuadMesh.new()
	bay_m.size = Vector2(5.4, 24.0)

	var post_mat := _make_mat(Color(0.06, 0.42, 0.24), 0.55, 0.30)
	var board_mat := _make_mat(Color(0.04, 0.50, 0.28), 0.48, 0.12)
	var post_m := CylinderMesh.new()
	post_m.top_radius = 0.08; post_m.bottom_radius = 0.10; post_m.height = 4.2; post_m.radial_segments = 6
	var board_m := BoxMesh.new()
	board_m.size = Vector3(3.6, 1.0, 0.18)

	for i in range(DhakaRoute.STOPS.size()):
		var st: Dictionary = DhakaRoute.STOPS[i]
		var fr: Dictionary = DhakaRoute.sample(float(st["s"]))
		var root := Node3D.new()
		root.position = fr["pos"] as Vector3
		root.rotation.y = float(fr["yaw"])
		add_child(root)

		var bay := MeshInstance3D.new()
		bay.mesh = bay_m; bay.material_override = bay_mat
		bay.rotation_degrees.x = -90.0
		bay.position = Vector3(-11.2, 0.14, 0.0)
		bay.visible = i > 0
		bay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(bay)

		var post := MeshInstance3D.new()
		post.mesh = post_m; post.material_override = post_mat
		post.position = Vector3(-18.6, 2.1, -6.0)
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(post)

		var board := MeshInstance3D.new()
		board.mesh = board_m; board.material_override = board_mat
		board.position = Vector3(-18.6, 4.1, -6.0)
		board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(board)

		var lbl := Label3D.new()
		lbl.text = String(st["name"]).to_upper()
		lbl.font_size = 42
		lbl.pixel_size = 0.0085
		lbl.modulate = Color(1.0, 0.96, 0.80)
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lbl.position = Vector3(-18.6, 4.1, -5.85)
		root.add_child(lbl)

		_stop_visuals.append({"bay": bay})

func _build_traffic_signals() -> void:
	var steel := _make_mat(Color(0.28, 0.31, 0.34), 0.5, 0.65)
	var box_mat := _make_mat(Color(0.08, 0.09, 0.10), 0.45, 0.3)
	var lamp_m := SphereMesh.new()
	lamp_m.radius = 0.28; lamp_m.height = 0.56; lamp_m.radial_segments = 8; lamp_m.rings = 6

	for i in range(DhakaRoute.SIGNALS.size()):
		var sg: Dictionary = DhakaRoute.SIGNALS[i]
		var fr: Dictionary = DhakaRoute.sample(float(sg["s"]))
		var root := Node3D.new()
		root.position = fr["pos"] as Vector3
		root.rotation.y = float(fr["yaw"])
		add_child(root)

		var post := MeshInstance3D.new()
		var pm := CylinderMesh.new(); pm.top_radius = 0.14; pm.bottom_radius = 0.18; pm.height = 7.4; pm.radial_segments = 6
		post.mesh = pm; post.material_override = steel
		post.position = Vector3(-17.8, 3.7, 0.0)
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(post)

		var arm := MeshInstance3D.new()
		var am := BoxMesh.new(); am.size = Vector3(13.5, 0.24, 0.24)
		arm.mesh = am; arm.material_override = steel
		arm.position = Vector3(-11.0, 7.1, 0.0)
		arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(arm)

		var housing := MeshInstance3D.new()
		var hm := BoxMesh.new(); hm.size = Vector3(0.95, 2.35, 0.65)
		housing.mesh = hm; housing.material_override = box_mat
		housing.position = Vector3(-7.6, 6.2, 0.0)
		housing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(housing)

		var red_l := MeshInstance3D.new(); red_l.mesh = lamp_m; red_l.material_override = _mat_off_red; red_l.position = Vector3(-7.6, 6.9, 0.30); root.add_child(red_l)
		var yel_l := MeshInstance3D.new(); yel_l.mesh = lamp_m; yel_l.material_override = _mat_off_yel; yel_l.position = Vector3(-7.6, 6.2, 0.30); root.add_child(yel_l)
		var grn_l := MeshInstance3D.new(); grn_l.mesh = lamp_m; grn_l.material_override = _mat_off_grn; grn_l.position = Vector3(-7.6, 5.5, 0.30); root.add_child(grn_l)

		_signal_lamps.append({"red": red_l, "yellow": yel_l, "green": grn_l})

func _build_rain_system() -> void:
	_rain_particles = CPUParticles3D.new()
	_rain_particles.amount = 140
	_rain_particles.lifetime = 0.85
	_rain_particles.emitting = false
	_rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain_particles.emission_box_extents = Vector3(26.0, 2.0, 28.0)
	_rain_particles.direction = Vector3(0.12, -1.0, 0.05)
	_rain_particles.spread = 4.0
	_rain_particles.initial_velocity_min = 24.0
	_rain_particles.initial_velocity_max = 32.0
	var dm := BoxMesh.new()
	dm.size = Vector3(0.035, 0.72, 0.035)
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.albedo_color = Color(0.78, 0.88, 0.96, 0.55)
	dm.material = dmat
	_rain_particles.mesh = dm
	add_child(_rain_particles)

func _process(delta: float) -> void:
	_pulse_time += delta
	if _auto_mode:
		_day_phase = fposmod(_day_phase + delta / DhakaRoute.AUTO_CYCLE_SECONDS, 1.0)
		_auto_tick += delta
		if _auto_tick >= 1.2:
			_auto_tick = 0.0
			_apply_env_dict(DhakaRoute.sample_auto_env(_day_phase))

	for i in range(_signal_lamps.size()):
		var st := DhakaRoute.get_signal_state(i, sim_time)
		var ldict: Dictionary = _signal_lamps[i]
		(ldict["red"] as MeshInstance3D).material_override = _mat_on_red if st == "red" else _mat_off_red
		(ldict["yellow"] as MeshInstance3D).material_override = _mat_on_yel if st == "yellow" else _mat_off_yel
		(ldict["green"] as MeshInstance3D).material_override = _mat_on_grn if st == "green" else _mat_off_grn

	if _rain_particles and _bus:
		_rain_particles.global_position = _bus.global_position + Vector3(0.0, 14.0, 0.0)

func mark_stop_boarded(idx: int, boarded: bool) -> void:
	if idx >= 0 and idx < _stop_visuals.size():
		(_stop_visuals[idx]["bay"] as MeshInstance3D).visible = not boarded

func reset_stops() -> void:
	for i in range(_stop_visuals.size()):
		(_stop_visuals[i]["bay"] as MeshInstance3D).visible = i > 0

func set_environment_preset(preset_key: String) -> void:
	if preset_key == "auto":
		_current_env = "auto"
		_auto_mode = true
		_apply_env_dict(DhakaRoute.sample_auto_env(_day_phase))
		return
	if not DhakaRoute.ENV_PRESETS.has(preset_key):
		return
	_current_env = preset_key
	_auto_mode = false
	_apply_env_dict(DhakaRoute.ENV_PRESETS[preset_key])

func _apply_env_dict(p: Dictionary) -> void:
	_auto_label = String(p["label"])
	_is_night = bool(p["night"])
	_lamps_on = bool(p["lamps_on"])
	_is_rain = bool(p["rain"])

	if _proc_sky_mat:
		_proc_sky_mat.sky_top_color = p["sky_top"]
		_proc_sky_mat.sky_horizon_color = p["sky_horizon"]
		_proc_sky_mat.ground_bottom_color = p["ground_bottom"]
		_proc_sky_mat.ground_horizon_color = p["ground_horizon"]

	if _world_env and _world_env.environment:
		var env := _world_env.environment
		env.ambient_light_color = p["amb_color"]
		env.ambient_light_energy = float(p["amb_energy"])
		env.fog_light_color = p["fog_color"]
		env.fog_density = float(p["fog_density"])

	if _sun:
		_sun.light_color = p["sun_color"]
		_sun.light_energy = float(p["sun_energy"])
		_sun.rotation_degrees = Vector3(float(p["sun_pitch_deg"]), float(p["sun_yaw_deg"]), 0.0)

	if _lamp_bulb_mat:
		_lamp_bulb_mat.emission_enabled = _lamps_on
		_lamp_bulb_mat.emission = Color(1.0, 0.84, 0.48)
		_lamp_bulb_mat.emission_energy_multiplier = 3.2 if _lamps_on else 0.0

	for pool in _lamp_pools:
		pool.visible = _lamps_on

	if _rain_particles:
		_rain_particles.emitting = _is_rain

func get_current_env() -> String: return _current_env
func get_env_label() -> String: return _auto_label
func are_lamps_on() -> bool: return _lamps_on
