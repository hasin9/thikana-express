extends Node
class_name VehicleDriveSystem

## Modular Vehicle Drivetrain System (Godot 4.3 port of Unity RCC / BusController concepts).
## Reference: Others but important/metadata_summary.md -> vehicle_drive
## Handles engine state, manual/auto gears (R/N/1-5), brake/handbrake, fuel, lights, wipers, horn.

signal drivetrain_updated(state: Dictionary)
signal gear_changed(gear_index: int, gear_name: String)
signal horn_triggered(active: bool)
signal fuel_empty()

const GEARS: Array[String] = ["R", "N", "1", "2", "3", "4", "5"]
const GEAR_MAX_KMH: Dictionary = {
	"R": 15.0,
	"N": 0.0,
	"1": 18.0,
	"2": 32.0,
	"3": 50.0,
	"4": 70.0,
	"5": 90.0,
}

@export var vehicle_body_path: NodePath
@export var max_engine_force: float = 18500.0
@export var max_brake_force: float = 240.0
@export var handbrake_force: float = 420.0
@export var auto_shift_enabled: bool = true

var engine_on: bool = true
var gear_index: int = 2
var handbrake_on: bool = false
var headlight_mode: int = 0 # 0=OFF, 1=LOW, 2=HIGH
var indicator_mode: int = 0 # 0=OFF, 1=LEFT, 2=RIGHT, 3=HAZARD
var dipper_active: bool = false
var wipers_on: bool = false
var fuel_liters: float = 95.0
var fuel_capacity: float = 100.0
var health_pct: float = 100.0
var speed_kmh: float = 0.0
var rpm_ratio: float = 0.14

var _body: VehicleBody3D
var _throttle_in: float = 0.0
var _brake_in: float = 0.0

func _ready() -> void:
	if vehicle_body_path != NodePath(""):
		_body = get_node_or_null(vehicle_body_path) as VehicleBody3D
	elif get_parent() and get_parent().get_parent() is VehicleBody3D:
		_body = get_parent().get_parent() as VehicleBody3D

func set_pedals(throttle: float, brake_val: float) -> void:
	_throttle_in = clampf(throttle, 0.0, 1.0)
	_brake_in = clampf(brake_val, 0.0, 1.0)

func toggle_engine() -> void:
	engine_on = not engine_on

func shift_gear_to(idx: int) -> void:
	var clamped: int = clampi(idx, 0, GEARS.size() - 1)
	if clamped == gear_index:
		return
	gear_index = clamped
	gear_changed.emit(gear_index, GEARS[gear_index])

func shift_up() -> void:
	shift_gear_to(gear_index + 1)

func shift_down() -> void:
	shift_gear_to(gear_index - 1)

func toggle_handbrake() -> void:
	handbrake_on = not handbrake_on

func cycle_headlights() -> void:
	headlight_mode = (headlight_mode + 1) % 3

func set_indicator(mode: int) -> void:
	indicator_mode = 0 if indicator_mode == mode else mode

func set_dipper(active: bool) -> void:
	dipper_active = active

func toggle_wipers() -> void:
	wipers_on = not wipers_on

func set_horn(active: bool) -> void:
	horn_triggered.emit(active)

func refuel(amount: float = 100.0) -> void:
	fuel_liters = clampf(fuel_liters + amount, 0.0, fuel_capacity)

func _physics_process(delta: float) -> void:
	if _body == null:
		return
	var fwd: Vector3 = -_body.global_transform.basis.z
	speed_kmh = absf(_body.linear_velocity.dot(fwd)) * 3.6
	var gear_name: String = GEARS[gear_index]
	var max_spd: float = float(GEAR_MAX_KMH[gear_name])

	if auto_shift_enabled and engine_on and gear_index >= 2:
		if gear_index < GEARS.size() - 1 and _throttle_in > 0.1 and speed_kmh > max_spd * 0.86:
			shift_gear_to(gear_index + 1)
		elif gear_index > 2 and speed_kmh < max_spd * 0.38:
			shift_gear_to(gear_index - 1)
		gear_name = GEARS[gear_index]
		max_spd = float(GEAR_MAX_KMH[gear_name])

	_body.engine_force = 0.0
	_body.brake = 0.0
	if handbrake_on:
		_body.brake = handbrake_force
	elif _brake_in > 0.01:
		_body.brake = max_brake_force * _brake_in
	elif engine_on and fuel_liters > 0.01 and gear_name != "N" and _throttle_in > 0.01:
		var spd_cap: float = clampf((max_spd - speed_kmh) / 5.0, 0.0, 1.0)
		var dir_sign: float = 1.0 if gear_name == "R" else -1.0
		_body.engine_force = max_engine_force * 0.5 * _throttle_in * spd_cap * dir_sign
		fuel_liters = maxf(0.0, fuel_liters - delta * (0.015 + speed_kmh * 0.0004))
		if fuel_liters <= 0.0:
			engine_on = false
			fuel_empty.emit()

	rpm_ratio = move_toward(rpm_ratio, 0.14 + (_throttle_in * 0.65 if engine_on else -0.14), delta * 3.0)
	drivetrain_updated.emit(get_state())

func get_state() -> Dictionary:
	return {
		"engine_on": engine_on,
		"gear": GEARS[gear_index],
		"gear_index": gear_index,
		"speed_kmh": speed_kmh,
		"rpm": rpm_ratio,
		"fuel": fuel_liters,
		"health": health_pct,
		"handbrake": handbrake_on,
		"headlight_mode": headlight_mode,
		"indicator_mode": indicator_mode,
		"dipper": dipper_active,
		"wipers_on": wipers_on,
	}
