extends Node3D
class_name BusCameraRig

## Multi-mode camera rig for Thikana Express: Chase, Driver (Cockpit), and Overhead.

enum Mode { CHASE, COCKPIT, OVERHEAD }

@export var target_path: NodePath
@export var follow_speed: float = 7.5
@export var look_speed: float = 9.0

@onready var camera: Camera3D = $Camera3D

var _target: Node3D
var _mode: Mode = Mode.CHASE
var _current_look_at: Vector3 = Vector3.ZERO

const OFFSETS := {
	Mode.CHASE: Vector3(0.0, 4.6, 11.5),
	Mode.COCKPIT: Vector3(-0.75, 2.35, -3.55),
	Mode.OVERHEAD: Vector3(0.0, 14.0, 16.0),
}

const LOOK_OFFSETS := {
	Mode.CHASE: Vector3(0.0, 2.0, -3.0),
	Mode.COCKPIT: Vector3(-0.55, 2.15, -18.0),
	Mode.OVERHEAD: Vector3(0.0, 1.0, -4.0),
}

const MODE_NAMES := {
	Mode.CHASE: "Chase Cam",
	Mode.COCKPIT: "Driver Cam",
	Mode.OVERHEAD: "Top Cam",
}

func _ready() -> void:
	if target_path != NodePath(""):
		_target = get_node_or_null(target_path) as Node3D
	if _target:
		global_position = _target.to_global(OFFSETS[_mode])
		_current_look_at = _target.to_global(LOOK_OFFSETS[_mode])
		look_at(_current_look_at, Vector3.UP)

func _physics_process(delta: float) -> void:
	if _target == null:
		return

	if Input.is_action_just_pressed("toggle_camera"):
		cycle_camera()

	var desired_pos: Vector3 = _target.to_global(OFFSETS[_mode])
	var desired_look: Vector3 = _target.to_global(LOOK_OFFSETS[_mode])

	if _mode == Mode.COCKPIT:
		global_position = desired_pos
		_current_look_at = desired_look
	else:
		global_position = global_position.lerp(desired_pos, clampf(follow_speed * delta, 0.0, 1.0))
		_current_look_at = _current_look_at.lerp(desired_look, clampf(look_speed * delta, 0.0, 1.0))

	if global_position.distance_squared_to(_current_look_at) > 0.001:
		look_at(_current_look_at, Vector3.UP)

func cycle_camera() -> String:
	_mode = ((_mode + 1) % 3) as Mode
	if camera:
		camera.fov = 72.0 if _mode == Mode.COCKPIT else 62.0
	var mode_name: String = MODE_NAMES[_mode]
	if _target and _target.has_signal("camera_mode_changed"):
		_target.emit_signal("camera_mode_changed", mode_name)
	return mode_name

func get_mode_name() -> String:
	return MODE_NAMES[_mode]
