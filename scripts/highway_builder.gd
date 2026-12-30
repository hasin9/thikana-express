extends Node3D
class_name HighwayBuilder

## Dhaka City Corridor Builder for Thikana Express (Godot 4.3).
## Merges the iconic Uttara -> Motijheel corridor from bus.html:
## - 27m wide 6-lane avenue (keep-left Bangladesh driving)
## - Elevated MRT Line-6 Metro Rail viaduct + 3 animated 4-car trains
## - Seeded Dhaka cityscape (glass towers, apartments, brick, plazas, shops, water tanks)
## - Foot overbridges, billboards, street lamps, trees & Krishnachura blooms
## - 6 Bus Stops with shelters, glowing bays & real driver.glb waiting passengers
## - 5 Working Traffic Signals + zebra crossings
## - 4 Weather/Time presets (day, sunset, night, rain) + 3D rain streaks
## All static geometry is chunk-batched into MultiMeshes for smooth mobile FPS.

@export var env_preset: String = "auto"

var sim_time: float = 0.0
var traffic_node: Node3D
var npc_node: Node3D
var _world_env: WorldEnvironment
var _sun: DirectionalLight3D
var _bus: Node3D

# Dynamic visuals
var _batches: Dictionary = {}
var _metro_trains: Array[Dictionary] = []
var _signal_lamps: Array[Dictionary] = []   # [{red, yellow, green}]
var _stop_visuals: Array[Dictionary] = []   # [{bay}]
var _bld_day_mats: Array[StandardMaterial3D] = []
var _bld_night_mats: Array[StandardMaterial3D] = []
var _bld_nodes: Array[Dictionary] = []      # [{mesh, style}]
var _lamp_bulb_mat: StandardMaterial3D
var _lamp_pool_mat: StandardMaterial3D
var _lamp_pools: Array[Node3D] = []
var _sign_mats: Array[StandardMaterial3D] = []
var _rain_particles: CPUParticles3D
var _mat_on_red: StandardMaterial3D
var _mat_off_red: StandardMaterial3D
var _mat_on_yel: StandardMaterial3D
var _mat_off_yel: StandardMaterial3D
var _mat_on_grn: StandardMaterial3D
var _mat_off_grn: StandardMaterial3D

var _current_env: String = "auto"
var _auto_mode: bool = true
var _day_phase: float = 0.38 # Start in bright Dhaka morning (~09:07 AM) with slow 18-min cycle!
var _auto_tick: float = 0.0
var _auto_label: String = "AUTO 10:05"
var _is_night: bool = false
var _lamps_on: bool = false
var _is_rain: bool = false
var _pulse_time: float = 0.0

func _ready() -> void:
	_world_env = get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment
	_sun = get_parent().get_node_or_null("Sun") as DirectionalLight3D
	_bus = get_parent().get_node_or_null("ThikanaBus") as Node3D

	_init_shared_materials()
	_build_ground_and_road()
	_build_road_markings_and_median()
	_build_mrt_viaduct_and_lamps()
	_build_metro_trains()
	_build_cityscape()
	_build_skyline_towers()
	_build_bus_stops()
	_build_traffic_signals()
	_flush_batches()
	_build_rain_system()

	var traffic_script: Script = load("res://scripts/traffic.gd") as Script
	traffic_node = Node3D.new()
	traffic_node.name = "Traffic"
	traffic_node.set_script(traffic_script)
	add_child(traffic_node)

	var npc_script: Script = load("res://scripts/npc_manager.gd") as Script
	npc_node = Node3D.new()
	npc_node.name = "NPCs"
	npc_node.set_script(npc_script)
	add_child(npc_node)

	set_environment_preset(env_preset)

func _seeded(n: float) -> float:
	var x: float = sin(n * 12.9898 + 78.233) * 43758.5453
	return x - floor(x)

func _make_mat(color: Color, roughness: float = 0.9, metallic: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat

func _make_emissive_mat(color: Color, energy: float = 2.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.3
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	return mat

func _init_shared_materials() -> void:
	_mat_on_red = _make_emissive_mat(Color(1.0, 0.16, 0.14), 2.8)
	_mat_off_red = _make_mat(Color(0.24, 0.07, 0.07), 0.7)
	_mat_on_yel = _make_emissive_mat(Color(1.0, 0.80, 0.12), 2.6)
	_mat_off_yel = _make_mat(Color(0.24, 0.19, 0.05), 0.7)
	_mat_on_grn = _make_emissive_mat(Color(0.14, 0.95, 0.44), 2.6)
	_mat_off_grn = _make_mat(Color(0.05, 0.20, 0.09), 0.7)

	_lamp_bulb_mat = _make_mat(Color(0.62, 0.62, 0.64), 0.4)
	_lamp_pool_mat = StandardMaterial3D.new()
	_lamp_pool_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lamp_pool_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_lamp_pool_mat.albedo_color = Color(1.0, 0.82, 0.45, 0.16)

	for style in range(4):
		var dm := StandardMaterial3D.new()
		dm.albedo_texture = _make_building_tex(style, false)
		dm.roughness = 0.85
		_bld_day_mats.append(dm)

		var nm := StandardMaterial3D.new()
		nm.albedo_texture = _make_building_tex(style, true)
		nm.roughness = 0.85
		nm.emission_enabled = true
		nm.emission_texture = nm.albedo_texture
		nm.emission_energy_multiplier = 0.62
		_bld_night_mats.append(nm)

func _queue(mesh: Mesh, mat: Material, pos: Vector3, rot_y: float = 0.0, scale_vec: Vector3 = Vector3.ONE) -> void:
	var key := [mesh, mat, floori(pos.z / 160.0)]
	if not _batches.has(key):
		_batches[key] = []
	var b := Basis(Vector3.UP, rot_y).scaled(scale_vec)
	_batches[key].append(Transform3D(b, pos))

func _flush_batches() -> void:
	for key in _batches:
		var xforms: Array = _batches[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = key[0]
		mm.instance_count = xforms.size()
		for i in xforms.size():
			mm.set_instance_transform(i, xforms[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = key[1]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	_batches.clear()

# --- Procedural Textures (Dhaka asphalt, curbs, facades, MRT train) ---

func _make_building_tex(style: int, is_night: bool) -> ImageTexture:
	var w := 64
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 400 + style * 77

	if style == 0:
		# Corporate Glass Tower
		var base := Color(0.08, 0.13, 0.22) if is_night else Color(0.21, 0.38, 0.52)
		var bar := Color(0.12, 0.16, 0.23) if is_night else Color(0.15, 0.26, 0.37)
		img.fill(base)
		for r in range(14):
			var y0 := r * 9
			img.fill_rect(Rect2i(0, y0, w, 1), bar)
			for col in range(6):
				var lit := is_night and rng.randf() > 0.44
				var wc: Color
				if lit:
					wc = Color(0.99, 0.90, 0.54) if rng.randf() > 0.3 else Color(0.72, 0.90, 0.99)
				elif is_night:
					wc = Color(0.06, 0.10, 0.17)
				else:
					wc = Color(0.35, 0.55, 0.70) if rng.randf() > 0.5 else Color(0.25, 0.44, 0.59)
				img.fill_rect(Rect2i(col * 10 + 2, y0 + 2, 7, 5), wc)
	elif style == 1:
		# Dhaka Concrete Apartment with balconies & AC units
		var walls: Array[Color] = [Color(0.86, 0.83, 0.76), Color(0.84, 0.77, 0.70), Color(0.79, 0.83, 0.81)]
		img.fill(walls[0])
		for r in range(10):
			var y0 := r * 12 + 2
			img.fill_rect(Rect2i(0, y0, w, 1), Color(0.55, 0.52, 0.48))
			for col in range(4):
				var x0 := col * 15 + 3
				var lit := is_night and rng.randf() > 0.48
				var wc := Color(0.99, 0.84, 0.62) if lit else Color(0.15, 0.20, 0.27)
				img.fill_rect(Rect2i(x0, y0 + 2, 8, 6), wc)
				img.fill_rect(Rect2i(x0 - 1, y0 + 8, 10, 1), Color(0.32, 0.32, 0.35))
				if rng.randf() > 0.58:
					img.fill_rect(Rect2i(x0 + 9, y0 + 3, 2, 2), Color(0.90, 0.91, 0.93))
		img.fill_rect(Rect2i(0, 114, w, 14), Color(0.20, 0.25, 0.33))
		for s in range(4):
			var sc := Color(0.12, 0.23, 0.37) if s % 2 == 1 else Color(0.12, 0.32, 0.23)
			img.fill_rect(Rect2i(s * 16 + 2, 116, 12, 10), sc)
	elif style == 2:
		# Classic Dhaka Red Brick Commercial
		img.fill(Color(0.54, 0.27, 0.23))
		for y in range(0, h, 4):
			img.fill_rect(Rect2i(0, y, w, 1), Color(0.45, 0.21, 0.17))
		for r in range(8):
			var y0 := r * 15 + 4
			img.fill_rect(Rect2i(0, y0, w, 1), Color(0.84, 0.83, 0.82))
			for col in range(4):
				var lit := is_night and rng.randf() > 0.45
				var wc := Color(0.99, 0.94, 0.54) if lit else Color(0.12, 0.16, 0.22)
				img.fill_rect(Rect2i(col * 15 + 4, y0 + 2, 8, 8), wc)
	else:
		# Pastel Commercial Plaza with Dhaka accent strips
		img.fill(Color(0.79, 0.83, 0.88))
		for r in range(9):
			var y0 := r * 13 + 3
			for col in range(5):
				var lit := is_night and rng.randf() > 0.42
				var wc := Color(0.99, 0.90, 0.54) if lit else Color(0.12, 0.23, 0.37)
				img.fill_rect(Rect2i(col * 12 + 2, y0 + 2, 9, 7), wc)
			if r == 6:
				img.fill_rect(Rect2i(2, y0 + 10, w - 4, 2), Color(0.72, 0.11, 0.11))
			elif r == 7:
				img.fill_rect(Rect2i(2, y0 + 10, w - 4, 2), Color(0.02, 0.47, 0.34))

	return ImageTexture.create_from_image(img)

func _make_metro_tex() -> ImageTexture:
	var img := Image.create(128, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.94, 0.96, 0.98))
	img.fill_rect(Rect2i(0, 18, 128, 6), Color(0.02, 0.47, 0.34)) # MRT-6 Green
	img.fill_rect(Rect2i(0, 24, 128, 2), Color(0.86, 0.15, 0.15)) # Red stripe
	img.fill_rect(Rect2i(0, 26, 128, 6), Color(0.20, 0.25, 0.33))
	for u in range(6, 122, 16):
		img.fill_rect(Rect2i(u, 5, 11, 10), Color(0.06, 0.09, 0.16))
	return ImageTexture.create_from_image(img)

func _make_sidewalk_tex() -> ImageTexture:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.70, 0.68, 0.64))
	for y in range(0, 32, 8):
		img.fill_rect(Rect2i(0, y, 32, 1), Color(0.54, 0.52, 0.48))
	for x in range(0, 32, 8):
		img.fill_rect(Rect2i(x, 0, 1, 32), Color(0.54, 0.52, 0.48))
	return ImageTexture.create_from_image(img)

# --- World Geometry ---

func _make_asphalt_tex() -> ImageTexture:
	var w := 64
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for y in range(h):
		for x in range(w):
			var n: float = rng.randf_range(-0.028, 0.028)
			# Subtle darker tire-track bands along lanes
			var wear: float = 0.0
			var mx := absf(float(x) - 32.0)
			if mx > 6.0 and mx < 16.0:
				wear = -0.025
			var v: float = clampf(0.18 + n + wear, 0.11, 0.26)
			img.set_pixel(x, y, Color(v, v + 0.005, v + 0.015, 1.0))
	return ImageTexture.create_from_image(img)

func _build_ground_and_road() -> void:
	var road_len: float = DhakaRoute.ROAD_MAX_Z - DhakaRoute.ROAD_MIN_Z
	var z_center: float = (DhakaRoute.ROAD_MAX_Z + DhakaRoute.ROAD_MIN_Z) * 0.5

	# Wide flat ground plane named "Ground" (bus_controller ignores Ground collisions)
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	var ground_mesh := MeshInstance3D.new()
	var ground_box := BoxMesh.new()
	ground_box.size = Vector3(260.0, 0.5, road_len + 260.0)
	ground_mesh.mesh = ground_box
	ground_mesh.material_override = _make_mat(Color(0.28, 0.31, 0.28), 0.98)
	ground_mesh.position = Vector3(0.0, -0.25, z_center)
	ground.add_child(ground_mesh)

	var ground_col := CollisionShape3D.new()
	var col_shape := BoxShape3D.new()
	col_shape.size = ground_box.size
	ground_col.shape = col_shape
	ground_col.position = ground_mesh.position
	ground.add_child(ground_col)
	add_child(ground)

	# 27m wide Dhaka asphalt avenue with weathered grain & tire tracks
	var road_mesh := MeshInstance3D.new()
	var road_box := BoxMesh.new()
	road_box.size = Vector3(DhakaRoute.ROAD_HALF * 2.0, 0.05, road_len)
	road_mesh.mesh = road_box
	var road_mat := _make_mat(Color(1.0, 1.0, 1.0), 0.88)
	road_mat.albedo_texture = _make_asphalt_tex()
	road_mat.uv1_scale = Vector3(5.0, road_len / 14.0, 1.0)
	road_mesh.material_override = road_mat
	road_mesh.position = Vector3(0.0, 0.02, z_center)
	add_child(road_mesh)

	# Left & Right elevated sidewalks
	var sw_mat := _make_mat(Color(1, 1, 1), 0.92)
	sw_mat.albedo_texture = _make_sidewalk_tex()
	sw_mat.uv1_scale = Vector3(3.0, road_len / 6.0, 1.0)
	var sw_box := BoxMesh.new()
	sw_box.size = Vector3(12.0, 0.22, road_len)
	for side in [-1.0, 1.0]:
		var sw := MeshInstance3D.new()
		sw.mesh = sw_box
		sw.material_override = sw_mat
		sw.position = Vector3(side * (DhakaRoute.ROAD_HALF + 6.0), 0.11, z_center)
		add_child(sw)

	# Invisible outer road barriers so bus & traffic stay on the avenue
	var wall_shape := BoxShape3D.new()
	wall_shape.size = Vector3(1.0, 3.0, road_len)
	for side in [-1.0, 1.0]:
		var wall := StaticBody3D.new()
		wall.name = "SideCurbBarrier"
		wall.position = Vector3(side * (DhakaRoute.ROAD_HALF + 0.55), 1.4, z_center)
		var wc := CollisionShape3D.new()
		wc.shape = wall_shape
		wall.add_child(wc)
		add_child(wall)

func _build_road_markings_and_median() -> void:
	var road_len: float = DhakaRoute.ROAD_MAX_Z - DhakaRoute.ROAD_MIN_Z
	var z_center: float = (DhakaRoute.ROAD_MAX_Z + DhakaRoute.ROAD_MIN_Z) * 0.5
	var z_start: float = DhakaRoute.ROAD_MAX_Z - 6.0
	var z_end: float = DhakaRoute.ROAD_MIN_Z + 6.0

	var white_mat := _make_mat(Color(0.92, 0.93, 0.94), 0.78)
	var yellow_mat := _make_mat(Color(0.96, 0.78, 0.16), 0.72)
	var conc_dark := _make_mat(Color(0.32, 0.34, 0.36), 0.92)
	var curb_black := _make_mat(Color(0.14, 0.14, 0.16), 0.85)
	var leaf_mat := _make_mat(Color(0.14, 0.44, 0.20), 0.92)

	# Outer solid white edge lines
	var edge_box := BoxMesh.new()
	edge_box.size = Vector3(0.22, 0.02, road_len)
	for side in [-1.0, 1.0]:
		var edge := MeshInstance3D.new()
		edge.mesh = edge_box
		edge.material_override = white_mat
		edge.position = Vector3(side * (DhakaRoute.ROAD_HALF - 0.55), 0.052, z_center)
		add_child(edge)

	# Median concrete island
	var med_box := BoxMesh.new()
	med_box.size = Vector3(DhakaRoute.MEDIAN_HALF * 2.0, 0.32, road_len)
	var med := MeshInstance3D.new()
	med.mesh = med_box
	med.material_override = conc_dark
	med.position = Vector3(0.0, 0.16, z_center)
	add_child(med)

	# Median physical divider collider (keeps player & traffic from crossing into piers)
	var med_body := StaticBody3D.new()
	med_body.name = "MedianDivider"
	med_body.position = Vector3(0.0, 1.0, z_center)
	var med_col := CollisionShape3D.new()
	var med_shape := BoxShape3D.new()
	med_shape.size = Vector3(DhakaRoute.MEDIAN_HALF * 2.0, 2.0, road_len)
	med_col.shape = med_shape
	med_body.add_child(med_col)
	add_child(med_body)

	# Dashed lane dividers on both carriageways (2 lane lines per side = 3 lanes each)
	var dash_box := BoxMesh.new()
	dash_box.size = Vector3(0.18, 0.02, 4.2)
	var lane_lines: Array[float] = [-8.8, -5.2, 5.4, 8.9]
	var curb_seg := BoxMesh.new()
	curb_seg.size = Vector3(0.24, 0.28, 3.0)
	var hedge_box := BoxMesh.new()
	hedge_box.size = Vector3(0.95, 0.44, 16.0)

	var z := z_start
	var step_idx := 0
	while z > z_end:
		for lx in lane_lines:
			_queue(dash_box, white_mat, Vector3(lx, 0.052, z))
		var cm: Material = yellow_mat if step_idx % 2 == 0 else curb_black
		_queue(curb_seg, cm, Vector3(-DhakaRoute.MEDIAN_HALF, 0.16, z))
		_queue(curb_seg, cm, Vector3(DhakaRoute.MEDIAN_HALF, 0.16, z))
		_queue(curb_seg, cm, Vector3(-DhakaRoute.ROAD_HALF, 0.12, z))
		_queue(curb_seg, cm, Vector3(DhakaRoute.ROAD_HALF, 0.12, z))
		if step_idx % 3 == 0:
			_queue(hedge_box, leaf_mat, Vector3(0.0, 0.50, z))
		step_idx += 1
		z -= 10.0

func _build_mrt_viaduct_and_lamps() -> void:
	# Authentic Dhaka MRT Line-6 elevated viaduct ONLY from Farmgate (-1700) -> Mirpur 10 (-4180)!
	# (Azimpur -> New Market -> Science Lab -> Kalabagan stays open-sky just like real Mirpur Road!)
	var mrt_len: float = DhakaRoute.MRT_START_Z - DhakaRoute.MRT_END_Z
	var mrt_center: float = (DhakaRoute.MRT_START_Z + DhakaRoute.MRT_END_Z) * 0.5

	var conc_mat := _make_mat(Color(0.76, 0.77, 0.75), 0.9)
	var deck_mat := _make_mat(Color(0.70, 0.72, 0.70), 0.88)
	var rail_mat := _make_mat(Color(0.84, 0.85, 0.84), 0.82)
	var mrt_green := _make_mat(Color(0.02, 0.47, 0.34), 0.65)
	var pole_mat := _make_mat(Color(0.42, 0.44, 0.48), 0.58)

	var deck := MeshInstance3D.new()
	var deck_box := BoxMesh.new()
	deck_box.size = Vector3(7.2, 0.65, mrt_len)
	deck.mesh = deck_box
	deck.material_override = deck_mat
	deck.position = Vector3(0.0, 8.65, mrt_center)
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(deck)

	var parapet_box := BoxMesh.new()
	parapet_box.size = Vector3(0.25, 0.82, mrt_len)
	var stripe_box := BoxMesh.new()
	stripe_box.size = Vector3(0.10, 0.28, mrt_len)
	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		var pr := MeshInstance3D.new()
		pr.mesh = parapet_box
		pr.material_override = rail_mat
		pr.position = Vector3(side * 3.55, 9.35, mrt_center)
		pr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pr)

		var st := MeshInstance3D.new()
		st.mesh = stripe_box
		st.material_override = mrt_green
		st.position = Vector3(side * 3.70, 9.0, mrt_center)
		st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(st)

	# Viaduct piers only along MRT-6 section; street lamps along ENTIRE Azimpur -> Mirpur 10 route!
	var pier_box := BoxMesh.new()
	pier_box.size = Vector3(1.8, 8.2, 1.8)
	var cap_box := BoxMesh.new()
	cap_box.size = Vector3(6.2, 0.85, 2.2)
	var pole_box := BoxMesh.new()
	pole_box.size = Vector3(0.16, 6.2, 0.16)
	var arm_box := BoxMesh.new()
	arm_box.size = Vector3(4.6, 0.14, 0.14)
	var bulb_box := BoxMesh.new()
	bulb_box.size = Vector3(0.55, 0.18, 0.35)
	var pool_mesh := QuadMesh.new()
	pool_mesh.size = Vector2(9.5, 9.5)

	var z := 80.0
	while z >= DhakaRoute.ROAD_MIN_Z:
		if z <= DhakaRoute.MRT_START_Z and not _near_mrt_station(z, 26.0):
			_queue(pier_box, conc_mat, Vector3(0.0, 4.1, z))
			_queue(cap_box, conc_mat, Vector3(0.0, 8.0, z))

		var lz := z - 13.5
		_queue(pole_box, pole_mat, Vector3(0.0, 3.1, lz))
		_queue(arm_box, pole_mat, Vector3(0.0, 6.1, lz))
		for s in [-2.2, 2.2]:
			_queue(bulb_box, _lamp_bulb_mat, Vector3(float(s), 6.02, lz))
			var pool := MeshInstance3D.new()
			pool.mesh = pool_mesh
			pool.material_override = _lamp_pool_mat
			pool.position = Vector3(float(s) * 2.4, 0.06, lz)
			pool.rotation_degrees.x = -90.0
			pool.visible = false
			pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(pool)
			_lamp_pools.append(pool)
		z -= 27.0

func _near_mrt_station(z: float, margin: float) -> bool:
	for st in DhakaRoute.MRT_STATIONS:
		if absf(float(st["z"]) - z) < margin:
			return true
	return false

func _build_metro_trains() -> void:
	var metro_tex := _make_metro_tex()
	var body_mat := _make_mat(Color(1, 1, 1), 0.45, 0.15)
	body_mat.albedo_texture = metro_tex
	var roof_mat := _make_mat(Color(0.90, 0.92, 0.95), 0.5)
	var nose_mat := _make_emissive_mat(Color(1.0, 0.95, 0.78), 3.0)
	var car_box := BoxMesh.new()
	car_box.size = Vector3(2.85, 3.1, 15.6)
	var nose_box := BoxMesh.new()
	nose_box.size = Vector3(1.8, 0.42, 0.25)

	var defs := [
		{"x": -1.8, "z": -1980.0, "dir": -1.0, "speed": 22.0},
		{"x":  1.8, "z": -2420.0, "dir":  1.0, "speed": 26.0},
		{"x": -1.8, "z": -3020.0, "dir": -1.0, "speed": 25.0},
		{"x":  1.8, "z": -3680.0, "dir":  1.0, "speed": 24.0},
	]
	for d in defs:
		var train_root := Node3D.new()
		train_root.position = Vector3(float(d["x"]), 10.65, float(d["z"]))
		for c_idx in range(4):
			var cz := float(c_idx) * 16.4 * -float(d["dir"])
			var car := MeshInstance3D.new()
			car.mesh = car_box
			car.material_override = body_mat
			car.position = Vector3(0.0, 0.0, cz)
			car.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			train_root.add_child(car)
			var roof := MeshInstance3D.new()
			var rbox := BoxMesh.new()
			rbox.size = Vector3(2.6, 0.24, 15.4)
			roof.mesh = rbox
			roof.material_override = roof_mat
			roof.position = Vector3(0.0, 1.62, cz)
			roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			train_root.add_child(roof)
		var nose := MeshInstance3D.new()
		nose.mesh = nose_box
		nose.material_override = nose_mat
		nose.position = Vector3(0.0, -0.45, float(d["dir"]) * 8.0)
		train_root.add_child(nose)
		add_child(train_root)
		_metro_trains.append({"node": train_root, "dir": float(d["dir"]), "speed": float(d["speed"])})

func _build_cityscape() -> void:
	var bld_box := BoxMesh.new()
	bld_box.size = Vector3(1.0, 1.0, 1.0)
	var tank_box := BoxMesh.new()
	tank_box.size = Vector3(1.8, 2.0, 1.8)
	var tank_mat := _make_mat(Color(0.06, 0.36, 0.76), 0.5)
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.20
	trunk_mesh.bottom_radius = 0.32
	trunk_mesh.height = 4.2
	trunk_mesh.radial_segments = 6
	var trunk_mat := _make_mat(Color(0.36, 0.24, 0.14), 0.95)
	var canopy_mesh := SphereMesh.new()
	canopy_mesh.radius = 2.4
	canopy_mesh.height = 3.4
	canopy_mesh.radial_segments = 7
	canopy_mesh.rings = 4
	var leaf_mat := _make_mat(Color(0.14, 0.42, 0.18), 0.92)
	var leaf_bright := _make_mat(Color(0.22, 0.56, 0.22), 0.90)
	var krish_mat := _make_mat(Color(0.92, 0.26, 0.14), 0.88) # Krishnachura bloom!

	var bridge_steel := _make_mat(Color(0.22, 0.36, 0.48), 0.6)
	var bridge_rail := _make_mat(Color(0.84, 0.88, 0.92), 0.55)
	var pole_mat := _make_mat(Color(0.42, 0.44, 0.48), 0.6)

	for s_info in DhakaRoute.SHOP_SIGNS:
		var sm := _make_mat(s_info["bg"], 0.6)
		_sign_mats.append(sm)

	var z := 60.0
	var i := 0
	while z >= DhakaRoute.ROAD_MIN_Z + 20.0:
		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			var s_idx := float(i * 7 + (3 if side > 0.0 else 0))
			var r1 := _seeded(s_idx)
			var r2 := _seeded(s_idx + 1.0)
			var w := 13.0 + r1 * 8.0
			var h := 11.0 + pow(r2, 0.85) * 30.0
			var d := 18.0 + r1 * 5.0
			var bx: float = side * (DhakaRoute.ROAD_HALF + 10.5 + w * 0.5)
			var style := int(floor(_seeded(s_idx + 2.0) * 4.0)) % 4

			var near_stop := false
			if side < 0.0:
				for st in DhakaRoute.STOPS:
					if absf(float(st["z"]) - z) < 18.0:
						near_stop = true
						break

			var bld := MeshInstance3D.new()
			bld.mesh = bld_box
			bld.material_override = _bld_day_mats[style]
			bld.position = Vector3(bx, h * 0.5, z)
			bld.scale = Vector3(w, h, d)
			bld.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(bld)
			_bld_nodes.append({"mesh": bld, "style": style})

			# Rooftop blue water tank (classic Dhaka skyline detail!)
			if r1 > 0.45:
				_queue(tank_box, tank_mat, Vector3(bx - side * 2.0, h + 1.0, z + 2.0))

			# Bengali-style shop signboard on ground floor
			if not near_stop and r2 > 0.30:
				var shop_idx := int(floor(_seeded(s_idx + 3.0) * float(DhakaRoute.SHOP_SIGNS.size()))) % DhakaRoute.SHOP_SIGNS.size()
				var s_info: Dictionary = DhakaRoute.SHOP_SIGNS[shop_idx]
				var sx: float = bx - side * (w * 0.5 + 0.16)
				var s_quad := MeshInstance3D.new()
				var sb := BoxMesh.new()
				sb.size = Vector3(0.22, 2.2, minf(11.0, d * 0.65))
				s_quad.mesh = sb
				s_quad.material_override = _sign_mats[shop_idx]
				s_quad.position = Vector3(sx, 4.2, z)
				s_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(s_quad)

				var lbl := Label3D.new()
				lbl.text = String(s_info["txt"])
				lbl.font_size = 42
				lbl.pixel_size = 0.018
				lbl.modulate = s_info["fg"]
				lbl.outline_size = 6
				lbl.outline_modulate = Color(0, 0, 0, 0.7)
				lbl.position = Vector3(sx - side * 0.18, 4.2, z)
				lbl.rotation_degrees.y = 90.0 if side < 0.0 else -90.0
				lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(lbl)

			# Real organic branching Dhaka trees (dhaka_tree.glb & krishnachura_tree.glb — NO flat balls!)
			# (placed in dedicated _build_real_landmarks_and_trees pass for clean performance)

		# Roadside billboard on oncoming side
		if i % 9 == 3:
			var bp_mesh := BoxMesh.new()
			bp_mesh.size = Vector3(0.35, 8.4, 0.35)
			_queue(bp_mesh, pole_mat, Vector3(DhakaRoute.ROAD_HALF + 3.8, 4.2, z + 4.0))
			_add_billboard_panel(Vector3(DhakaRoute.ROAD_HALF + 3.8, 8.5, z + 4.25), -20.0, i % DhakaRoute.BILLBOARDS.size(), Vector2(8.4, 4.2))

		z -= 26.0
		i += 1

	_build_real_landmarks_and_trees()

func _build_real_landmarks_and_trees() -> void:
	# 1. Iconic NEW MARKET DHAKA Heritage Triple-Arch Gate (left sidewalk at z = -460m!)
	var nm_sc := load("res://assets/models/landmarks/new_market_gate.glb") as PackedScene
	if nm_sc:
		var nm := nm_sc.instantiate() as Node3D
		nm.position = Vector3(-DhakaRoute.ROAD_HALF - 4.4, 0.22, -460.0)
		for mi in nm.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(nm)
		var nm_lbl := Label3D.new()
		nm_lbl.text = "NEW MARKET • DHAKA"
		nm_lbl.font_size = 54
		nm_lbl.pixel_size = 0.014
		nm_lbl.modulate = Color(1.0, 0.90, 0.48)
		nm_lbl.outline_size = 8
		nm_lbl.outline_modulate = Color(0.28, 0.08, 0.06, 0.95)
		nm_lbl.position = Vector3(-DhakaRoute.ROAD_HALF - 3.05, 8.15, -460.0)
		nm_lbl.rotation_degrees.y = 90.0
		add_child(nm_lbl)

	# 2. Iconic Dhaka MRT Line-6 Elevated Metro Stations (Farmgate, Agargaon, Shewrapara, Kazipara, Mirpur 10)
	var mrt_sc := load("res://assets/models/landmarks/mrt_station.glb") as PackedScene
	if mrt_sc:
		for st_info in DhakaRoute.MRT_STATIONS:
			var sz: float = float(st_info["z"])
			var st := mrt_sc.instantiate() as Node3D
			st.position = Vector3(0.0, 0.0, sz)
			for mi in st.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(st)
			var mlbl := Label3D.new()
			mlbl.text = "MRT-6 • %s" % String(st_info["name"])
			mlbl.font_size = 64
			mlbl.pixel_size = 0.018
			mlbl.modulate = Color(0.98, 0.96, 0.80)
			mlbl.outline_size = 10
			mlbl.outline_modulate = Color(0.01, 0.25, 0.16, 0.95)
			mlbl.position = Vector3(0.0, 11.4, sz + 22.8)
			add_child(mlbl)

	# 3. Curved Steel-Truss Dhaka Foot Overbridges (New Market, Science Lab, Kalabagan, Bijoy Sarani)
	var fob_sc := load("res://assets/models/landmarks/foot_overbridge.glb") as PackedScene
	if fob_sc:
		for ob in DhakaRoute.OVERBRIDGES:
			var oz: float = float(ob["z"])
			var fob := fob_sc.instantiate() as Node3D
			fob.position = Vector3(0.0, 0.0, oz)
			for mi in fob.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(fob)

	# 4. Iconic MIRPUR 10 GOLCHATTAR Monument & Fountain finale!
	var m10_sc := load("res://assets/models/landmarks/mirpur10_roundabout.glb") as PackedScene
	if m10_sc:
		var m10 := m10_sc.instantiate() as Node3D
		m10.position = Vector3(0.0, 0.0, DhakaRoute.ROUTE_END_Z - 42.0)
		for mi in m10.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m10)
		var ml := Label3D.new()
		ml.text = "MIRPUR 10 ROUNDABOUT"
		ml.font_size = 68
		ml.pixel_size = 0.020
		ml.modulate = Color(1.0, 0.90, 0.42)
		ml.outline_size = 10
		ml.outline_modulate = Color(0.04, 0.18, 0.12, 0.95)
		ml.position = Vector3(0.0, 10.6, DhakaRoute.ROUTE_END_Z - 36.0)
		add_child(ml)

	# 5. Organic Multi-Branch Dhaka Trees & Red-Orange Krishnachura Blooms along both sidewalks!
	var tr_sc := load("res://assets/models/landmarks/dhaka_tree.glb") as PackedScene
	var kr_sc := load("res://assets/models/landmarks/krishnachura_tree.glb") as PackedScene
	if tr_sc and kr_sc:
		var tz := 40.0
		var tidx := 0
		while tz >= DhakaRoute.ROAD_MIN_Z + 40.0:
			for side_v in [-1.0, 1.0]:
				var side: float = float(side_v)
				var near_s := false
				if side < 0.0:
					for st in DhakaRoute.STOPS:
						if absf(float(st["z"]) - tz) < 22.0:
							near_s = true
							break
				if near_s:
					continue
				var is_krish := _seeded(float(tidx * 19 + side)) > 0.64
				var t_inst := (kr_sc if is_krish else tr_sc).instantiate() as Node3D
				var sc: float = 0.85 + _seeded(float(tidx * 11 + side)) * 0.42
				t_inst.position = Vector3(side * (DhakaRoute.ROAD_HALF + 2.8), 0.22, tz)
				t_inst.rotation_degrees.y = _seeded(float(tidx * 7 + side)) * 360.0
				t_inst.scale = Vector3.ONE * sc
				for mi in t_inst.find_children("*", "MeshInstance3D", true, false):
					(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(t_inst)
			tz -= 46.0
			tidx += 1

func _build_skyline_towers() -> void:
	# Uses user's super_low-poly_background_buildings.glb (deduplicated & trimmed < 750 tris/tower!)
	var skyline_scene: PackedScene = load("res://assets/models/buildings/dhaka_skyline.glb") as PackedScene
	if skyline_scene == null:
		return
	var sample_root: Node3D = skyline_scene.instantiate() as Node3D
	var tower_templates: Array[Node3D] = []
	for ch in sample_root.get_children():
		if ch is Node3D:
			var nm: String = ch.name
			if "city block" in nm.to_lower():
				continue
			tower_templates.append(ch as Node3D)

	if not tower_templates.is_empty():
		var z := -80.0
		var ti := 0
		while z >= DhakaRoute.ROAD_MIN_Z + 120.0:
			for side_v in [-1.0, 1.0]:
				var side: float = float(side_v)
				var src_t: Node3D = tower_templates[(ti + (1 if side > 0.0 else 0)) % tower_templates.size()]
				var dup := src_t.duplicate() as Node3D
				var tx: float = side * (DhakaRoute.ROAD_HALF + 56.0 + _seeded(float(ti * 13 + side)) * 26.0)
				dup.position = Vector3(tx, 0.0, z + (_seeded(float(ti * 7)) - 0.5) * 40.0)
				dup.rotation_degrees.y = _seeded(float(ti * 11 + side)) * 360.0
				var sc: float = 0.65 + _seeded(float(ti * 17)) * 0.45
				dup.scale = Vector3.ONE * sc
				for mi in dup.find_children("*", "MeshInstance3D", true, false):
					(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(dup)
			z -= 190.0
			ti += 1
	sample_root.free()

func _near_any_signal(z: float, margin: float) -> bool:
	for sg in DhakaRoute.SIGNALS:
		if absf(float(sg["z"]) - z) < margin:
			return true
	return false

func _add_billboard_panel(pos: Vector3, yaw_deg: float, bb_idx: int, sz: Vector2) -> void:
	var info: Dictionary = DhakaRoute.BILLBOARDS[bb_idx]
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees.y = yaw_deg

	var panel := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(sz.x, sz.y, 0.16)
	panel.mesh = pm
	panel.material_override = _make_mat(info["bg"], 0.55)
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(panel)

	var l1 := Label3D.new()
	l1.text = String(info["t1"])
	l1.font_size = 54
	l1.pixel_size = sz.y * 0.0085
	l1.modulate = info["fg"]
	l1.position = Vector3(0.0, sz.y * 0.14, 0.10)
	holder.add_child(l1)

	var l2 := Label3D.new()
	l2.text = String(info["t2"])
	l2.font_size = 34
	l2.pixel_size = sz.y * 0.0075
	l2.modulate = Color(0.92, 0.96, 1.0)
	l2.position = Vector3(0.0, -sz.y * 0.22, 0.10)
	holder.add_child(l2)

	add_child(holder)

func _build_bus_stops() -> void:
	var roof_mat := _make_mat(Color(0.04, 0.48, 0.34), 0.7)
	var pillar_mat := _make_mat(Color(0.22, 0.32, 0.44), 0.65)
	var bay_mat := StandardMaterial3D.new()
	bay_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bay_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bay_mat.albedo_color = Color(0.08, 0.92, 0.54, 0.34)

	var roof_mesh := BoxMesh.new()
	roof_mesh.size = Vector3(3.0, 0.24, 10.6)
	var pil_mesh := BoxMesh.new()
	pil_mesh.size = Vector3(0.22, 3.2, 0.22)
	var bay_mesh := QuadMesh.new()
	bay_mesh.size = Vector2(5.2, 18.0)

	for idx in range(DhakaRoute.STOPS.size()):
		if idx == 0:
			_stop_visuals.append({"bay": null})
			continue
		var st: Dictionary = DhakaRoute.STOPS[idx]
		var sz: float = float(st["z"])

		# Glowing stopping bay on left curb asphalt
		var bay := MeshInstance3D.new()
		bay.mesh = bay_mesh
		bay.material_override = bay_mat.duplicate()
		bay.position = Vector3(-10.2, 0.06, sz)
		bay.rotation_degrees.x = -90.0
		bay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bay)

		# Shelter on left sidewalk
		var roof := MeshInstance3D.new()
		roof.mesh = roof_mesh
		roof.material_override = roof_mat
		roof.position = Vector3(-15.0, 3.35, sz)
		add_child(roof)

		for pz in [-4.5, 4.5]:
			var pil := MeshInstance3D.new()
			pil.mesh = pil_mesh
			pil.material_override = pillar_mat
			pil.position = Vector3(-16.1, 1.65, sz + float(pz))
			add_child(pil)

		# Stop signboard facing oncoming bus
		var board := MeshInstance3D.new()
		var bb := BoxMesh.new()
		bb.size = Vector3(4.6, 1.4, 0.16)
		board.mesh = bb
		board.material_override = _make_mat(Color(0.02, 0.37, 0.27), 0.5)
		board.position = Vector3(-14.2, 4.35, sz)
		add_child(board)

		var slbl := Label3D.new()
		slbl.text = "BUS STOP\n%s" % String(st["name"]).to_upper()
		slbl.font_size = 44
		slbl.pixel_size = 0.011
		slbl.modulate = Color(1.0, 0.94, 0.62)
		slbl.outline_size = 6
		slbl.outline_modulate = Color(0.02, 0.15, 0.10, 0.9)
		slbl.position = Vector3(-14.2, 4.35, sz + 0.11)
		add_child(slbl)

		_stop_visuals.append({"bay": bay})

func _build_traffic_signals() -> void:
	var pole_mat := _make_mat(Color(0.32, 0.34, 0.38), 0.55)
	var box_mat := _make_mat(Color(0.08, 0.09, 0.11), 0.7)
	var stripe_mat := _make_mat(Color(0.92, 0.94, 0.96), 0.8)

	var zebra_box := BoxMesh.new()
	zebra_box.size = Vector3(1.1, 0.025, 5.2)
	var pole_box := BoxMesh.new()
	pole_box.size = Vector3(0.28, 7.6, 0.28)
	var arm_box := BoxMesh.new()
	arm_box.size = Vector3(13.0, 0.24, 0.24)
	var housing_box := BoxMesh.new()
	housing_box.size = Vector3(1.1, 2.5, 0.55)
	var lamp_box := BoxMesh.new()
	lamp_box.size = Vector3(0.62, 0.58, 0.10)

	for sg in DhakaRoute.SIGNALS:
		var sz: float = float(sg["z"])

		# Zebra crossing across both carriageways
		var zx := -DhakaRoute.ROAD_HALF + 1.4
		while zx <= DhakaRoute.ROAD_HALF - 1.4:
			if absf(zx) > DhakaRoute.MEDIAN_HALF + 0.4:
				_queue(zebra_box, stripe_mat, Vector3(zx, 0.055, sz))
			zx += 2.2

		# Gantry pole on player left side
		_queue(pole_box, pole_mat, Vector3(-DhakaRoute.ROAD_HALF - 0.5, 3.8, sz))
		_queue(arm_box, pole_mat, Vector3(-7.2, 7.2, sz))
		_queue(housing_box, box_mat, Vector3(-7.2, 6.5, sz))

		var lr := MeshInstance3D.new()
		lr.mesh = lamp_box
		lr.material_override = _mat_off_red
		lr.position = Vector3(-7.2, 7.2, sz + 0.30)
		add_child(lr)

		var ly := MeshInstance3D.new()
		ly.mesh = lamp_box
		ly.material_override = _mat_off_yel
		ly.position = Vector3(-7.2, 6.5, sz + 0.30)
		add_child(ly)

		var lg := MeshInstance3D.new()
		lg.mesh = lamp_box
		lg.material_override = _mat_off_grn
		lg.position = Vector3(-7.2, 5.8, sz + 0.30)
		add_child(lg)

		_signal_lamps.append({"red": lr, "yellow": ly, "green": lg})

func _build_rain_system() -> void:
	_rain_particles = CPUParticles3D.new()
	_rain_particles.name = "DhakaRain"
	_rain_particles.amount = 220
	_rain_particles.lifetime = 0.75
	_rain_particles.emitting = false
	_rain_particles.preprocess = 0.5
	_rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain_particles.emission_box_extents = Vector3(18.0, 2.0, 22.0)
	_rain_particles.direction = Vector3(-0.15, -1.0, 0.08)
	_rain_particles.spread = 4.0
	_rain_particles.initial_velocity_min = 24.0
	_rain_particles.initial_velocity_max = 30.0
	_rain_particles.gravity = Vector3(0.0, -9.8, 0.0)
	var drop := BoxMesh.new()
	drop.size = Vector3(0.025, 0.75, 0.025)
	_rain_particles.mesh = drop
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color = Color(0.84, 0.92, 1.0, 0.42)
	_rain_particles.material_override = rmat
	_rain_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rain_particles)

func _process(delta: float) -> void:
	_pulse_time += delta

	# Animate overhead MRT Line-6 metro trains strictly along Farmgate -> Mirpur 10!
	for tr in _metro_trains:
		var n: Node3D = tr["node"]
		var d: float = float(tr["dir"])
		var spd: float = float(tr["speed"])
		n.position.z += d * spd * delta
		if n.position.z < DhakaRoute.MRT_END_Z + 20.0:
			n.position.z = DhakaRoute.MRT_START_Z - 40.0
		elif n.position.z > DhakaRoute.MRT_START_Z - 20.0:
			n.position.z = DhakaRoute.MRT_END_Z + 40.0

	# Update traffic signal lamps
	for i in range(_signal_lamps.size()):
		var st := DhakaRoute.get_signal_state(i, sim_time)
		var lamps: Dictionary = _signal_lamps[i]
		(lamps["red"] as MeshInstance3D).material_override = _mat_on_red if st == "red" else _mat_off_red
		(lamps["yellow"] as MeshInstance3D).material_override = _mat_on_yel if st == "yellow" else _mat_off_yel
		(lamps["green"] as MeshInstance3D).material_override = _mat_on_grn if st == "green" else _mat_off_grn

	# Pulse active stop bays
	var alpha := 0.24 + sin(_pulse_time * 4.5) * 0.14
	for sv in _stop_visuals:
		var bay: MeshInstance3D = sv["bay"]
		if bay and bay.visible:
			(bay.material_override as StandardMaterial3D).albedo_color.a = alpha

	# Keep rain box centered above bus
	if _rain_particles and _bus:
		_rain_particles.global_position = _bus.global_position + Vector3(0.0, 14.0, -8.0)

	# Smooth Auto Day/Night cycle progression!
	if _auto_mode:
		_day_phase = fposmod(_day_phase + delta / DhakaRoute.AUTO_CYCLE_SECONDS, 1.0)
		_auto_tick += delta
		if _auto_tick >= 0.25:
			_auto_tick = 0.0
			var sampled: Dictionary = DhakaRoute.sample_auto_env(_day_phase)
			_auto_label = String(sampled["label"])
			_apply_env_dict(sampled)

# --- Public API called by GameManager ---

func mark_stop_boarded(idx: int, boarded: bool) -> void:
	if idx <= 0 or idx >= _stop_visuals.size():
		return
	var sv: Dictionary = _stop_visuals[idx]
	if sv["bay"]:
		(sv["bay"] as Node3D).visible = not boarded

func reset_stops() -> void:
	for i in range(1, _stop_visuals.size()):
		mark_stop_boarded(i, false)

func set_environment_preset(preset_key: String) -> void:
	if not DhakaRoute.ENV_PRESETS.has(preset_key):
		return
	_current_env = preset_key
	_auto_mode = (preset_key == "auto")
	if _auto_mode:
		var sampled: Dictionary = DhakaRoute.sample_auto_env(_day_phase)
		_auto_label = String(sampled["label"])
		_apply_env_dict(sampled)
	else:
		var p: Dictionary = DhakaRoute.ENV_PRESETS[preset_key]
		_auto_label = String(p["label"])
		_apply_env_dict(p)

func _apply_env_dict(p: Dictionary) -> void:
	var new_night: bool = bool(p["night"])
	var new_lamps: bool = bool(p["lamps_on"])
	var new_rain: bool = bool(p["rain"])

	if _world_env and _world_env.environment:
		var env := _world_env.environment
		env.ambient_light_color = p["amb_color"]
		env.ambient_light_energy = float(p["amb_energy"])
		env.fog_light_color = p["fog_color"]
		env.fog_density = float(p["fog_density"])
		if env.sky and env.sky.sky_material is ProceduralSkyMaterial:
			var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
			sky_mat.sky_top_color = p["sky_top"]
			sky_mat.sky_horizon_color = p["sky_horizon"]
			sky_mat.ground_bottom_color = p["ground_bottom"]
			sky_mat.ground_horizon_color = p["ground_horizon"]

	if _sun:
		_sun.light_color = p["sun_color"]
		_sun.light_energy = float(p["sun_energy"])
		_sun.rotation_degrees = Vector3(float(p["sun_pitch_deg"]), float(p["sun_yaw_deg"]), 0.0)

	# Switch building facade day/night lit windows only when state changes
	if new_night != _is_night:
		_is_night = new_night
		for item in _bld_nodes:
			var m: MeshInstance3D = item["mesh"]
			var st: int = int(item["style"])
			m.material_override = _bld_night_mats[st] if _is_night else _bld_day_mats[st]

	# Toggle street lamp glow, warm pools & vehicle headlights only when state changes
	if new_lamps != _lamps_on:
		_lamps_on = new_lamps
		if _lamps_on:
			_lamp_bulb_mat.albedo_color = Color(1.0, 0.90, 0.52)
			_lamp_bulb_mat.emission_enabled = true
			_lamp_bulb_mat.emission = Color(1.0, 0.85, 0.42)
			_lamp_bulb_mat.emission_energy_multiplier = 2.6
		else:
			_lamp_bulb_mat.albedo_color = Color(0.55, 0.55, 0.58)
			_lamp_bulb_mat.emission_enabled = false
		for pool in _lamp_pools:
			pool.visible = _lamps_on
		if traffic_node and traffic_node.has_method("set_lights_on"):
			traffic_node.call("set_lights_on", _lamps_on)

	if new_rain != _is_rain:
		_is_rain = new_rain
		if _rain_particles:
			_rain_particles.emitting = _is_rain

func get_current_env() -> String:
	return _current_env

func get_env_label() -> String:
	return _auto_label

func are_lamps_on() -> bool:
	return _lamps_on
