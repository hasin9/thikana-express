extends Node3D
class_name HighwayBuilder

## REAL CURVING OpenStreetMap Azimpur -> Mirpur 10 Dhaka Corridor (60 FPS Mobile Optimized!)
## - Builds actual curved 3D road, median, sidewalks, lane markings & MRT-6 viaduct
##   along DhakaRoute.SPLINE_PTS using SurfaceTool ArrayMeshes (NOT straight boxes!)
## - Places user's optimized real_tree_a.glb & real_tree_b.glb + Krishnachura blooms
## - Places all 6 architectural landmarks (New Market Gate, 5 MRT-6 Stations, 4 Foot Overbridges,
##   Mirpur 10 Roundabout) aligned precisely tangent to the real curving avenue!
## - Strict visibility_range_end culling + zero shadow casting on static world = ZERO LAG!

@export var env_preset: String = "auto"

var sim_time: float = 0.0
var traffic_node: Node3D
var npc_node: Node3D
var _world_env: WorldEnvironment
var _sun: DirectionalLight3D
var _bus: Node3D

var _metro_trains: Array[Dictionary] = []   # [{node, s, dir, speed}]
var _signal_lamps: Array[Dictionary] = []   # [{red, yellow, green}]
var _stop_visuals: Array[Dictionary] = []   # [{bay}]
var _bld_day_mats: Array[StandardMaterial3D] = []
var _bld_night_mats: Array[StandardMaterial3D] = []
var _bld_nodes: Array[Dictionary] = []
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
var _day_phase: float = 0.38
var _auto_tick: float = 0.0
var _auto_label: String = "AUTO 09:07"
var _is_night: bool = false
var _lamps_on: bool = false
var _is_rain: bool = false
var _pulse_time: float = 0.0
var _day_sky_mat: PanoramaSkyMaterial
var _proc_sky_mat: ProceduralSkyMaterial

func _ready() -> void:
	_world_env = get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment
	_sun = get_parent().get_node_or_null("Sun") as DirectionalLight3D
	_bus = get_parent().get_node_or_null("ThikanaBus") as Node3D

	_init_shared_materials()
	_init_skies()
	_build_ground_plane()
	_build_azimpur_terminal()
	_build_curved_road_and_viaduct()
	_build_curved_barriers()
	_build_metro_trains()
	_build_curved_cityscape()
	_build_real_landmarks_and_trees()
	_build_bus_stops()
	_build_traffic_signals()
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

	# Photo-realistic `game` building facades (6 distinct Dhaka apartment/glass/brick/shop styles!)
	for style in range(6):
		var fac_tex: Texture2D = load("res://assets/textures/game_city/bld_facade_%d.png" % style) as Texture2D
		if fac_tex == null:
			fac_tex = _make_building_tex(style % 4, false)
		var dm := StandardMaterial3D.new()
		dm.albedo_texture = fac_tex
		dm.roughness = 0.80
		dm.metallic = 0.16 if style == 1 else 0.02
		dm.uv1_scale = Vector3(1.0, 1.0, 1.0)
		dm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_bld_day_mats.append(dm)

		var nm := StandardMaterial3D.new()
		nm.albedo_texture = fac_tex
		nm.albedo_color = Color(0.55, 0.56, 0.64)
		nm.roughness = 0.82
		nm.emission_enabled = true
		nm.emission_texture = fac_tex
		nm.emission_energy_multiplier = 0.40
		nm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_bld_night_mats.append(nm)

func _make_asphalt_tex() -> ImageTexture:
	# High-res 256x256 weathered realistic Dhaka asphalt with aggregate grain & tire wear!
	var w := 256; var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new(); rng.seed = 2026
	for y in range(h):
		var fy: float = float(y) / float(h)
		var patch: float = sin(fy * TAU * 2.0) * 0.012
		for x in range(w):
			var u: float = float(x) / float(w)
			var n: float = rng.randf_range(-0.045, 0.045)
			var fine: float = sin(float(x) * 0.45 + float(y) * 0.25) * 0.009
			# Darker polished tire-wear tracks in all 6 Dhaka lanes
			var wear: float = 0.0
			for tr_u in [0.12, 0.22, 0.34, 0.42, 0.58, 0.66, 0.78, 0.88]:
				var d: float = absf(u - tr_u)
				if d < 0.032:
					wear = minf(wear, -0.052 * (1.0 - d / 0.032))
			# Dusty gritty edges near sidewalks & median
			var dust: float = 0.0
			if u < 0.055 or u > 0.945: dust = 0.065
			elif absf(u - 0.5) < 0.065: dust = 0.038
			var base: float = clampf(0.20 + n + fine + patch + wear + dust * 0.45, 0.09, 0.36)
			img.set_pixel(x, y, Color(base + dust * 0.25, base + dust * 0.18, base + 0.006, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _make_sidewalk_tex() -> ImageTexture:
	# Realistic dusty warm-grey concrete Dhaka paving blocks (never blinding white!)
	var w := 128; var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new(); rng.seed = 909
	for y in range(h):
		for x in range(w):
			var seam: bool = (x % 32 < 2) or (y % 32 < 2)
			var n: float = rng.randf_range(-0.035, 0.035)
			var tile_var: float = float(((x / 32) * 7 + (y / 32) * 13) % 5) * 0.012
			var v: float = (0.28 if seam else 0.44 + tile_var) + n
			img.set_pixel(x, y, Color(v, v * 0.96, v * 0.89, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _make_concrete_tex() -> ImageTexture:
	# Realistic precast segmental viaduct concrete with joints & subtle rain weathering
	var w := 128; var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new(); rng.seed = 777
	for y in range(h):
		var streak: float = sin(float(y) * 0.14) * 0.018
		for x in range(w):
			var joint: bool = (y % 64 < 2) or (x % 64 == 0)
			var n: float = rng.randf_range(-0.025, 0.025)
			var v: float = (0.34 if joint else 0.56 + streak) + n
			img.set_pixel(x, y, Color(v, v + 0.008, v, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _make_building_tex(style: int, is_night: bool) -> ImageTexture:
	# Crisp high-res 256x512 realistic Dhaka building facades!
	var w := 256; var h := 512
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new(); rng.seed = 400 + style * 77
	if style == 0:
		# Modern Dhaka Glass Corporate Tower (teal-blue curtain wall + aluminum mullions + spandrels)
		img.fill(Color(0.06, 0.10, 0.16) if is_night else Color(0.14, 0.25, 0.36))
		for r in range(14):
			var y0 := r * 36
			img.fill_rect(Rect2i(0, y0, w, 7), Color(0.10, 0.13, 0.18) if is_night else Color(0.24, 0.29, 0.35))
			img.fill_rect(Rect2i(0, y0 + 7, w, 2), Color(0.32, 0.38, 0.44))
			for col in range(8):
				var x0 := col * 32 + 3
				var lit := is_night and rng.randf() > 0.42
				var sky_var := rng.randf_range(-0.05, 0.08)
				var wc: Color
				if lit:
					wc = Color(0.99, 0.88, 0.56) if rng.randf() > 0.32 else Color(0.66, 0.86, 0.98)
				elif is_night:
					wc = Color(0.05, 0.08, 0.14)
				else:
					wc = Color(0.18 + sky_var, 0.34 + sky_var, 0.49 + sky_var)
				img.fill_rect(Rect2i(x0, y0 + 10, 26, 23), wc)
				# Subtle diagonal sky reflection glint on glass pane
				if not is_night:
					img.fill_rect(Rect2i(x0 + 2, y0 + 12, 6, 19), wc.lightened(0.22))
					img.fill_rect(Rect2i(x0 + 11, y0 + 11, 13, 7), wc.darkened(0.16))
	elif style == 1:
		# Classic Dhaka Cream/Warm Plaster Apartment with recessed balconies & AC units
		img.fill(Color(0.22, 0.20, 0.18) if is_night else Color(0.66, 0.61, 0.54))
		for r in range(10):
			var y0 := r * 48 + 4
			img.fill_rect(Rect2i(0, y0, w, 4), Color(0.46, 0.42, 0.37))
			img.fill_rect(Rect2i(0, y0 + 44, w, 3), Color(0.52, 0.48, 0.42))
			for col in range(4):
				var x0 := col * 62 + 8
				var lit := is_night and rng.randf() > 0.45
				# Recessed dark balcony shadow
				img.fill_rect(Rect2i(x0 - 2, y0 + 8, 48, 32), Color(0.14, 0.14, 0.16) if is_night else Color(0.30, 0.28, 0.26))
				# Glass window / door
				img.fill_rect(Rect2i(x0 + 4, y0 + 12, 34, 24), Color(0.98, 0.84, 0.54) if lit else Color(0.11, 0.15, 0.21))
				img.fill_rect(Rect2i(x0 + 20, y0 + 12, 2, 24), Color(0.34, 0.32, 0.30))
				# Steel balcony railing bars
				img.fill_rect(Rect2i(x0 - 2, y0 + 28, 48, 2), Color(0.22, 0.24, 0.26))
				for b_i in range(0, 48, 6):
					img.fill_rect(Rect2i(x0 - 2 + b_i, y0 + 28, 2, 12), Color(0.20, 0.22, 0.24))
				# Concrete balcony slab + tiny AC unit
				img.fill_rect(Rect2i(x0 - 5, y0 + 38, 54, 5), Color(0.56, 0.52, 0.46))
				if rng.randf() > 0.45:
					img.fill_rect(Rect2i(x0 + 36, y0 + 16, 8, 8), Color(0.76, 0.77, 0.75))
		# Ground floor shop arcade
		img.fill_rect(Rect2i(0, 466, w, 46), Color(0.18, 0.20, 0.24))
		for s in range(4):
			img.fill_rect(Rect2i(s * 64 + 6, 474, 52, 38), Color(0.10, 0.26, 0.22) if s % 2 == 0 else Color(0.14, 0.20, 0.32))
			img.fill_rect(Rect2i(s * 64 + 4, 468, 56, 6), Color(0.78, 0.18, 0.16) if s % 2 == 0 else Color(0.06, 0.44, 0.30))
	elif style == 2:
		# Classic Dhaka Red-Brick Commercial Building with mortar courses & framed windows
		img.fill(Color(0.22, 0.11, 0.09) if is_night else Color(0.46, 0.23, 0.19))
		for y in range(0, h, 8):
			img.fill_rect(Rect2i(0, y, w, 1), Color(0.32, 0.17, 0.14))
			var ox := 0 if ((y / 8) % 2 == 0) else 10
			for x in range(ox, w, 20):
				img.fill_rect(Rect2i(x, y, 1, 8), Color(0.30, 0.16, 0.13))
		for r in range(9):
			var y0 := r * 54 + 10
			img.fill_rect(Rect2i(0, y0 - 4, w, 5), Color(0.56, 0.54, 0.50))
			for col in range(4):
				var x0 := col * 62 + 12
				var lit := is_night and rng.randf() > 0.44
				img.fill_rect(Rect2i(x0 - 3, y0 + 2, 42, 34), Color(0.58, 0.56, 0.52))
				img.fill_rect(Rect2i(x0, y0 + 5, 36, 28), Color(0.99, 0.90, 0.54) if lit else Color(0.09, 0.13, 0.18))
				img.fill_rect(Rect2i(x0 + 17, y0 + 5, 2, 28), Color(0.42, 0.40, 0.38))
				img.fill_rect(Rect2i(x0, y0 + 18, 36, 2), Color(0.42, 0.40, 0.38))
	else:
		# Warm Stone/Concrete Dhaka Shopping Plaza with wide ribbon glass & signage bands
		img.fill(Color(0.18, 0.20, 0.24) if is_night else Color(0.60, 0.62, 0.60))
		for r in range(10):
			var y0 := r * 50 + 4
			img.fill_rect(Rect2i(0, y0, w, 4), Color(0.42, 0.44, 0.45))
			for col in range(4):
				var x0 := col * 62 + 6
				var lit := is_night and rng.randf() > 0.40
				img.fill_rect(Rect2i(x0, y0 + 8, 52, 28), Color(0.99, 0.88, 0.56) if lit else Color(0.12, 0.21, 0.29))
				img.fill_rect(Rect2i(x0 + 25, y0 + 8, 2, 28), Color(0.50, 0.52, 0.52))
			if r == 7: img.fill_rect(Rect2i(6, y0 + 38, w - 12, 9), Color(0.66, 0.14, 0.14))
			elif r == 8: img.fill_rect(Rect2i(6, y0 + 38, w - 12, 9), Color(0.03, 0.44, 0.30))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _make_metro_tex() -> ImageTexture:
	var img := Image.create(128, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.94, 0.96, 0.98))
	img.fill_rect(Rect2i(0, 18, 128, 6), Color(0.02, 0.47, 0.34))
	img.fill_rect(Rect2i(0, 24, 128, 2), Color(0.86, 0.15, 0.15))
	img.fill_rect(Rect2i(0, 26, 128, 6), Color(0.20, 0.25, 0.33))
	for u in range(6, 122, 16):
		img.fill_rect(Rect2i(u, 5, 11, 10), Color(0.06, 0.09, 0.16))
	return ImageTexture.create_from_image(img)

## Helper: build a smooth curved ribbon mesh along DhakaRoute spline [s_from .. s_to]
func _add_ribbon(s_from: float, s_to: float, step: float, lat_l: float, lat_r: float, y: float, uv_tile_v: float, mat: Material, thick: float = 0.0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s: float = s_from
	var prev_l := Vector3.ZERO; var prev_r := Vector3.ZERO; var prev_v: float = 0.0
	var first := true
	while s <= s_to + 0.01:
		var sc: float = minf(s, s_to)
		var fr: Dictionary = DhakaRoute.sample(sc)
		var p: Vector3 = fr["pos"]
		var rt: Vector3 = fr["right"]
		var pl: Vector3 = p + rt * lat_l + Vector3(0.0, y, 0.0)
		var pr: Vector3 = p + rt * lat_r + Vector3(0.0, y, 0.0)
		var v: float = sc / uv_tile_v
		if not first:
			var n_up := Vector3.UP
			# Clockwise winding viewed from +Y so Godot front-face culling keeps curved road visible!
			st.set_normal(n_up); st.set_uv(Vector2(0, prev_v)); st.add_vertex(prev_l)
			st.set_normal(n_up); st.set_uv(Vector2(0, v));      st.add_vertex(pl)
			st.set_normal(n_up); st.set_uv(Vector2(1, v));      st.add_vertex(pr)
			st.set_normal(n_up); st.set_uv(Vector2(0, prev_v)); st.add_vertex(prev_l)
			st.set_normal(n_up); st.set_uv(Vector2(1, v));      st.add_vertex(pr)
			st.set_normal(n_up); st.set_uv(Vector2(1, prev_v)); st.add_vertex(prev_r)
			if thick > 0.0:
				var pb_l: Vector3 = prev_l - Vector3(0.0, thick, 0.0)
				var pb_r: Vector3 = prev_r - Vector3(0.0, thick, 0.0)
				var cb_l: Vector3 = pl - Vector3(0.0, thick, 0.0)
				var cb_r: Vector3 = pr - Vector3(0.0, thick, 0.0)
				# SOLID bottom soffit face (so Metro viaduct NEVER disappears from underneath!)
				var n_dn := Vector3.DOWN
				st.set_normal(n_dn); st.set_uv(Vector2(0, prev_v)); st.add_vertex(pb_l)
				st.set_normal(n_dn); st.set_uv(Vector2(1, prev_v)); st.add_vertex(pb_r)
				st.set_normal(n_dn); st.set_uv(Vector2(1, v));      st.add_vertex(cb_r)
				st.set_normal(n_dn); st.set_uv(Vector2(0, prev_v)); st.add_vertex(pb_l)
				st.set_normal(n_dn); st.set_uv(Vector2(1, v));      st.add_vertex(cb_r)
				st.set_normal(n_dn); st.set_uv(Vector2(0, v));      st.add_vertex(cb_l)
				# Left vertical skirt (outward normal = -rt)
				var nl: Vector3 = -rt
				st.set_normal(nl); st.set_uv(Vector2(0, prev_v)); st.add_vertex(pb_l)
				st.set_normal(nl); st.set_uv(Vector2(0, v));      st.add_vertex(cb_l)
				st.set_normal(nl); st.set_uv(Vector2(1, v));      st.add_vertex(pl)
				st.set_normal(nl); st.set_uv(Vector2(0, prev_v)); st.add_vertex(pb_l)
				st.set_normal(nl); st.set_uv(Vector2(1, v));      st.add_vertex(pl)
				st.set_normal(nl); st.set_uv(Vector2(1, prev_v)); st.add_vertex(prev_l)
				# Right vertical skirt (outward normal = +rt)
				st.set_normal(rt); st.set_uv(Vector2(0, prev_v)); st.add_vertex(prev_r)
				st.set_normal(rt); st.set_uv(Vector2(1, v));      st.add_vertex(pr)
				st.set_normal(rt); st.set_uv(Vector2(1, v));      st.add_vertex(cb_r)
				st.set_normal(rt); st.set_uv(Vector2(0, prev_v)); st.add_vertex(prev_r)
				st.set_normal(rt); st.set_uv(Vector2(1, v));      st.add_vertex(cb_r)
				st.set_normal(rt); st.set_uv(Vector2(0, prev_v)); st.add_vertex(pb_r)
		prev_l = pl; prev_r = pr; prev_v = v; first = false
		if sc >= s_to:
			break
		s += step
	var mesh: ArrayMesh = st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _build_ground_plane() -> void:
	# Vast flat ground collider so bus never falls into the void anywhere around the curved Dhaka route
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	var gm := MeshInstance3D.new()
	var gb := BoxMesh.new()
	gb.size = Vector3(2600.0, 0.5, 5200.0)
	gm.mesh = gb
	gm.material_override = _make_mat(Color(0.24, 0.29, 0.24), 0.98)
	gm.position = Vector3(-400.0, -0.25, -1800.0)
	gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.add_child(gm)

	var gc := CollisionShape3D.new()
	var gs := BoxShape3D.new()
	gs.size = gb.size
	gc.shape = gs
	gc.position = gm.position
	ground.add_child(gc)
	add_child(ground)

func _build_curved_road_and_viaduct() -> void:
	var s0: float = DhakaRoute.ROAD_MIN_S
	var s1: float = DhakaRoute.ROAD_MAX_S

	var road_tex: Texture2D = load("res://assets/textures/game_city/road_asphalt.png") as Texture2D
	var sw_tex: Texture2D = load("res://assets/textures/game_city/footpath_brick.png") as Texture2D
	var div_tex: Texture2D = load("res://assets/textures/game_city/divider_strip.png") as Texture2D
	var br_tex: Texture2D = load("res://assets/textures/game_city/bridge_concrete.png") as Texture2D
	var st_tex: Texture2D = load("res://assets/textures/game_city/bridge_steel.png") as Texture2D

	var road_mat := _make_mat(Color(0.92, 0.92, 0.94), 0.90)
	road_mat.albedo_texture = road_tex if road_tex else _make_asphalt_tex()
	road_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var sw_mat := _make_mat(Color(0.94, 0.92, 0.88), 0.94)
	sw_mat.albedo_texture = sw_tex if sw_tex else _make_sidewalk_tex()
	sw_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var med_mat := _make_mat(Color(0.96, 0.96, 0.96), 0.90)
	if div_tex:
		med_mat.albedo_texture = div_tex
		med_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var white_mat := _make_mat(Color(0.86, 0.87, 0.85), 0.82)
	var yellow_mat := _make_mat(Color(0.92, 0.72, 0.14), 0.78)
	var mrt_mat := _make_mat(Color(0.96, 0.96, 0.95), 0.88)
	mrt_mat.albedo_texture = br_tex if br_tex else _make_concrete_tex()
	mrt_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var mrt_steel := _make_mat(Color(0.92, 0.92, 0.92), 0.72, 0.35)
	if st_tex:
		mrt_steel.albedo_texture = st_tex
		mrt_steel.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var mrt_green := _make_mat(Color(0.02, 0.44, 0.30), 0.60)

	# 1. Main 27m curved asphalt road!
	_add_ribbon(s0, s1, 18.0, -DhakaRoute.ROAD_HALF, DhakaRoute.ROAD_HALF, 0.03, 14.0, road_mat)
	# 2. Curved raised left & right sidewalks!
	_add_ribbon(s0, s1, 18.0, -DhakaRoute.ROAD_HALF - 10.0, -DhakaRoute.ROAD_HALF, 0.22, 8.0, sw_mat, 0.24)
	_add_ribbon(s0, s1, 18.0,  DhakaRoute.ROAD_HALF,  DhakaRoute.ROAD_HALF + 10.0, 0.22, 8.0, sw_mat, 0.24)
	# 3. Curved central median island!
	_add_ribbon(s0, s1, 18.0, -DhakaRoute.MEDIAN_HALF, DhakaRoute.MEDIAN_HALF, 0.24, 6.0, med_mat, 0.26)
	# 4. Crisp solid white edge & yellow median lines following EVERY bend!
	_add_ribbon(s0, s1, 18.0, -DhakaRoute.ROAD_HALF + 0.45, -DhakaRoute.ROAD_HALF + 0.68, 0.045, 8.0, white_mat)
	_add_ribbon(s0, s1, 18.0,  DhakaRoute.ROAD_HALF - 0.68,  DhakaRoute.ROAD_HALF - 0.45, 0.045, 8.0, white_mat)
	_add_ribbon(s0, s1, 18.0, -DhakaRoute.MEDIAN_HALF - 0.16, -DhakaRoute.MEDIAN_HALF + 0.02, 0.048, 8.0, yellow_mat)
	_add_ribbon(s0, s1, 18.0,  DhakaRoute.MEDIAN_HALF - 0.02,  DhakaRoute.MEDIAN_HALF + 0.16, 0.048, 8.0, yellow_mat)

	# 5. Curved dashed lane markings & street lamps (batched in one MultiMesh per mesh = ULTRA FAST!)
	var dash_mesh := BoxMesh.new(); dash_mesh.size = Vector3(0.18, 0.02, 4.4)
	var pole_mesh := BoxMesh.new(); pole_mesh.size = Vector3(0.16, 6.2, 0.16)
	var arm_mesh := BoxMesh.new(); arm_mesh.size = Vector3(4.6, 0.14, 0.14)
	var bulb_mesh := BoxMesh.new(); bulb_mesh.size = Vector3(0.55, 0.18, 0.35)
	var pier_mesh := BoxMesh.new(); pier_mesh.size = Vector3(1.8, 8.2, 1.8)
	var cap_mesh := BoxMesh.new(); cap_mesh.size = Vector3(6.2, 0.85, 2.2)

	var dash_xfs: Array[Transform3D] = []
	var pole_xfs: Array[Transform3D] = []
	var arm_xfs: Array[Transform3D] = []
	var bulb_xfs: Array[Transform3D] = []
	var pier_xfs: Array[Transform3D] = []
	var cap_xfs: Array[Transform3D] = []
	var pool_mesh := QuadMesh.new(); pool_mesh.size = Vector2(9.0, 9.0)

	var s: float = 0.0
	var idx: int = 0
	var sleeper_mesh := BoxMesh.new(); sleeper_mesh.size = Vector3(2.4, 0.14, 0.28)
	var sleeper_xfs: Array[Transform3D] = []
	var pier_sc := load("res://assets/models/landmarks/mrt6_pier.glb") as PackedScene
	var portal_sc := load("res://assets/models/landmarks/mrt6_portal.glb") as PackedScene

	while s <= s1 - 20.0:
		var fr: Dictionary = DhakaRoute.sample(s)
		var p: Vector3 = fr["pos"]
		var rt: Vector3 = fr["right"]
		var b := Basis(Vector3.UP, float(fr["yaw"]))
		var near_cross: bool = _near_signal(s, 14.0)
		if not near_cross:
			for lx in [-8.8, -5.2, 5.4, 8.9]:
				dash_xfs.append(Transform3D(b, p + rt * float(lx) + Vector3(0.0, 0.048, 0.0)))
		if idx % 3 == 0 and not near_cross:
			pole_xfs.append(Transform3D(b, p + Vector3(0.0, 3.1, 0.0)))
			arm_xfs.append(Transform3D(b, p + Vector3(0.0, 6.1, 0.0)))
			for side_v in [-2.2, 2.2]:
				bulb_xfs.append(Transform3D(b, p + rt * float(side_v) + Vector3(0.0, 6.02, 0.0)))
				if idx % 6 == 0:
					var pool := MeshInstance3D.new()
					pool.mesh = pool_mesh
					pool.material_override = _lamp_pool_mat
					pool.position = p + rt * float(side_v) * 2.2 + Vector3(0.0, 0.06, 0.0)
					pool.rotation_degrees.x = -90.0
					pool.visible = false
					pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					add_child(pool)
					_lamp_pools.append(pool)
		# Gorgeous Dhaka MRT-6 architectural hammerhead V-piers & steel catenary portals!
		if s >= DhakaRoute.MRT_START_S and not _near_mrt_station(s, 28.0):
			if idx % 3 == 0 and pier_sc:
				var pier := pier_sc.instantiate() as Node3D
				pier.position = p
				pier.rotation.y = float(fr["yaw"])
				_opt_static(pier, 220.0)
				add_child(pier)
			if idx % 5 == 0 and portal_sc:
				var portal := portal_sc.instantiate() as Node3D
				portal.position = p
				portal.rotation.y = float(fr["yaw"])
				_opt_static(portal, 200.0)
				add_child(portal)
			sleeper_xfs.append(Transform3D(b, p + rt * -1.95 + Vector3(0.0, 9.22, 0.0)))
			sleeper_xfs.append(Transform3D(b, p + rt *  1.95 + Vector3(0.0, 9.22, 0.0)))
		s += 12.0
		idx += 1

	_make_mm(dash_mesh, white_mat, dash_xfs)
	var pole_mat := _make_mat(Color(0.42, 0.44, 0.48), 0.58)
	_make_mm(pole_mesh, pole_mat, pole_xfs)
	_make_mm(arm_mesh, pole_mat, arm_xfs)
	_make_mm(bulb_mesh, _lamp_bulb_mat, bulb_xfs)
	_make_mm(sleeper_mesh, _make_mat(Color(0.46, 0.45, 0.43), 0.90), sleeper_xfs)

	# 6. Gorgeous SOLID Curved Dhaka MRT Line-6 Box-Girder Viaduct Deck (Farmgate -> Mirpur 10!)
	var conc_light := mrt_mat
	var conc_soffit := mrt_steel
	var glass_parapet := StandardMaterial3D.new()
	glass_parapet.albedo_color = Color(0.24, 0.58, 0.56, 0.48)
	glass_parapet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_parapet.metallic = 0.25; glass_parapet.roughness = 0.14
	glass_parapet.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ballast_mat := _make_mat(Color(0.22, 0.21, 0.20), 0.96)
	var rail_mat := _make_mat(Color(0.56, 0.58, 0.62), 0.34, 0.82)

	# Solid textured lower box-girder spine + wide upper cantilevered deck slab (ALL faces solid!)
	_add_ribbon(DhakaRoute.MRT_START_S, DhakaRoute.MRT_END_S, 18.0, -2.55, 2.55, 8.68, 12.0, conc_soffit, 0.52)
	_add_ribbon(DhakaRoute.MRT_START_S, DhakaRoute.MRT_END_S, 18.0, -4.15, 4.15, 9.15, 12.0, conc_light, 0.50)
	# Solid end-cap abutment pier right where MRT-6 starts at Farmgate so deck never floats!
	if pier_sc:
		var fr_ab: Dictionary = DhakaRoute.sample(DhakaRoute.MRT_START_S)
		var abut := pier_sc.instantiate() as Node3D
		abut.position = fr_ab["pos"]
		abut.rotation.y = float(fr_ab["yaw"])
		_opt_static(abut, 220.0)
		add_child(abut)
	# Signature Dhaka Metro teal fascia ribbon + translucent acoustic noise barriers + coping cap!
	_add_ribbon(DhakaRoute.MRT_START_S, DhakaRoute.MRT_END_S, 18.0, -4.24, -4.02, 9.62, 12.0, mrt_green, 0.52)
	_add_ribbon(DhakaRoute.MRT_START_S, DhakaRoute.MRT_END_S, 18.0,  4.02,  4.24, 9.62, 12.0, mrt_green, 0.52)
	_add_ribbon(DhakaRoute.MRT_START_S, DhakaRoute.MRT_END_S, 18.0, -4.20, -4.06, 10.48, 12.0, glass_parapet, 0.86)
	_add_ribbon(DhakaRoute.MRT_START_S, DhakaRoute.MRT_END_S, 18.0,  4.06,  4.20, 10.48, 12.0, glass_parapet, 0.86)
	_add_ribbon(DhakaRoute.MRT_START_S, DhakaRoute.MRT_END_S, 18.0, -4.24, -4.02, 10.56, 12.0, conc_light, 0.12)
	_add_ribbon(DhakaRoute.MRT_START_S, DhakaRoute.MRT_END_S, 18.0,  4.02,  4.24, 10.56, 12.0, conc_light, 0.12)
	# Dual crushed ballast beds + 4 gleaming standard-gauge steel rails!
	_add_ribbon(DhakaRoute.MRT_START_S, DhakaRoute.MRT_END_S, 18.0, -3.25, -0.65, 9.18, 10.0, ballast_mat)
	_add_ribbon(DhakaRoute.MRT_START_S, DhakaRoute.MRT_END_S, 18.0,  0.65,  3.25, 9.18, 10.0, ballast_mat)
	for rx in [-2.67, -1.23, 1.23, 2.67]:
		_add_ribbon(DhakaRoute.MRT_START_S, DhakaRoute.MRT_END_S, 18.0, float(rx) - 0.06, float(rx) + 0.06, 9.31, 10.0, rail_mat)

	# Build REAL left & right intersecting side streets at all 9 major Dhaka crossings!
	_build_side_streets(road_mat, white_mat, yellow_mat, mrt_green)

func _make_mm(mesh: Mesh, mat: Material, xfs: Array[Transform3D]) -> void:
	if xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in range(xfs.size()):
		mm.set_instance_transform(i, xfs[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func _init_skies() -> void:
	var sky_tex := load("res://assets/ui/dhaka_sky_day.png") as Texture2D
	if sky_tex:
		_day_sky_mat = PanoramaSkyMaterial.new()
		_day_sky_mat.panorama = sky_tex
	if _world_env and _world_env.environment and _world_env.environment.sky:
		if _world_env.environment.sky.sky_material is ProceduralSkyMaterial:
			_proc_sky_mat = _world_env.environment.sky.sky_material as ProceduralSkyMaterial
		if _day_sky_mat:
			_world_env.environment.sky.sky_material = _day_sky_mat

## GRAND AZIMPUR BUS TERMINAL (matching Image 1 & 2: blue arched skylight bays + green station + parked buses!)
func _build_azimpur_terminal() -> void:
	var term_sc := load("res://assets/models/landmarks/azimpur_terminal.glb") as PackedScene
	if term_sc:
		var term := term_sc.instantiate() as Node3D
		# Center bay 2 lines up EXACTLY with ThikanaBus spawn at (-7.0, 0.15, 34.0) facing -Z!
		term.position = Vector3(-7.0, 0.0, 18.0)
		_opt_static(term, 280.0)
		add_child(term)

	# Crisp THIKANA EXPRESS • AZIMPUR TERMINAL overhead exit gantry signboard!
	var title_lbl := Label3D.new()
	title_lbl.text = "THIKANA EXPRESS  •  AZIMPUR TERMINAL"
	title_lbl.font_size = 56
	title_lbl.pixel_size = 0.015
	title_lbl.modulate = Color(0.95, 1.0, 0.96)
	title_lbl.outline_modulate = Color(0.02, 0.24, 0.12)
	title_lbl.outline_size = 8
	title_lbl.position = Vector3(-7.0, 7.65, -2.02)
	title_lbl.visibility_range_end = 180.0
	add_child(title_lbl)

	# Park 3 realistic coaches cleanly inside SIDE Bays 1 & 3 (keeping player's center Bay 2 WIDE OPEN!)
	var coach_sc := load("res://assets/models/game_pack/taj_body.glb") as PackedScene
	var th_sc := load("res://assets/models/game_pack/shamoli_body.glb") as PackedScene
	var gw_sc := load("res://assets/models/game_pack/game_wheel.glb") as PackedScene
	var parked_defs: Array = [
		[coach_sc, Vector3(-18.0, 0.04,  8.0), 0.0, 1.0],
		[th_sc,    Vector3(-18.0, 0.04, 26.0), 180.0, 1.0],
		[coach_sc, Vector3(  4.0, 0.04, 14.0), 0.0, 1.0],
	]
	for pd in parked_defs:
		var sc_p: PackedScene = pd[0]
		if sc_p == null: continue
		var inst := sc_p.instantiate() as Node3D
		inst.position = pd[1]
		inst.rotation_degrees.y = float(pd[2])
		inst.scale = Vector3.ONE * float(pd[3])
		_opt_static(inst, 180.0)
		if gw_sc:
			for wp in [Vector3(-1.14, 0.48, -3.135), Vector3(1.14, 0.48, -3.135), Vector3(-1.14, 0.48, 2.50), Vector3(1.14, 0.48, 2.50)]:
				var wn := gw_sc.instantiate() as Node3D
				wn.position = wp
				if wp.x > 0.0: wn.rotation.y = PI
				_opt_static(wn, 160.0)
				inst.add_child(wn)
		add_child(inst)

	# Terminal planter trees using ONLY user's real_tree_a.glb / real_tree_b.glb!
	var ta := load("res://assets/models/landmarks/real_tree_a.glb") as PackedScene
	var tb := load("res://assets/models/landmarks/real_tree_b.glb") as PackedScene
	for tp in [Vector3(-23.2, 0.84, 1.5), Vector3(9.2, 0.84, 1.5)]:
		var tsc: PackedScene = ta if tp.x < 0.0 else tb
		if tsc:
			var tnode := tsc.instantiate() as Node3D
			tnode.position = tp
			tnode.scale = Vector3.ONE * 0.72
			_opt_static(tnode, 180.0)
			add_child(tnode)

func _build_curved_barriers() -> void:
	# Continuous smooth physical curb & median walls starting at s=12.0 so Azimpur Terminal yard stays WIDE OPEN!
	var step: float = 36.0
	var s: float = 12.0
	var curb_body := StaticBody3D.new()
	curb_body.name = "CurbBarrier"
	add_child(curb_body)

	while s < DhakaRoute.ROAD_MAX_S:
		var sn: float = minf(s + step, DhakaRoute.ROAD_MAX_S)
		var f0: Dictionary = DhakaRoute.sample(s)
		var f1: Dictionary = DhakaRoute.sample(sn)
		var p0: Vector3 = f0["pos"]; var p1: Vector3 = f1["pos"]
		var seg_len: float = p0.distance_to(p1) + 0.6
		var mid_fr: Dictionary = DhakaRoute.sample((s + sn) * 0.5)
		var mp: Vector3 = mid_fr["pos"]
		var rt: Vector3 = mid_fr["right"]
		var yaw: float = float(mid_fr["yaw"])
		var b := Basis(Vector3.UP, yaw)

		for lat_v in [-DhakaRoute.ROAD_HALF - 0.55, 0.0, DhakaRoute.ROAD_HALF + 0.55]:
			var lat: float = float(lat_v)
			var w: float = (DhakaRoute.MEDIAN_HALF * 2.0) if absf(lat) < 0.1 else 1.0
			var col := CollisionShape3D.new()
			var bx := BoxShape3D.new()
			bx.size = Vector3(w, 2.2, seg_len)
			col.shape = bx
			col.transform = Transform3D(b, mp + rt * lat + Vector3(0.0, 1.0, 0.0))
			curb_body.add_child(col)
		s += step

func _near_mrt_station(s: float, margin: float) -> bool:
	for st in DhakaRoute.MRT_STATIONS:
		if absf(float(st["s"]) - s) < margin:
			return true
	return false

func _near_signal(s: float, margin: float) -> bool:
	for sg in DhakaRoute.SIGNALS:
		if absf(float(sg["s"]) - s) < margin:
			return true
	return false

func _build_side_streets(road_mat: Material, white_mat: Material, yellow_mat: Material, green_mat: Material) -> void:
	# Authentic left & right branching roads at all 9 major Azimpur -> Mirpur 10 intersections!
	var side_asphalt := BoxMesh.new(); side_asphalt.size = Vector3(110.0, 0.08, 15.0)
	var side_walk := BoxMesh.new(); side_walk.size = Vector3(110.0, 0.24, 3.2)
	var side_dash := BoxMesh.new(); side_dash.size = Vector3(4.2, 0.03, 0.22)
	var side_edge := BoxMesh.new(); side_edge.size = Vector3(110.0, 0.035, 0.20)
	var zebra := BoxMesh.new(); zebra.size = Vector3(2.8, 0.035, 0.9)
	var sw_mat := _make_mat(Color(0.68, 0.66, 0.62), 0.92)
	var post_mat := _make_mat(Color(0.28, 0.31, 0.35), 0.55)
	var post_mesh := BoxMesh.new(); post_mesh.size = Vector3(0.20, 4.6, 0.20)
	var sign_mesh := BoxMesh.new(); sign_mesh.size = Vector3(4.4, 0.95, 0.14)

	for sg in DhakaRoute.SIGNALS:
		var fr: Dictionary = DhakaRoute.sample(float(sg["s"]))
		var holder := Node3D.new()
		holder.position = fr["pos"]
		holder.rotation.y = float(fr["yaw"])
		add_child(holder)

		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			var cx: float = side * (DhakaRoute.ROAD_HALF + 54.0)
			# Branching asphalt carriageway (cut right across the sidewalk!)
			var rd := MeshInstance3D.new()
			rd.mesh = side_asphalt; rd.material_override = road_mat
			rd.position = Vector3(cx, 0.20, 0.0)
			rd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rd.visibility_range_end = 210.0
			holder.add_child(rd)

			# Bordering sidewalks on both sides of the cross-street
			for sz_v in [-9.1, 9.1]:
				var sw := MeshInstance3D.new()
				sw.mesh = side_walk; sw.material_override = sw_mat
				sw.position = Vector3(cx, 0.13, float(sz_v))
				sw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				sw.visibility_range_end = 180.0
				holder.add_child(sw)

			# Yellow center dashes + white edge lines along side road
			for dx in [18.0, 30.0, 42.0, 54.0, 66.0, 78.0, 90.0]:
				var dm := MeshInstance3D.new()
				dm.mesh = side_dash; dm.material_override = yellow_mat
				dm.position = Vector3(side * float(dx), 0.25, 0.0)
				dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				dm.visibility_range_end = 160.0
				holder.add_child(dm)
			for ez in [-6.8, 6.8]:
				var em := MeshInstance3D.new()
				em.mesh = side_edge; em.material_override = white_mat
				em.position = Vector3(cx, 0.25, float(ez))
				em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				em.visibility_range_end = 160.0
				holder.add_child(em)

			# Cross-street pedestrian zebra crossing right at the mouth
			for zi in range(-3, 4):
				var zb := MeshInstance3D.new()
				zb.mesh = zebra; zb.material_override = white_mat
				zb.position = Vector3(side * (DhakaRoute.ROAD_HALF + 2.4), 0.255, float(zi) * 1.9)
				zb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				zb.visibility_range_end = 140.0
				holder.add_child(zb)

			# Dhaka green-and-white junction directional signboard on left corner!
			if side < 0.0:
				var post := MeshInstance3D.new()
				post.mesh = post_mesh; post.material_override = post_mat
				post.position = Vector3(-DhakaRoute.ROAD_HALF - 2.2, 2.3, -9.8)
				post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				holder.add_child(post)
				var sgn := MeshInstance3D.new()
				sgn.mesh = sign_mesh; sgn.material_override = green_mat
				sgn.position = Vector3(-DhakaRoute.ROAD_HALF - 2.2, 4.4, -9.8)
				sgn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				holder.add_child(sgn)
				var slbl := Label3D.new()
				slbl.text = "<  %s  >" % String(sg["name"]).to_upper()
				slbl.font_size = 30; slbl.pixel_size = 0.0085
				slbl.modulate = Color.WHITE
				slbl.position = Vector3(-DhakaRoute.ROAD_HALF - 2.2, 4.4, -9.68)
				slbl.visibility_range_end = 110.0
				holder.add_child(slbl)

func _build_metro_trains() -> void:
	# REAL user-attached Dhaka Metro Rail MRT-6 train (mrt6_cab + mrt6_mid + mrt6_cab)!
	var cab_sc := load("res://assets/models/landmarks/mrt6_cab.glb") as PackedScene
	var mid_sc := load("res://assets/models/landmarks/mrt6_mid.glb") as PackedScene
	if cab_sc == null or mid_sc == null:
		return

	var defs := [
		{"lat": -1.95, "s": 2180.0, "dir":  1.0, "speed": 22.0},
		{"lat":  1.95, "s": 3180.0, "dir": -1.0, "speed": 24.0},
	]
	for d in defs:
		var train_root := Node3D.new()
		var c0 := cab_sc.instantiate() as Node3D
		c0.position = Vector3(0.0, 0.0, -20.5)
		_opt_static(c0, 260.0)
		train_root.add_child(c0)
		var c1 := mid_sc.instantiate() as Node3D
		c1.position = Vector3(0.0, 0.0, 0.0)
		_opt_static(c1, 260.0)
		train_root.add_child(c1)
		var c2 := cab_sc.instantiate() as Node3D
		c2.position = Vector3(0.0, 0.0, 20.5)
		c2.rotation_degrees.y = 180.0
		_opt_static(c2, 260.0)
		train_root.add_child(c2)

		add_child(train_root)
		_metro_trains.append({"node": train_root, "lat": float(d["lat"]), "s": float(d["s"]), "dir": float(d["dir"]), "speed": float(d["speed"])})

func _build_curved_cityscape() -> void:
	var bld_box := BoxMesh.new(); bld_box.size = Vector3(1.0, 1.0, 1.0)
	var tank_box := BoxMesh.new(); tank_box.size = Vector3(1.8, 2.0, 1.8)
	var tank_mat := _make_mat(Color(0.06, 0.36, 0.76), 0.5)
	var sign_mats: Array[StandardMaterial3D] = []
	for s_info in DhakaRoute.SHOP_SIGNS:
		sign_mats.append(_make_mat(s_info["bg"], 0.6))

	var s: float = 20.0
	var i: int = 0
	while s <= DhakaRoute.ROAD_MAX_S - 40.0:
		var fr: Dictionary = DhakaRoute.sample(s)
		var p: Vector3 = fr["pos"]
		var rt: Vector3 = fr["right"]
		var yaw: float = float(fr["yaw"])
		var b := Basis(Vector3.UP, yaw)

		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			# Leave wide clean opening for intersecting left/right side streets!
			if _near_signal(s, 22.0):
				continue
			var s_idx := float(i * 7 + (3 if side > 0.0 else 0))
			var near_stop := false
			if side < 0.0:
				for st in DhakaRoute.STOPS:
					if absf(float(st["s"]) - s) < 24.0:
						near_stop = true; break
			var r1 := _seeded(s_idx); var r2 := _seeded(s_idx + 1.0)
			var w := 14.0 + r1 * 8.0
			var h := 13.0 + pow(r2, 0.82) * 30.0
			var d := 21.0 + r1 * 6.0
			var lat: float = side * (DhakaRoute.ROAD_HALF + 12.2 + w * 0.5)
			var style := int(floor(_seeded(s_idx + 2.0) * 6.0)) % 6

			var bld := MeshInstance3D.new()
			bld.mesh = bld_box
			bld.material_override = _bld_day_mats[style]
			bld.transform = Transform3D(b.scaled(Vector3(w, h, d)), p + rt * lat + Vector3(0.0, h * 0.5, 0.0))
			bld.visibility_range_end = 190.0
			bld.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(bld)
			_bld_nodes.append({"mesh": bld, "style": style})

			# Second background skyline row so Dhaka feels dense with zero empty horizon!
			if i % 2 == 0:
				var h2 := 16.0 + _seeded(s_idx + 5.0) * 32.0
				var st2 := (style + 2) % 6
				var bld2 := MeshInstance3D.new()
				bld2.mesh = bld_box
				bld2.material_override = _bld_day_mats[st2]
				var lat2: float = side * (DhakaRoute.ROAD_HALF + 32.0 + r1 * 12.0)
				bld2.transform = Transform3D(b.scaled(Vector3(18.0, h2, 24.0)), p + rt * lat2 + Vector3(0.0, h2 * 0.5, 0.0))
				bld2.visibility_range_end = 220.0
				bld2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(bld2)
				_bld_nodes.append({"mesh": bld2, "style": st2})

			if r1 > 0.45:
				var tk := MeshInstance3D.new()
				tk.mesh = tank_box
				tk.material_override = tank_mat
				tk.transform = Transform3D(b, p + rt * (lat - side * 2.0) + Vector3(0.0, h + 1.0, 0.0))
				tk.visibility_range_end = 155.0
				tk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(tk)

			if not near_stop and i % 2 == 0 and r2 > 0.32:
				var shop_idx := int(floor(_seeded(s_idx + 3.0) * float(DhakaRoute.SHOP_SIGNS.size()))) % DhakaRoute.SHOP_SIGNS.size()
				var s_info: Dictionary = DhakaRoute.SHOP_SIGNS[shop_idx]
				var sb_pos: Vector3 = p + rt * (lat - side * (w * 0.5 + 0.16)) + Vector3(0.0, 4.2, 0.0)
				var s_quad := MeshInstance3D.new()
				var sb := BoxMesh.new(); sb.size = Vector3(0.22, 2.2, minf(11.0, d * 0.6))
				s_quad.mesh = sb
				s_quad.material_override = sign_mats[shop_idx]
				s_quad.transform = Transform3D(b, sb_pos)
				s_quad.visibility_range_end = 120.0
				s_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(s_quad)

				var lbl := Label3D.new()
				lbl.text = String(s_info["txt"])
				lbl.font_size = 42; lbl.pixel_size = 0.018
				lbl.modulate = s_info["fg"]
				lbl.position = sb_pos - rt * side * 0.18
				lbl.rotation.y = yaw + (PI * 0.5 if side < 0.0 else -PI * 0.5)
				lbl.visibility_range_end = 95.0
				add_child(lbl)
		s += 26.0
		i += 1

func _build_real_landmarks_and_trees() -> void:
	# 1. Iconic New Market Heritage Triple-Arch Gate (left sidewalk at New Market stop s=210m!)
	var nm_sc := load("res://assets/models/landmarks/new_market_gate.glb") as PackedScene
	if nm_sc:
		var fr_nm: Dictionary = DhakaRoute.sample(210.0)
		var nm := nm_sc.instantiate() as Node3D
		nm.position = (fr_nm["pos"] as Vector3) - (fr_nm["right"] as Vector3) * (DhakaRoute.ROAD_HALF + 4.4) + Vector3(0.0, 0.22, 0.0)
		nm.rotation.y = float(fr_nm["yaw"])
		_opt_static(nm, 200.0)
		add_child(nm)

	# 2. 5 MRT Line-6 Elevated Stations aligned cleanly along curve (offset clear of bus shelters!)
	var mrt_sc := load("res://assets/models/landmarks/mrt_station.glb") as PackedScene
	if mrt_sc:
		for st_info in DhakaRoute.MRT_STATIONS:
			var fr_m: Dictionary = DhakaRoute.sample(float(st_info["s"]) + 28.0)
			var st := mrt_sc.instantiate() as Node3D
			st.position = fr_m["pos"]
			st.rotation.y = float(fr_m["yaw"])
			_opt_static(st, 220.0)
			add_child(st)

	# 3. 4 Curved Steel-Truss Foot Overbridges!
	var fob_sc := load("res://assets/models/landmarks/foot_overbridge.glb") as PackedScene
	if fob_sc:
		for ob in DhakaRoute.OVERBRIDGES:
			var fr_o: Dictionary = DhakaRoute.sample(float(ob["s"]))
			var fob := fob_sc.instantiate() as Node3D
			fob.position = fr_o["pos"]
			fob.rotation.y = float(fr_o["yaw"])
			_opt_static(fob, 200.0)
			add_child(fob)

	# 4. Mirpur 10 Golchattar Roundabout & Fountain finale!
	var m10_sc := load("res://assets/models/landmarks/mirpur10_roundabout.glb") as PackedScene
	if m10_sc:
		var fr_end: Dictionary = DhakaRoute.sample(DhakaRoute.ROUTE_END_S - 18.0)
		var m10 := m10_sc.instantiate() as Node3D
		m10.position = fr_end["pos"]
		_opt_static(m10, 240.0)
		add_child(m10)

	# 4b. ALL `game` shops, dokans, tea stalls, fruit/chotpoti stalls, markets, mosques, towers & buildings!
	var dokan_sc := load("res://assets/models/game_pack/dokan_shop.glb") as PackedScene
	var tea_sc := load("res://assets/models/game_pack/tea_stall.glb") as PackedScene
	var chot_sc := load("res://assets/models/game_pack/chotpoti_shop.glb") as PackedScene
	var fruit_sc := load("res://assets/models/game_pack/fruit_shop.glb") as PackedScene
	var mkt_sc := load("res://assets/models/game_pack/small_market.glb") as PackedScene
	var bbase_sc := load("res://assets/models/game_pack/building_base.glb") as PackedScene
	var mbld_sc := load("res://assets/models/game_pack/main_building.glb") as PackedScene
	var mosq_sc := load("res://assets/models/game_pack/mosque.glb") as PackedScene
	var tower_sc := load("res://assets/models/game_pack/mobile_tower.glb") as PackedScene
	var palm_sc := load("res://assets/models/game_pack/coconut_palm.glb") as PackedScene
	var toll_sc := load("res://assets/models/game_pack/coxbazar_toll_plaza.glb") as PackedScene
	var ptoll_sc := load("res://assets/models/game_pack/police_toll_plaza.glb") as PackedScene

	var shop_pool: Array = []
	for cand in [dokan_sc, tea_sc, chot_sc, fruit_sc, mkt_sc]:
		if cand != null:
			shop_pool.append(cand)

	if not shop_pool.is_empty():
		var ss: float = 55.0
		var si: int = 0
		while ss <= DhakaRoute.ROAD_MAX_S - 60.0:
			if not _near_signal(ss, 20.0):
				var fr_s: Dictionary = DhakaRoute.sample(ss)
				var sp_pos: Vector3 = fr_s["pos"]
				var sp_rt: Vector3 = fr_s["right"]
				var sp_yaw: float = float(fr_s["yaw"])
				for side_v in [-1.0, 1.0]:
					var side: float = float(side_v)
					var near_stop := false
					if side < 0.0:
						for st in DhakaRoute.STOPS:
							if absf(float(st["s"]) - ss) < 22.0:
								near_stop = true; break
					if near_stop:
						continue
					var pick: PackedScene = shop_pool[(si + (0 if side < 0.0 else 2)) % shop_pool.size()]
					var s_inst := pick.instantiate() as Node3D
					s_inst.position = sp_pos + sp_rt * (side * (DhakaRoute.ROAD_HALF + 8.6)) + Vector3(0.0, 0.22, 0.0)
					s_inst.rotation.y = sp_yaw + (PI * 0.5 if side < 0.0 else -PI * 0.5)
					_opt_static(s_inst, 130.0)
					add_child(s_inst)
			ss += 38.0
			si += 1

	# Feature `game` buildings, mosques, mobile towers & toll gate along Azimpur -> Mirpur 10!
	if bbase_sc:
		for bs in [140.0, 620.0, 1180.0, 1620.0, 2320.0, 2860.0, 3360.0, 3820.0]:
			var fr_b: Dictionary = DhakaRoute.sample(float(bs))
			var b_inst := bbase_sc.instantiate() as Node3D
			b_inst.position = (fr_b["pos"] as Vector3) + (fr_b["right"] as Vector3) * (DhakaRoute.ROAD_HALF + 20.0) + Vector3(0.0, 0.22, 0.0)
			b_inst.rotation.y = float(fr_b["yaw"]) - PI * 0.5
			_opt_static(b_inst, 180.0)
			add_child(b_inst)
	if mbld_sc:
		for ms in [340.0, 880.0, 1480.0, 2120.0, 2720.0, 3260.0]:
			var fr_mb: Dictionary = DhakaRoute.sample(float(ms))
			var mb_inst := mbld_sc.instantiate() as Node3D
			mb_inst.position = (fr_mb["pos"] as Vector3) - (fr_mb["right"] as Vector3) * (DhakaRoute.ROAD_HALF + 18.0) + Vector3(0.0, 0.22, 0.0)
			mb_inst.rotation.y = float(fr_mb["yaw"]) + PI * 0.5
			_opt_static(mb_inst, 190.0)
			add_child(mb_inst)
	if mosq_sc:
		for qs in [720.0, 1900.0, 3020.0]:
			var fr_q: Dictionary = DhakaRoute.sample(float(qs))
			var q_inst := mosq_sc.instantiate() as Node3D
			q_inst.position = (fr_q["pos"] as Vector3) + (fr_q["right"] as Vector3) * (DhakaRoute.ROAD_HALF + 26.0) + Vector3(0.0, 0.22, 0.0)
			q_inst.rotation.y = float(fr_q["yaw"]) - PI * 0.5
			q_inst.scale = Vector3.ONE * 0.85
			_opt_static(q_inst, 210.0)
			add_child(q_inst)
	if tower_sc:
		for tws in [420.0, 1520.0, 2460.0, 3480.0]:
			var fr_tw: Dictionary = DhakaRoute.sample(float(tws))
			var tw_inst := tower_sc.instantiate() as Node3D
			tw_inst.position = (fr_tw["pos"] as Vector3) + (fr_tw["right"] as Vector3) * (DhakaRoute.ROAD_HALF + 28.0) + Vector3(0.0, 0.22, 0.0)
			_opt_static(tw_inst, 220.0)
			add_child(tw_inst)
	if toll_sc:
		var fr_tl: Dictionary = DhakaRoute.sample(2180.0)
		var tl_inst := toll_sc.instantiate() as Node3D
		tl_inst.position = fr_tl["pos"] as Vector3
		tl_inst.rotation.y = float(fr_tl["yaw"]) + PI * 0.5
		tl_inst.scale = Vector3.ONE * 0.68
		_opt_static(tl_inst, 220.0)
		add_child(tl_inst)
	if ptoll_sc:
		var fr_pt: Dictionary = DhakaRoute.sample(1120.0)
		var pt_inst := ptoll_sc.instantiate() as Node3D
		pt_inst.position = (fr_pt["pos"] as Vector3) - (fr_pt["right"] as Vector3) * (DhakaRoute.ROAD_HALF + 6.0) + Vector3(0.0, 0.22, 0.0)
		pt_inst.rotation.y = float(fr_pt["yaw"])
		_opt_static(pt_inst, 180.0)
		add_child(pt_inst)

	# 5. User's realistic trees (real_tree_a/b.glb) + `game` Coconut Palms along sidewalks!
	var tr_a := load("res://assets/models/landmarks/real_tree_a.glb") as PackedScene
	var tr_b := load("res://assets/models/landmarks/real_tree_b.glb") as PackedScene
	var ts: float = 48.0
	var ti: int = 0
	while ts <= DhakaRoute.ROAD_MAX_S - 50.0:
		var fr_t: Dictionary = DhakaRoute.sample(ts)
		var p: Vector3 = fr_t["pos"]
		var rt: Vector3 = fr_t["right"]
		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			if _near_signal(ts, 24.0):
				continue
			var near_s := false
			if side < 0.0:
				for st in DhakaRoute.STOPS:
					if absf(float(st["s"]) - ts) < 28.0:
						near_s = true; break
			if near_s: continue
			var pick_idx: int = (ti + (0 if side < 0.0 else 1)) % 3
			var sc_res: PackedScene = palm_sc if (pick_idx == 2 and palm_sc) else (tr_a if (pick_idx == 0 and tr_a) else tr_b)
			if sc_res == null: continue
			var t_inst := sc_res.instantiate() as Node3D
			var sc: float = 0.72 + _seeded(float(ti * 13 + side)) * 0.24
			t_inst.position = p + rt * (side * (DhakaRoute.ROAD_HALF + 6.8)) + Vector3(0.0, 0.22, 0.0)
			t_inst.rotation.y = _seeded(float(ti * 7 + side)) * TAU
			t_inst.scale = Vector3.ONE * sc
			_opt_static(t_inst, 130.0)
			add_child(t_inst)
		ts += 56.0
		ti += 1

func _opt_static(root: Node3D, vis_end: float) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = vis_end

func _build_bus_stops() -> void:
	var roof_mat := _make_mat(Color(0.04, 0.48, 0.34), 0.7)
	var pillar_mat := _make_mat(Color(0.22, 0.32, 0.44), 0.65)
	var bay_mat := StandardMaterial3D.new()
	bay_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bay_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bay_mat.albedo_color = Color(0.08, 0.92, 0.54, 0.34)
	var roof_mesh := BoxMesh.new(); roof_mesh.size = Vector3(3.0, 0.24, 10.6)
	var pil_mesh := BoxMesh.new(); pil_mesh.size = Vector3(0.22, 3.2, 0.22)
	var bay_mesh := QuadMesh.new(); bay_mesh.size = Vector2(5.2, 18.0)

	for idx in range(DhakaRoute.STOPS.size()):
		if idx == 0:
			_stop_visuals.append({"bay": null}); continue
		var st: Dictionary = DhakaRoute.STOPS[idx]
		var fr: Dictionary = DhakaRoute.sample(float(st["s"]))
		var p: Vector3 = fr["pos"]
		var rt: Vector3 = fr["right"]
		var yaw: float = float(fr["yaw"])
		var holder := Node3D.new()
		holder.position = p
		holder.rotation.y = yaw
		add_child(holder)

		var bay := MeshInstance3D.new()
		bay.mesh = bay_mesh
		bay.material_override = bay_mat.duplicate()
		bay.position = Vector3(-10.2, 0.06, 0.0)
		bay.rotation_degrees.x = -90.0
		bay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(bay)

		var roof := MeshInstance3D.new()
		roof.mesh = roof_mesh; roof.material_override = roof_mat
		roof.position = Vector3(-15.0, 3.35, 0.0)
		roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(roof)

		for pz in [-4.5, 4.5]:
			var pil := MeshInstance3D.new()
			pil.mesh = pil_mesh; pil.material_override = pillar_mat
			pil.position = Vector3(-16.1, 1.65, float(pz))
			pil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(pil)

		var board := MeshInstance3D.new()
		var bb := BoxMesh.new(); bb.size = Vector3(4.6, 1.4, 0.16)
		board.mesh = bb; board.material_override = _make_mat(Color(0.02, 0.37, 0.27), 0.5)
		board.position = Vector3(-14.2, 4.35, 0.0)
		holder.add_child(board)

		var slbl := Label3D.new()
		slbl.text = "BUS STOP\n%s" % String(st["name"]).to_upper()
		slbl.font_size = 44; slbl.pixel_size = 0.011
		slbl.modulate = Color(1.0, 0.94, 0.62)
		slbl.position = Vector3(-14.2, 4.35, 0.11)
		slbl.visibility_range_end = 110.0
		holder.add_child(slbl)

		_stop_visuals.append({"bay": bay})

func _build_traffic_signals() -> void:
	var pole_mat := _make_mat(Color(0.32, 0.34, 0.38), 0.55)
	var box_mat := _make_mat(Color(0.08, 0.09, 0.11), 0.7)
	var stripe_mat := _make_mat(Color(0.92, 0.94, 0.96), 0.8)
	var zebra_box := BoxMesh.new(); zebra_box.size = Vector3(1.1, 0.025, 5.2)
	var pole_box := BoxMesh.new(); pole_box.size = Vector3(0.28, 7.6, 0.28)
	var arm_box := BoxMesh.new(); arm_box.size = Vector3(13.0, 0.24, 0.24)
	var housing_box := BoxMesh.new(); housing_box.size = Vector3(1.1, 2.5, 0.55)
	var lamp_box := BoxMesh.new(); lamp_box.size = Vector3(0.62, 0.58, 0.10)

	for sg in DhakaRoute.SIGNALS:
		var fr: Dictionary = DhakaRoute.sample(float(sg["s"]))
		var holder := Node3D.new()
		holder.position = fr["pos"]
		holder.rotation.y = float(fr["yaw"])
		add_child(holder)

		var zx := -DhakaRoute.ROAD_HALF + 1.4
		while zx <= DhakaRoute.ROAD_HALF - 1.4:
			if absf(zx) > DhakaRoute.MEDIAN_HALF + 0.4:
				var zstrip := MeshInstance3D.new()
				zstrip.mesh = zebra_box; zstrip.material_override = stripe_mat
				zstrip.position = Vector3(zx, 0.055, 0.0)
				zstrip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				holder.add_child(zstrip)
			zx += 2.2

		var pl := MeshInstance3D.new(); pl.mesh = pole_box; pl.material_override = pole_mat; pl.position = Vector3(-DhakaRoute.ROAD_HALF - 0.5, 3.8, 0.0); holder.add_child(pl)
		var ar := MeshInstance3D.new(); ar.mesh = arm_box; ar.material_override = pole_mat; ar.position = Vector3(-7.2, 7.2, 0.0); holder.add_child(ar)
		var hs := MeshInstance3D.new(); hs.mesh = housing_box; hs.material_override = box_mat; hs.position = Vector3(-7.2, 6.5, 0.0); holder.add_child(hs)

		var lr := MeshInstance3D.new(); lr.mesh = lamp_box; lr.material_override = _mat_off_red; lr.position = Vector3(-7.2, 7.2, 0.30); holder.add_child(lr)
		var ly := MeshInstance3D.new(); ly.mesh = lamp_box; ly.material_override = _mat_off_yel; ly.position = Vector3(-7.2, 6.5, 0.30); holder.add_child(ly)
		var lg := MeshInstance3D.new(); lg.mesh = lamp_box; lg.material_override = _mat_off_grn; lg.position = Vector3(-7.2, 5.8, 0.30); holder.add_child(lg)
		_signal_lamps.append({"red": lr, "yellow": ly, "green": lg})

func _build_rain_system() -> void:
	_rain_particles = CPUParticles3D.new()
	_rain_particles.name = "DhakaRain"
	_rain_particles.amount = 140 # Lighter rain count for smooth mobile FPS!
	_rain_particles.lifetime = 0.72
	_rain_particles.emitting = false
	_rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain_particles.emission_box_extents = Vector3(16.0, 2.0, 20.0)
	_rain_particles.direction = Vector3(-0.15, -1.0, 0.08)
	_rain_particles.initial_velocity_min = 24.0
	_rain_particles.initial_velocity_max = 28.0
	_rain_particles.gravity = Vector3(0.0, -9.8, 0.0)
	var drop := BoxMesh.new(); drop.size = Vector3(0.025, 0.70, 0.025)
	_rain_particles.mesh = drop
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color = Color(0.84, 0.92, 1.0, 0.40)
	_rain_particles.material_override = rmat
	_rain_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rain_particles)

func _process(delta: float) -> void:
	_pulse_time += delta

	# Move MRT Line-6 trains along the REAL curving viaduct!
	for tr in _metro_trains:
		var s: float = float(tr["s"]) + float(tr["dir"]) * float(tr["speed"]) * delta
		if s > DhakaRoute.MRT_END_S - 20.0: s = DhakaRoute.MRT_START_S + 30.0
		elif s < DhakaRoute.MRT_START_S + 20.0: s = DhakaRoute.MRT_END_S - 30.0
		tr["s"] = s
		var fr: Dictionary = DhakaRoute.sample(s)
		var n: Node3D = tr["node"]
		n.position = (fr["pos"] as Vector3) + (fr["right"] as Vector3) * float(tr["lat"]) + Vector3(0.0, 9.30, 0.0)
		n.rotation.y = float(fr["yaw"]) + (0.0 if float(tr["dir"]) > 0.0 else PI)

	for i in range(_signal_lamps.size()):
		var st := DhakaRoute.get_signal_state(i, sim_time)
		var lamps: Dictionary = _signal_lamps[i]
		(lamps["red"] as MeshInstance3D).material_override = _mat_on_red if st == "red" else _mat_off_red
		(lamps["yellow"] as MeshInstance3D).material_override = _mat_on_yel if st == "yellow" else _mat_off_yel
		(lamps["green"] as MeshInstance3D).material_override = _mat_on_grn if st == "green" else _mat_off_grn

	var alpha := 0.24 + sin(_pulse_time * 4.5) * 0.14
	for sv in _stop_visuals:
		var bay: MeshInstance3D = sv["bay"]
		if bay and bay.visible:
			(bay.material_override as StandardMaterial3D).albedo_color.a = alpha

	if _rain_particles and _bus:
		_rain_particles.global_position = _bus.global_position + Vector3(0.0, 14.0, 0.0)

	if _auto_mode:
		_day_phase = fposmod(_day_phase + delta / DhakaRoute.AUTO_CYCLE_SECONDS, 1.0)
		_auto_tick += delta
		if _auto_tick >= 0.5:
			_auto_tick = 0.0
			var sampled: Dictionary = DhakaRoute.sample_auto_env(_day_phase)
			_auto_label = String(sampled["label"])
			_apply_env_dict(sampled)

func mark_stop_boarded(idx: int, boarded: bool) -> void:
	if idx <= 0 or idx >= _stop_visuals.size(): return
	var sv: Dictionary = _stop_visuals[idx]
	if sv["bay"]: (sv["bay"] as Node3D).visible = not boarded

func reset_stops() -> void:
	for i in range(1, _stop_visuals.size()):
		mark_stop_boarded(i, false)

func set_environment_preset(preset_key: String) -> void:
	if not DhakaRoute.ENV_PRESETS.has(preset_key): return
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
		if env.sky:
			# Use gorgeous cloudy cumulus panorama sky during bright daytime; smooth procedural sky at sunset/night/rain!
			if _day_sky_mat and not new_night and not new_rain and _current_env in ["day", "auto"] and float(p["sun_energy"]) > 0.82:
				env.sky.sky_material = _day_sky_mat
			elif _proc_sky_mat:
				env.sky.sky_material = _proc_sky_mat
				_proc_sky_mat.sky_top_color = p["sky_top"]
				_proc_sky_mat.sky_horizon_color = p["sky_horizon"]
				_proc_sky_mat.ground_bottom_color = p["ground_bottom"]
				_proc_sky_mat.ground_horizon_color = p["ground_horizon"]

	if _sun:
		_sun.light_color = p["sun_color"]
		_sun.light_energy = float(p["sun_energy"])
		_sun.rotation_degrees = Vector3(float(p["sun_pitch_deg"]), float(p["sun_yaw_deg"]), 0.0)

	if new_night != _is_night:
		_is_night = new_night
		for item in _bld_nodes:
			var m: MeshInstance3D = item["mesh"]
			m.material_override = _bld_night_mats[int(item["style"])] if _is_night else _bld_day_mats[int(item["style"])]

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
		for pool in _lamp_pools: pool.visible = _lamps_on
		if traffic_node and traffic_node.has_method("set_lights_on"):
			traffic_node.call("set_lights_on", _lamps_on)

	if new_rain != _is_rain:
		_is_rain = new_rain
		if _rain_particles: _rain_particles.emitting = _is_rain

func get_current_env() -> String: return _current_env
func get_env_label() -> String: return _auto_label
func are_lamps_on() -> bool: return _lamps_on
