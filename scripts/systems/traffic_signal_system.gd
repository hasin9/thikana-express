extends Node
class_name TrafficSignalSystem

## Modular Traffic Waypoint & Signal Intersection System (Gley.TrafficSystem equivalent).
## Reference: Others but important/metadata_summary.md -> traffic_navigation
## Manages signal phase cycling, red-light violation events, and horn-yield hooks.

signal signal_changed(index: int, state: String)
signal red_light_violation(signal_name: String, fine_tk: int)

@export var fine_amount_tk: int = 100
@export var default_cycle_s: float = 26.0
@export var default_red_s: float = 12.0

var signals_data: Array[Dictionary] = []
var sim_time: float = 0.0
var _last_states: Array[String] = []

func register_signal(sig_name: String, pos_s: float, phase: float, red_s: float = -1.0, cycle_s: float = -1.0) -> void:
	signals_data.append({
		"name": sig_name,
		"s": pos_s,
		"phase": phase,
		"red_s": default_red_s if red_s < 0.0 else red_s,
		"cyc_s": default_cycle_s if cycle_s < 0.0 else cycle_s,
		"fined": false,
	})
	_last_states.append("green")

func get_signal_state(idx: int) -> String:
	if idx < 0 or idx >= signals_data.size():
		return "green"
	var sg: Dictionary = signals_data[idx]
	var cyc: float = fposmod(sim_time + float(sg["phase"]), float(sg["cyc_s"]))
	if cyc < float(sg["red_s"]):
		return "red"
	if cyc < float(sg["red_s"]) + 2.0:
		return "yellow"
	return "green"

func check_player_crossing(player_s: float, speed_kmh: float) -> void:
	for i in range(signals_data.size()):
		var sg: Dictionary = signals_data[i]
		if bool(sg["fined"]):
			continue
		var d_ahead: float = float(sg["s"]) - player_s
		if d_ahead < 1.0 and d_ahead > -6.0 and get_signal_state(i) == "red" and speed_kmh > 15.0:
			sg["fined"] = true
			red_light_violation.emit(String(sg["name"]), fine_amount_tk)

func reset_violations() -> void:
	for sg in signals_data:
		sg["fined"] = false

func _process(delta: float) -> void:
	sim_time += delta
	for i in range(signals_data.size()):
		var st: String = get_signal_state(i)
		if st != _last_states[i]:
			_last_states[i] = st
			signal_changed.emit(i, st)
