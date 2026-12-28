extends VehicleBody3D
class_name BusController

## Driving controller for Thikana Express.
## Supports both Keyboard (WASD / Arrow keys / Space) and Mobile Touch UI inputs.

signal speed_changed(speed_kmh: float, gear_label: String, rpm_ratio: float)
signal camera_mode_changed(mode_name: String)

@export_group("Engine & Physics")
@export var max_engine_force: float = 2600.0
@export var max_reverse_force: float = 1400.0
@export var max_brake_force: float = 120.0
@export var handbrake_force: float = 260.0
@export var max_speed_kmh: float = 110.0
@export var max_steer_angle_deg: float = 30.0
@export var steer_response: float = 5.5

@export_group("Model Alignment")
## Change to 180 if the bus model faces backwards relative to driving direction.
@export var visual_yaw_offset_deg: float = 0.0

@onready var bus_visual: Node3D = $BusVisual
@onready var spawn_transform: Transform3D = global_transform

# Touch input state set by HUD buttons (-1.0 to 1.0)
var touch_throttle: float = 0.0
var touch_brake: float = 0.0
var touch_steer: float = 0.0
var touch_handbrake: bool = false

var _current_steer: float = 0.0
var _current_gear: String = "N"
var _speed_kmh: float = 0.0

func _ready() -> void:
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, 0.45, 0.0)
	if bus_visual:
		bus_visual.rotation_degrees.y = visual_yaw_offset_deg

func _physics_process(delta: float) -> void:
	var kb_accel: float = Input.get_action_strength("accelerate")
	var kb_brake: float = Input.get_action_strength("brake")
	var kb_steer: float = Input.get_action_strength("steer_left") - Input.get_action_strength("steer_right")
	var kb_handbrake: bool = Input.is_action_pressed("handbrake")

	var accel_input: float = clampf(maxf(kb_accel, touch_throttle), 0.0, 1.0)
	var brake_input: float = clampf(maxf(kb_brake, touch_brake), 0.0, 1.0)
	var steer_input: float = clampf(kb_steer + touch_steer, -1.0, 1.0)
	var is_handbrake: bool = kb_handbrake or touch_handbrake

	# Calculate forward speed in km/h (Godot forward is -Z)
	var forward_dir: Vector3 = -global_transform.basis.z
	var forward_speed_ms: float = linear_velocity.dot(forward_dir)
	_speed_kmh = absf(forward_speed_ms) * 3.6

	# Speed-sensitive steering so high-speed driving stays smooth
	var speed_factor: float = clampf(1.0 - (_speed_kmh / 140.0), 0.35, 1.0)
	var target_steer: float = deg_to_rad(max_steer_angle_deg) * steer_input * speed_factor
	_current_steer = move_toward(_current_steer, target_steer, steer_response * delta)
	steering = _current_steer

	# Engine & Braking logic
	engine_force = 0.0
	brake = 0.0

	if is_handbrake:
		brake = handbrake_force
		_current_gear = "P"
	elif accel_input > 0.01:
		if forward_speed_ms < -0.5:
			# Moving backwards -> brake first
			brake = max_brake_force * accel_input
			_current_gear = "R"
		elif _speed_kmh < max_speed_kmh:
			engine_force = -max_engine_force * accel_input
			_update_forward_gear()
		else:
			_update_forward_gear()
	elif brake_input > 0.01:
		if forward_speed_ms > 0.8:
			# Moving forward -> apply brake
			brake = max_brake_force * brake_input
			_update_forward_gear()
		else:
			# Stopped or reversing -> reverse gear
			engine_force = max_reverse_force * brake_input
			_current_gear = "R"
	else:
		# Gentle rolling drag
		brake = 10.0
		if _speed_kmh < 1.0:
			_current_gear = "N"
		elif forward_speed_ms < -0.5:
			_current_gear = "R"
		else:
			_update_forward_gear()

	var rpm_ratio: float = clampf(fmod(_speed_kmh, 22.0) / 22.0, 0.15, 0.98) if _speed_kmh > 2.0 else 0.12
	speed_changed.emit(_speed_kmh, _current_gear, rpm_ratio)

	if Input.is_action_just_pressed("reset_bus"):
		reset_bus()

func _update_forward_gear() -> void:
	if _speed_kmh < 1.0:
		_current_gear = "1"
	elif _speed_kmh < 22.0:
		_current_gear = "1"
	elif _speed_kmh < 42.0:
		_current_gear = "2"
	elif _speed_kmh < 64.0:
		_current_gear = "3"
	elif _speed_kmh < 85.0:
		_current_gear = "4"
	else:
		_current_gear = "5"

func reset_bus() -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = Transform3D(spawn_transform.basis, Vector3(global_position.x, spawn_transform.origin.y + 0.6, global_position.z))
	rotation.x = 0.0
	rotation.z = 0.0

func set_touch_controls(throttle: float, brake_val: float, steer: float, handbrake: bool = false) -> void:
	touch_throttle = throttle
	touch_brake = brake_val
	touch_steer = steer
	touch_handbrake = handbrake
