extends Node
class_name RouteEventsSystem

## Cox's Bazar Route Gameplay Events (from Unity `link.xml` / `catalog.json`):
## - SpeedChecker cameras
## - TollPlazaPole automated gates (Police Toll Gate & Cox Toll Plaza)
## - RepairService / CarWash / Fuel Bay
## - PlayerXPHandler rank progression

signal event_triggered(msg: String, kind: String, cash_delta: int, xp_delta: int, repair_bus: bool, refuel_bus: bool)

const SPEED_ZONES: Array = [
	{"name": "Chakaria Speed Cam",     "s":  980.0, "limit_kmh": 65.0, "fine": 80},
	{"name": "Tunnel Speed Cam",       "s": 2480.0, "limit_kmh": 60.0, "fine": 100},
	{"name": "Marine Drive Speed Cam", "s": 5120.0, "limit_kmh": 75.0, "fine": 100},
	{"name": "Kalatoli Speed Cam",     "s": 6680.0, "limit_kmh": 60.0, "fine": 80},
]

const TOLL_PLAZAS: Array = [
	{"name": "Police Toll Gate", "s": 1340.0, "fee": 50},
	{"name": "Cox Toll Plaza",   "s": 3740.0, "fee": 100},
]

const SERVICE_BAYS: Array = [
	{"name": "Ramu Fuel & Wash",     "s": 3180.0, "cost": 75},
	{"name": "Kalatoli Service Bay", "s": 6420.0, "cost": 75},
]

var xp: int = 0
var _speed_done: Array[bool] = []
var _toll_done: Array[bool] = []
var _svc_done: Array[bool] = []

func _ready() -> void:
	reset_events()

func reset_events() -> void:
	_speed_done.clear()
	for i in range(SPEED_ZONES.size()):
		_speed_done.append(false)
	_toll_done.clear()
	for i in range(TOLL_PLAZAS.size()):
		_toll_done.append(false)
	_svc_done.clear()
	for i in range(SERVICE_BAYS.size()):
		_svc_done.append(false)

func add_xp(points: int) -> void:
	xp = maxi(0, xp + points)

func get_rank_title() -> String:
	if xp >= 1200:
		return "Master Ostad"
	if xp >= 650:
		return "Senior Driver"
	if xp >= 250:
		return "City Driver"
	return "Rookie"

func update_route_events(bus_s: float, speed_kmh: float, damage: float, fuel: float) -> void:
	for i in range(SPEED_ZONES.size()):
		if _speed_done[i]:
			continue
		var z: Dictionary = SPEED_ZONES[i]
		if absf(bus_s - float(z["s"])) < 18.0:
			_speed_done[i] = true
			var lim: float = float(z["limit_kmh"])
			if speed_kmh > lim + 5.0:
				var fine: int = int(z["fine"])
				event_triggered.emit("SPEED CAM (%dkm/h)! Fine -Tk %d" % [int(speed_kmh), fine], "warn", -fine, -15, false, false)
			else:
				event_triggered.emit("Safe Speed Pass! +25 XP", "stop", 0, 25, false, false)

	for i in range(TOLL_PLAZAS.size()):
		if _toll_done[i]:
			continue
		var tp: Dictionary = TOLL_PLAZAS[i]
		if absf(bus_s - float(tp["s"])) < 22.0:
			_toll_done[i] = true
			var fee: int = int(tp["fee"])
			event_triggered.emit("%s: Paid -Tk %d (+40 XP)" % [String(tp["name"]), fee], "info", -fee, 40, false, false)

	for i in range(SERVICE_BAYS.size()):
		if _svc_done[i]:
			continue
		var sb: Dictionary = SERVICE_BAYS[i]
		if absf(bus_s - float(sb["s"])) < 28.0 and speed_kmh < 25.0 and (damage > 4.0 or fuel < 85.0):
			_svc_done[i] = true
			var cost: int = int(sb["cost"])
			event_triggered.emit("%s: Repaired & Refueled (-Tk %d)" % [String(sb["name"]), cost], "stop", -cost, 30, true, true)
