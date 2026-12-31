extends Node
class_name CameraSystem

## Modular Multi-Mode Camera Controller (Cinemachine / BCGCamera equivalent).
## Reference: Others but important/metadata_summary.md -> camera_mirrors
## Modes: DRIVER (Cockpit), CHASE, HOOD, ORBIT (360 touch/mouse drag).

signal camera_mode_changed(mode_name: String)

enum CamMode { CHASE, DRIVER, HOOD, ORBIT }

const MODE_NAMES: Array[String] = ["REAR", "DRIVER", "HOOD", "360 VIEW"]

@export var camera_path: NodePath
@export var target_path: NodePath
@export var follow_speed: float = 8.0

var current_mode: CamMode = CamMode.CHASE
var orbit_yaw: float = 0.45
var orbit_pitch: float = 0.24
var orbit_dist: float = 11.5

var _camera: Camera3D
var _target: Node3D
var _shake: float = 0.0
var _look_at_pos: Vector3 = Vector3.ZERO

func _ready() -> void:
	if camera_path != NodePath(""):
		_camera = get_node_or_null(camera_path) as Camera3D
	if target_path != NodePath(""):
		_target = get_node_or_null(target_path) as Node3D
	elif get_parent() and get_parent().get_parent() is Node3D:
		_target = get_parent().get_parent() as Node3D

func cycle_mode() -> String:
	current_mode = ((int(current_mode) + 1) % 4) as CamMode
	var nm: String = MODE_NAMES[int(current_mode)]
	camera_mode_changed.emit(nm)
	return nm

func set_mode(new_mode: CamMode) -> void:
	current_mode = new_mode
	camera_mode_changed.emit(MODE_NAMES[int(current_mode)])

func add_impulse_shake(intensity: float) -> void:
	_shake = maxf(_shake, clampf(intensity, 0.0, 1.0))

func get_mode_name() -> String:
	return MODE_NAMES[int(current_mode)]

func _process(delta: float) -> void:
	if _camera == null or _target == null:
		return
	var desired_pos: Vector3 = _target.to_global(Vector3(0.0, 4.4, 11.4))
	var desired_look: Vector3 = _target.to_global(Vector3(0.0, 2.0, -3.5))

	if current_mode == CamMode.DRIVER:
		desired_pos = _target.to_global(Vector3(0.65, 2.56, -3.17))
		desired_look = _target.to_global(Vector3(0.45, 1.95, -14.0))
	elif current_mode == CamMode.HOOD:
		desired_pos = _target.to_global(Vector3(0.0, 2.25, -4.55))
		desired_look = _target.to_global(Vector3(0.0, 1.85, -18.0))
	elif current_mode == CamMode.ORBIT:
		var center: Vector3 = _target.to_global(Vector3(0.0, 2.0, 0.0))
		desired_pos = center + Vector3(
			sin(orbit_yaw) * cos(orbit_pitch) * orbit_dist,
			sin(orbit_pitch) * orbit_dist,
			cos(orbit_yaw) * cos(orbit_pitch) * orbit_dist
		)
		desired_look = center

	var w: float = clampf(follow_speed * delta, 0.0, 1.0)
	_camera.global_position = desired_pos if current_mode == CamMode.DRIVER else _camera.global_position.lerp(desired_pos, w)
	_look_at_pos = desired_look if current_mode == CamMode.DRIVER else _look_at_pos.lerp(desired_look, w)
	if _camera.global_position.distance_squared_to(_look_at_pos) > 0.001:
		_camera.look_at(_look_at_pos, Vector3.UP)

	if _shake > 0.005:
		_shake = move_toward(_shake, 0.0, delta * 2.8)
		_camera.h_offset = sin(_shake * 37.0) * _shake * 0.20
		_camera.v_offset = cos(_shake * 29.0) * _shake * 0.20
	else:
		_camera.h_offset = 0.0
		_camera.v_offset = 0.0
