extends Node
class_name UIHudSystem

## Modular UI / Dashboard / Trip Economy Coordinator (DashboardUI / GarageController equivalent).
## Reference: Others but important/metadata_summary.md -> ui_garage_economy
## Decouples vehicle & gameplay systems from specific HUD scenes.

signal hud_snapshot(snapshot: Dictionary)
signal toast_message(text: String, kind: String, duration: float)

@export var emit_hz: float = 10.0

var cash_tk: int = 0
var pax_current: int = 0
var pax_capacity: int = 40
var speed_kmh: float = 0.0
var gear_label: String = "D1"
var fuel_liters: float = 95.0
var health_pct: float = 100.0
var active_camera: String = "REAR"
var _acc: float = 0.0

func add_fare(amount_tk: int, stop_name: String) -> void:
	cash_tk = maxi(0, cash_tk + amount_tk)
	toast_message.emit("%s: +Tk %d" % [stop_name, amount_tk], "stop", 2.4)

func apply_fine(amount_tk: int, reason: String) -> void:
	cash_tk = maxi(0, cash_tk - amount_tk)
	toast_message.emit("%s (-Tk %d)" % [reason, amount_tk], "warn", 2.6)

func update_vehicle_metrics(spd: float, gear: String, fuel: float, hp: float) -> void:
	speed_kmh = spd
	gear_label = gear
	fuel_liters = fuel
	health_pct = hp

func update_passengers(cur: int, cap: int) -> void:
	pax_current = cur
	pax_capacity = cap

func update_camera_name(cam_name: String) -> void:
	active_camera = cam_name

func _process(delta: float) -> void:
	_acc += delta
	var interval: float = 1.0 / maxf(1.0, emit_hz)
	if _acc < interval:
		return
	_acc = 0.0
	hud_snapshot.emit({
		"cash_tk": cash_tk,
		"pax": pax_current,
		"pax_capacity": pax_capacity,
		"speed_kmh": speed_kmh,
		"gear": gear_label,
		"fuel": fuel_liters,
		"health": health_pct,
		"camera": active_camera,
	})
