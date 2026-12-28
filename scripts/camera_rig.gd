extends Node3D
class_name BusCameraRig

## 3 Camera Modes for Thikana Express:
## 1. CHASE  - Smooth rear follow cam
## 2. DRIVER - Cockpit view with sleek interior dashboard frame
## 3. ORBIT  - 360-degree touch/mouse drag around the entire bus

enum Mode { CHASE, DRIVER, ORBIT }

const MODE_NAMES := {
	Mode.CHASE: "REAR",
	Mode.DRIVER: "DRIVER",
	Mode.ORBIT: "360 VIEW",
}

@export var target_path: NodePath
@export var follow_speed: float = 8.0
@export var look_speed: float = 10.0

@onready var camera: Camera3D = $Camera3D

var _target: Node3D
var _mode: Mode = Mode.CHASE
var _current_look_at: Vector3 = Vector3.ZERO
var _shake: float = 0.0
var _rng := RandomNumberGenerator.new()

# Orbit state (touch / mouse drag)
var _orbit_yaw: float = 0.45
var _orbit_pitch: float = 0.24
var _orbit_dist: float = 11.5
var _dragging: bool = false

# Cockpit dash overlay node (attached to camera when in DRIVER mode)
var _cockpit_frame: Node3D

func _ready() -> void:
	_rng.randomize()
	if target_path != NodePath(""):
		_target = get_node_or_null(target_path) as Node3D
		if _target and _target.has_signal("impact_occurred"):
			_target.connect("impact_occurred", _on_impact)

	_build_cockpit_frame()

	if _target:
		global_position = _target.to_global(Vector3(0.0, 4.4, 11.5))
		_current_look_at = _target.to_global(Vector3(0.0, 2.0, -3.5))
		look_at(_current_look_at, Vector3.UP)

func _build_cockpit_frame() -> void:
	if camera == null:
		return
	_cockpit_frame = Node3D.new()
	_cockpit_frame.name = "CockpitFrame"
	_cockpit_frame.visible = false
	camera.add_child(_cockpit_frame)

	var dash_mat := StandardMaterial3D.new()
	dash_mat.albedo_color = Color(0.11, 0.13, 0.15)
	dash_mat.roughness = 0.65
	dash_mat.metallic = 0.15

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.06, 0.56, 0.36)
	trim_mat.roughness = 0.45
	trim_mat.metallic = 0.35

	var pillar_mat := StandardMaterial3D.new()
	pillar_mat.albedo_color = Color(0.08, 0.09, 0.11)
	pillar_mat.roughness = 0.7

	var cluster_mat := StandardMaterial3D.new()
	cluster_mat.albedo_color = Color(0.04, 0.12, 0.18)
	cluster_mat.emission_enabled = true
	cluster_mat.emission = Color(0.08, 0.55, 0.48)
	cluster_mat.emission_energy_multiplier = 0.65

	# Curved main dashboard ledge
	var dash := MeshInstance3D.new()
	var dash_box := BoxMesh.new()
	dash_box.size = Vector3(2.8, 0.28, 0.65)
	dash.mesh = dash_box
	dash.material_override = dash_mat
	dash.position = Vector3(0.0, -0.56, -0.95)
	dash.rotation_degrees.x = 8.0
	_cockpit_frame.add_child(dash)

	# Thikana Express green accent strip along dashboard
	var strip := MeshInstance3D.new()
	var strip_box := BoxMesh.new()
	strip_box.size = Vector3(2.75, 0.032, 0.06)
	strip.mesh = strip_box
	strip.material_override = trim_mat
	strip.position = Vector3(0.0, -0.43, -0.66)
	_cockpit_frame.add_child(strip)

	# Glowing digital instrument cluster pod
	var pod := MeshInstance3D.new()
	var pod_box := BoxMesh.new()
	pod_box.size = Vector3(0.56, 0.14, 0.06)
	pod.mesh = pod_box
	pod.material_override = cluster_mat
	pod.position = Vector3(-0.08, -0.39, -0.82)
	pod.rotation_degrees.x = -12.0
	_cockpit_frame.add_child(pod)

	# Windshield side pillars (left & right) + top visor
	var pillar_box := BoxMesh.new()
	pillar_box.size = Vector3(0.09, 1.55, 0.12)
	for side in [-1.0, 1.0]:
		var p := MeshInstance3D.new()
		p.mesh = pillar_box
		p.material_override = pillar_mat
		p.position = Vector3(side * 1.18, 0.05, -0.86)
		p.rotation_degrees.z = side * 6.0
		_cockpit_frame.add_child(p)

	var visor := MeshInstance3D.new()
	var visor_box := BoxMesh.new()
	visor_box.size = Vector3(2.55, 0.16, 0.18)
	visor.mesh = visor_box
	visor.material_override = pillar_mat
	visor.position = Vector3(0.0, 0.64, -0.84)
	_cockpit_frame.add_child(visor)

func _unhandled_input(event: InputEvent) -> void:
	if _mode != Mode.ORBIT:
		return
	if event is InputEventScreenTouch:
		_dragging = event.pressed
	elif event is InputEventScreenDrag:
		_orbit_yaw -= event.relative.x * 0.0085
		_orbit_pitch = clampf(_orbit_pitch + event.relative.y * 0.0065, -0.10, 1.15)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		_orbit_yaw -= event.relative.x * 0.0075
		_orbit_pitch = clampf(_orbit_pitch + event.relative.y * 0.006, -0.10, 1.15)

func _physics_process(delta: float) -> void:
	if _target == null:
		return

	if Input.is_action_just_pressed("toggle_camera"):
		cycle_camera()

	var desired_pos: Vector3
	var desired_look: Vector3

	match _mode:
		Mode.CHASE:
			desired_pos = _target.to_global(Vector3(0.0, 4.4, 11.4))
			desired_look = _target.to_global(Vector3(0.0, 2.0, -3.5))
			global_position = global_position.lerp(desired_pos, clampf(follow_speed * delta, 0.0, 1.0))
			_current_look_at = _current_look_at.lerp(desired_look, clampf(look_speed * delta, 0.0, 1.0))
		Mode.DRIVER:
			desired_pos = _target.to_global(Vector3(-0.62, 2.28, -4.15))
			desired_look = _target.to_global(Vector3(-0.48, 2.08, -22.0))
			global_position = desired_pos
			_current_look_at = desired_look
		Mode.ORBIT:
			var center: Vector3 = _target.to_global(Vector3(0.0, 2.0, 0.0))
			var offset := Vector3(
				sin(_orbit_yaw) * cos(_orbit_pitch) * _orbit_dist,
				sin(_orbit_pitch) * _orbit_dist,
				cos(_orbit_yaw) * cos(_orbit_pitch) * _orbit_dist
			)
			desired_pos = center + offset
			global_position = global_position.lerp(desired_pos, clampf(10.0 * delta, 0.0, 1.0))
			_current_look_at = center

	if global_position.distance_squared_to(_current_look_at) > 0.001:
		look_at(_current_look_at, Vector3.UP)

	# Apply collision impact shake
	if _shake > 0.005:
		_shake = move_toward(_shake, 0.0, delta * 2.8)
		camera.h_offset = _rng.randf_range(-_shake, _shake) * 0.25
		camera.v_offset = _rng.randf_range(-_shake, _shake) * 0.25
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0

func _on_impact(intensity: float) -> void:
	_shake = maxf(_shake, intensity)

func cycle_camera() -> String:
	_mode = ((_mode + 1) % 3) as Mode
	if _cockpit_frame:
		_cockpit_frame.visible = (_mode == Mode.DRIVER)
	if camera:
		camera.fov = 74.0 if _mode == Mode.DRIVER else 62.0
	return MODE_NAMES[_mode]

func get_mode_name() -> String:
	return MODE_NAMES[_mode]
