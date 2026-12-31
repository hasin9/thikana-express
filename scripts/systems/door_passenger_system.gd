extends Node
class_name DoorPassengerSystem

## Modular Door & Passenger Boarding System (BusDoor / PassengerHandler / TerminalController equivalent).
## Reference: Others but important/metadata_summary.md -> doors_passengers_terminal
## Keeps modular front/side door nodes separate; supports auto-boarding and manual toggle.

signal door_state_changed(is_open: bool)
signal boarding_started(stop_name: String, waiting_count: int)
signal boarding_completed(stop_name: String, boarded_count: int, fare_earned: int)
signal passenger_count_changed(current_pax: int, capacity: int)

@export var front_door_path: NodePath
@export var side_door_path: NodePath
@export var max_capacity: int = 40
@export var fare_per_passenger: int = 35
@export var auto_board_enabled: bool = true
@export var max_board_speed_kmh: float = 12.0

var is_open: bool = false
var is_boarding: bool = false
var current_pax: int = 0
var total_boarded: int = 0
var active_stop_name: String = ""
var _pending_count: int = 0
var _board_timer: float = 0.0
var _board_duration: float = 4.0
var _front_door: Node3D
var _side_door: Node3D
var _door_anim: float = 0.0

func _ready() -> void:
	if front_door_path != NodePath(""):
		_front_door = get_node_or_null(front_door_path) as Node3D
	if side_door_path != NodePath(""):
		_side_door = get_node_or_null(side_door_path) as Node3D

func set_door_open(open_state: bool) -> void:
	if is_open == open_state:
		return
	is_open = open_state
	door_state_changed.emit(is_open)

func toggle_door() -> void:
	set_door_open(not is_open)

func trigger_stop_boarding(stop_name: String, waiting_count: int, bus_speed_kmh: float) -> bool:
	if is_boarding or bus_speed_kmh > max_board_speed_kmh or waiting_count <= 0:
		return false
	if not auto_board_enabled and not is_open:
		return false
	is_open = true
	is_boarding = true
	active_stop_name = stop_name
	_pending_count = mini(waiting_count, max_capacity - current_pax)
	_board_timer = 0.0
	door_state_changed.emit(true)
	boarding_started.emit(stop_name, _pending_count)
	return true

func _process(delta: float) -> void:
	var target_anim: float = 1.0 if is_open else 0.0
	_door_anim = move_toward(_door_anim, target_anim, delta * 2.5)
	if _front_door:
		_front_door.rotation.y = deg_to_rad(-82.0 * _door_anim)
	if _side_door:
		_side_door.rotation.y = deg_to_rad(-76.0 * _door_anim)

	if is_boarding:
		_board_timer += delta
		if _board_timer >= _board_duration:
			var fare: int = _pending_count * fare_per_passenger
			current_pax = clampi(current_pax + _pending_count, 0, max_capacity)
			total_boarded += _pending_count
			is_boarding = false
			passenger_count_changed.emit(current_pax, max_capacity)
			boarding_completed.emit(active_stop_name, _pending_count, fare)
			_pending_count = 0
			active_stop_name = ""
			if auto_board_enabled:
				set_door_open(false)
