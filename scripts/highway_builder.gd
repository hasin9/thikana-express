extends Node3D
class_name HighwayBuilder

## Procedurally builds a lightweight Bangladeshi-style highway track
## optimized for smooth 60 FPS performance on Android mobile devices.

@export var road_length: float = 1200.0
@export var road_width: float = 11.0
@export var tree_spacing: float = 22.0
@export var pole_spacing: float = 36.0
@export var stop_spacing: float = 260.0

func _ready() -> void:
	_build_ground_and_road()
	_build_road_markings()
	_build_roadside_props()
	_flush_batches()
	add_child(load("res://scripts/traffic.gd").new())

## Static props are grouped into MultiMeshes (per 150 m chunk, so far chunks get culled).
var _batches: Dictionary = {}

func _queue(mesh: Mesh, mat: Material, pos: Vector3) -> void:
	var key := [mesh, mat, floori(pos.z / 150.0)]
	if not _batches.has(key):
		_batches[key] = []
	_batches[key].append(pos)

func _flush_batches() -> void:
	for key in _batches:
		var points: Array = _batches[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = key[0]
		mm.instance_count = points.size()
		for i in points.size():
			mm.set_instance_transform(i, Transform3D(Basis(), points[i]))
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = key[1]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	_batches.clear()

func _make_mat(color: Color, roughness: float = 0.9) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat

func _build_ground_and_road() -> void:
	var z_center: float = -road_length * 0.45

	# Grass field (with collision so bus never falls into void)
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	var ground_mesh := MeshInstance3D.new()
	var ground_box := BoxMesh.new()
	ground_box.size = Vector3(260.0, 0.5, road_length + 200.0)
	ground_mesh.mesh = ground_box
	ground_mesh.material_override = _make_mat(Color(0.24, 0.46, 0.21), 0.98)
	ground_mesh.position = Vector3(0.0, -0.25, z_center)
	ground.add_child(ground_mesh)

	var ground_col := CollisionShape3D.new()
	var col_shape := BoxShape3D.new()
	col_shape.size = ground_box.size
	ground_col.shape = col_shape
	ground_col.position = ground_mesh.position
	ground.add_child(ground_col)
	add_child(ground)

	# Dirt / brick shoulders
	var shoulder_mesh := MeshInstance3D.new()
	var shoulder_box := BoxMesh.new()
	shoulder_box.size = Vector3(road_width + 5.0, 0.04, road_length)
	shoulder_mesh.mesh = shoulder_box
	shoulder_mesh.material_override = _make_mat(Color(0.56, 0.47, 0.36), 0.96)
	shoulder_mesh.position = Vector3(0.0, 0.01, z_center)
	add_child(shoulder_mesh)

	# Asphalt highway surface
	var road_mesh := MeshInstance3D.new()
	var road_box := BoxMesh.new()
	road_box.size = Vector3(road_width, 0.05, road_length)
	road_mesh.mesh = road_box
	road_mesh.material_override = _make_mat(Color(0.18, 0.19, 0.21), 0.85)
	road_mesh.position = Vector3(0.0, 0.02, z_center)
	add_child(road_mesh)

func _build_road_markings() -> void:
	var z_center: float = -road_length * 0.45
	var z_start: float = z_center + road_length * 0.5 - 8.0
	var z_end: float = z_center - road_length * 0.5 + 8.0

	var yellow_mat := _make_mat(Color(0.95, 0.78, 0.16), 0.7)
	var white_mat := _make_mat(Color(0.92, 0.93, 0.94), 0.75)

	# Solid white edge lines
	var edge_box := BoxMesh.new()
	edge_box.size = Vector3(0.18, 0.02, road_length - 4.0)
	for side in [-1.0, 1.0]:
		var edge := MeshInstance3D.new()
		edge.mesh = edge_box
		edge.material_override = white_mat
		edge.position = Vector3(side * (road_width * 0.5 - 0.55), 0.052, z_center)
		add_child(edge)

	# Dashed yellow center line
	var dash_box := BoxMesh.new()
	dash_box.size = Vector3(0.18, 0.02, 4.0)
	var z: float = z_start
	while z > z_end:
		_queue(dash_box, yellow_mat, Vector3(0.0, 0.052, z))
		z -= 10.0

func _build_roadside_props() -> void:
	var z_center: float = -road_length * 0.45
	var z_start: float = z_center + road_length * 0.5 - 15.0
	var z_end: float = z_center - road_length * 0.5 + 15.0

	var trunk_mat := _make_mat(Color(0.36, 0.24, 0.14), 0.95)
	var leaf_mat := _make_mat(Color(0.16, 0.42, 0.15), 0.9)
	var pole_mat := _make_mat(Color(0.45, 0.47, 0.5), 0.6)
	var lamp_mat := _make_mat(Color(1.0, 0.92, 0.65), 0.3)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.88, 0.5)
	lamp_mat.emission_energy_multiplier = 1.6

	var shelter_mat := _make_mat(Color(0.06, 0.42, 0.28), 0.7)
	var pillar_mat := _make_mat(Color(0.88, 0.86, 0.80), 0.8)

	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.34
	trunk_mesh.height = 3.2
	trunk_mesh.radial_segments = 6

	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 2.1
	crown_mesh.height = 3.6
	crown_mesh.radial_segments = 8
	crown_mesh.rings = 5

	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.08
	pole_mesh.bottom_radius = 0.12
	pole_mesh.height = 6.5
	pole_mesh.radial_segments = 6

	var arm_mesh := BoxMesh.new()
	arm_mesh.size = Vector3(1.8, 0.1, 0.12)

	var lamp_mesh := BoxMesh.new()
	lamp_mesh.size = Vector3(0.45, 0.12, 0.22)

	var z: float = z_start
	var idx: int = 0
	while z > z_end:
		# Trees on both sides
		for side in [-1.0, 1.0]:
			var offset_x: float = side * (road_width * 0.5 + 6.5 + (idx % 3) * 2.2)
			_queue(trunk_mesh, trunk_mat, Vector3(offset_x, 1.6, z))

			_queue(crown_mesh, leaf_mat, Vector3(offset_x, 4.1, z))
		idx += 1
		z -= tree_spacing

	# Streetlights alternating sides
	z = z_start - 10.0
	var p_idx: int = 0
	while z > z_end:
		var side: float = -1.0 if p_idx % 2 == 0 else 1.0
		var px: float = side * (road_width * 0.5 + 2.6)
		_queue(pole_mesh, pole_mat, Vector3(px, 3.25, z))

		_queue(arm_mesh, pole_mat, Vector3(px - side * 0.85, 6.45, z))

		_queue(lamp_mesh, lamp_mat, Vector3(px - side * 1.55, 6.38, z))

		p_idx += 1
		z -= pole_spacing

	# Roadside Bus Stop Shelters (Thikana Express Stops)
	var roof_mesh := BoxMesh.new()
	roof_mesh.size = Vector3(3.2, 0.25, 8.0)
	var pillar_mesh := BoxMesh.new()
	pillar_mesh.size = Vector3(0.25, 3.0, 0.25)

	z = -120.0
	while z > z_end + 40.0:
		var sx: float = road_width * 0.5 + 4.0
		var shelter := Node3D.new()
		shelter.position = Vector3(sx, 0.0, z)

		var roof := MeshInstance3D.new()
		roof.mesh = roof_mesh
		roof.material_override = shelter_mat
		roof.position = Vector3(0.0, 3.15, 0.0)
		shelter.add_child(roof)

		for pz in [-3.4, 3.4]:
			for px_off in [-1.2, 1.2]:
				var pil := MeshInstance3D.new()
				pil.mesh = pillar_mesh
				pil.material_override = pillar_mat
				pil.position = Vector3(px_off, 1.5, pz)
				shelter.add_child(pil)

		add_child(shelter)
		z -= stop_spacing

	# Physical roadside guardrails / barriers (for realistic collision damage)
	var rail_mat := _make_mat(Color(0.76, 0.78, 0.80), 0.5)
	var post_mat := _make_mat(Color(0.32, 0.34, 0.36), 0.7)
	var rail_box := BoxMesh.new()
	rail_box.size = Vector3(0.28, 0.55, 18.0)
	var post_box := BoxMesh.new()
	post_box.size = Vector3(0.22, 0.9, 0.22)
	var rail_col_shape := BoxShape3D.new()
	rail_col_shape.size = Vector3(0.35, 1.0, 18.0)

	var rz: float = -70.0
	while rz > z_end + 30.0:
		for side in [-1.0, 1.0]:
			var rx: float = side * (road_width * 0.5 + 3.6)
			var rail_body := StaticBody3D.new()
			rail_body.position = Vector3(rx, 0.5, rz)

			_queue(rail_box, rail_mat, Vector3(rx, 0.7, rz))
			for pz in [-7.5, 0.0, 7.5]:
				_queue(post_box, post_mat, Vector3(rx, 0.45, rz + pz))

			var col := CollisionShape3D.new()
			col.shape = rail_col_shape
			rail_body.add_child(col)
			add_child(rail_body)
		rz -= 75.0

