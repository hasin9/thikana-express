extends Node
class_name SteeringInputSystem

## Modular Steering & Mobile Controller Input System
## Reference: Others but important/metadata_summary.md -> steering_input
## Supports Steering Wheel, Touch Buttons, Tilt/Gyro fallback, and Counter-Steer assist.

signal steering_updated(angle_rad: float, normalized_input: float)
signal control_mode_changed(mode_name: String)

enum SteeringMode { WHEEL, BUTTONS, TILT }

@export var vehicle_body_path: NodePath
@export var mode: SteeringMode = SteeringMode.WHEEL
@export var max_steer_deg: float = 34.0
@export var wheel_sensitivity: float = 1.0
@export var steer_response: float = 1.25
@export var counter_steer_enabled: bool = true

var raw_input: float = 0.0
var current_steer_rad: float = 0.0
var _body: VehicleBody3D

func _ready() -> void:
	if vehicle_body_path != NodePath(""):
		_body = get_node_or_null(vehicle_body_path) as VehicleBody3D
	elif get_parent() and get_parent().get_parent() is VehicleBody3D:
		_body = get_parent().get_parent() as VehicleBody3D

func set_steering_mode(new_mode: SteeringMode) -> void:
	mode = new_mode
	var names: Array[String] = ["WHEEL", "BUTTONS", "TILT"]
	control_mode_changed.emit(names[int(mode)])

func set_steering_input(val: float) -> void:
	raw_input = clampf(val * wheel_sensitivity, -1.0, 1.0)

func _physics_process(delta: float) -> void:
	var input_val: float = raw_input
	if mode == SteeringMode.TILT:
		var accel: Vector3 = Input.get_accelerometer()
		input_val = clampf(-accel.x * 0.25 * wheel_sensitivity, -1.0, 1.0)
	elif absf(input_val) < 0.01:
		var kb: float = Input.get_action_strength("steer_left") - Input.get_action_strength("steer_right")
		if absf(kb) > 0.01:
			input_val = kb

	var speed_kmh: float = (_body.linear_velocity.length() * 3.6) if _body else 0.0
	var speed_limit: float = clampf(1.0 - (speed_kmh / 160.0), 0.35, 1.0)
	var target_rad: float = deg_to_rad(max_steer_deg) * input_val * speed_limit

	if counter_steer_enabled and absf(input_val) < 0.05:
		current_steer_rad = move_toward(current_steer_rad, 0.0, steer_response * 1.4 * delta)
	else:
		current_steer_rad = move_toward(current_steer_rad, target_rad, steer_response * delta)

	if _body:
		_body.steering = current_steer_rad
	steering_updated.emit(current_steer_rad, input_val)
