extends RefCounted
class_name DhakaRoute

## Shared Dhaka avenue configuration, route stops, traffic signals,
## and time-of-day / weather presets (left-hand drive: player X < 0).

const ROAD_HALF: float = 13.5        # Total asphalt width: 27m (6 lanes)
const MEDIAN_HALF: float = 1.25      # MRT Line-6 viaduct piers sit at X = 0
const CURB_X: float = -13.6
const ROUTE_START_Z: float = 0.0
const ROUTE_END_Z: float = -2600.0
const ROAD_MIN_Z: float = -2780.0
const ROAD_MAX_Z: float = 120.0

# Keep-left Bangladesh driving: player drives toward -Z on X < 0
const PLAYER_LANES: Array[float] = [-10.6, -7.0, -3.5] # Curb/rickshaw, Mid/bus, Fast
const ONCOMING_LANES: Array[float] = [3.6, 7.2, 10.6]  # Fast, Mid/bus, Curb/rickshaw

# 6 iconic Dhaka stops (Uttara -> Motijheel)
const STOPS: Array = [
	{"name": "Uttara", "z": 0.0, "pax_wait": 0},
	{"name": "Mirpur 10", "z": -480.0, "pax_wait": 8},
	{"name": "Agargaon", "z": -980.0, "pax_wait": 7},
	{"name": "Farmgate", "z": -1520.0, "pax_wait": 10},
	{"name": "Shahbag", "z": -2060.0, "pax_wait": 8},
	{"name": "Motijheel", "z": -2600.0, "pax_wait": 12},
]

# 5 traffic signal crossings
const SIGNALS: Array = [
	{"name": "Mirpur Rd Crossing", "z": -260.0, "phase": 0.0},
	{"name": "Kazipara Signal", "z": -740.0, "phase": 9.0},
	{"name": "Bijoy Sarani", "z": -1240.0, "phase": 17.0},
	{"name": "Karwan Bazar", "z": -1800.0, "phase": 5.0},
	{"name": "Paltan More", "z": -2320.0, "phase": 13.0},
]

const SHOP_SIGNS: Array = [
	{"bg": Color(0.72, 0.11, 0.11), "fg": Color(1.0, 0.94, 0.54), "txt": "BISMILLAH BIRIYANI"},
	{"bg": Color(0.02, 0.47, 0.34), "fg": Color(1.0, 1.0, 1.0), "txt": "JANATA PHARMACY"},
	{"bg": Color(0.11, 0.31, 0.85), "fg": Color(0.99, 0.88, 0.28), "txt": "PADMA ELECTRONICS"},
	{"bg": Color(0.49, 0.18, 0.07), "fg": Color(1.0, 0.95, 0.78), "txt": "MA-BABA TEA STALL"},
	{"bg": Color(0.06, 0.46, 0.43), "fg": Color(1.0, 1.0, 1.0), "txt": "AL-MADINA SUPER SHOP"},
	{"bg": Color(0.75, 0.09, 0.36), "fg": Color(1.0, 1.0, 1.0), "txt": "DHAKA MOBILE CARE"},
]

const BILLBOARDS: Array = [
	{"bg": Color(0.02, 0.37, 0.27), "fg": Color(0.98, 0.80, 0.08), "t1": "DHAKA METRO RAIL", "t2": "MRT LINE-6"},
	{"bg": Color(0.12, 0.23, 0.54), "fg": Color(1.0, 1.0, 1.0), "t1": "DRIVE SAFE", "t2": "THIKANA EXPRESS"},
]

const ENV_ORDER: Array[String] = ["auto", "day", "sunset", "night", "rain"]

const AUTO_CYCLE_SECONDS: float = 1080.0 # Slow realistic 18-minute full 24h cycle (~10 min daylight!)

const ENV_PRESETS: Dictionary = {
	"auto": {
		"label": "AUTO",
		"sky_top": Color(0.18, 0.50, 0.86),
		"sky_horizon": Color(0.74, 0.85, 0.94),
		"ground_bottom": Color(0.18, 0.26, 0.16),
		"ground_horizon": Color(0.58, 0.66, 0.64),
		"sun_color": Color(1.0, 0.96, 0.88),
		"sun_energy": 1.25,
		"sun_pitch_deg": -48.0,
		"sun_yaw_deg": 35.0,
		"amb_color": Color(0.72, 0.80, 0.90),
		"amb_energy": 0.55,
		"fog_color": Color(0.78, 0.84, 0.86),
		"fog_density": 0.0028,
		"night": false,
		"lamps_on": false,
		"rain": false,
	},
	"day": {
		"label": "DAY",
		"sky_top": Color(0.18, 0.50, 0.86),
		"sky_horizon": Color(0.74, 0.85, 0.94),
		"ground_bottom": Color(0.18, 0.26, 0.16),
		"ground_horizon": Color(0.58, 0.66, 0.64),
		"sun_color": Color(1.0, 0.96, 0.88),
		"sun_energy": 1.25,
		"sun_pitch_deg": -48.0,
		"sun_yaw_deg": 35.0,
		"amb_color": Color(0.72, 0.80, 0.90),
		"amb_energy": 0.55,
		"fog_color": Color(0.78, 0.84, 0.86),
		"fog_density": 0.0028,
		"night": false,
		"lamps_on": false,
		"rain": false,
	},
	"sunset": {
		"label": "SUNSET",
		"sky_top": Color(0.16, 0.20, 0.44),
		"sky_horizon": Color(0.96, 0.56, 0.32),
		"ground_bottom": Color(0.18, 0.12, 0.12),
		"ground_horizon": Color(0.74, 0.46, 0.34),
		"sun_color": Color(1.0, 0.62, 0.34),
		"sun_energy": 0.95,
		"sun_pitch_deg": -16.0,
		"sun_yaw_deg": -42.0,
		"amb_color": Color(0.62, 0.44, 0.48),
		"amb_energy": 0.48,
		"fog_color": Color(0.80, 0.52, 0.40),
		"fog_density": 0.0036,
		"night": false,
		"lamps_on": true,
		"rain": false,
	},
	"night": {
		"label": "NIGHT",
		"sky_top": Color(0.02, 0.04, 0.11),
		"sky_horizon": Color(0.11, 0.14, 0.24),
		"ground_bottom": Color(0.03, 0.04, 0.07),
		"ground_horizon": Color(0.09, 0.11, 0.18),
		"sun_color": Color(0.42, 0.52, 0.78),
		"sun_energy": 0.36,
		"sun_pitch_deg": -52.0,
		"sun_yaw_deg": -28.0,
		"amb_color": Color(0.24, 0.28, 0.40),
		"amb_energy": 0.38,
		"fog_color": Color(0.08, 0.10, 0.17),
		"fog_density": 0.0044,
		"night": true,
		"lamps_on": true,
		"rain": false,
	},
	"rain": {
		"label": "RAIN",
		"sky_top": Color(0.18, 0.23, 0.30),
		"sky_horizon": Color(0.48, 0.54, 0.58),
		"ground_bottom": Color(0.14, 0.17, 0.19),
		"ground_horizon": Color(0.38, 0.42, 0.46),
		"sun_color": Color(0.72, 0.78, 0.84),
		"sun_energy": 0.62,
		"sun_pitch_deg": -62.0,
		"sun_yaw_deg": 18.0,
		"amb_color": Color(0.46, 0.50, 0.56),
		"amb_energy": 0.58,
		"fog_color": Color(0.46, 0.51, 0.56),
		"fog_density": 0.0068,
		"night": false,
		"lamps_on": true,
		"rain": true,
	},
}

## 24-second cycle: red (0..9.5s), yellow (9.5..11.5s), green (11.5..24s)
static func get_signal_state(sig_idx: int, sim_time: float) -> String:
	var sg: Dictionary = SIGNALS[sig_idx]
	var cyc: float = fposmod(sim_time + float(sg["phase"]), 24.0)
	if cyc < 9.5:
		return "red"
	if cyc < 11.5:
		return "yellow"
	return "green"

## Smoothly interpolates Day -> Sunset -> Night -> Dawn from normalized day phase [0..1).
## 0.00 = midnight, 0.25 = 06:00 sunrise, 0.50 = 12:00 noon, 0.75 = 18:00 sunset.
static func sample_auto_env(day_phase: float) -> Dictionary:
	var p: float = fposmod(day_phase, 1.0)
	var day_p: Dictionary = ENV_PRESETS["day"]
	var set_p: Dictionary = ENV_PRESETS["sunset"]
	var ngt_p: Dictionary = ENV_PRESETS["night"]

	var a: Dictionary
	var b: Dictionary
	var t: float = 0.0

	if p < 0.20:
		a = ngt_p; b = ngt_p; t = 0.0
	elif p < 0.29:
		a = ngt_p; b = set_p; t = (p - 0.20) / 0.09
	elif p < 0.37:
		a = set_p; b = day_p; t = (p - 0.29) / 0.08
	elif p < 0.68:
		a = day_p; b = day_p; t = 0.0
	elif p < 0.77:
		a = day_p; b = set_p; t = (p - 0.68) / 0.09
	elif p < 0.85:
		a = set_p; b = ngt_p; t = (p - 0.77) / 0.08
	else:
		a = ngt_p; b = ngt_p; t = 0.0

	# Smooth sun arc across the sky
	var sun_elev: float = sin((p - 0.25) * TAU) # -1 midnight, +1 noon
	var pitch_deg: float = -clampf(sun_elev * 68.0 + 12.0, 12.0, 74.0)
	var yaw_deg: float = lerpf(-65.0, 65.0, p)

	var night_factor: float = clampf((0.20 - sun_elev) / 0.45, 0.0, 1.0)
	var lamps_on: bool = night_factor > 0.36
	var is_night: bool = night_factor > 0.56

	var total_mins: int = int(p * 1440.0) % 1440
	var hh: int = total_mins / 60
	var mm: int = total_mins % 60
	var clock_str: String = "%02d:%02d" % [hh, mm]

	return {
		"label": "AUTO %s" % clock_str,
		"clock": clock_str,
		"sky_top": (a["sky_top"] as Color).lerp(b["sky_top"] as Color, t),
		"sky_horizon": (a["sky_horizon"] as Color).lerp(b["sky_horizon"] as Color, t),
		"ground_bottom": (a["ground_bottom"] as Color).lerp(b["ground_bottom"] as Color, t),
		"ground_horizon": (a["ground_horizon"] as Color).lerp(b["ground_horizon"] as Color, t),
		"sun_color": (a["sun_color"] as Color).lerp(b["sun_color"] as Color, t),
		"sun_energy": lerpf(float(a["sun_energy"]), float(b["sun_energy"]), t),
		"sun_pitch_deg": pitch_deg,
		"sun_yaw_deg": yaw_deg,
		"amb_color": (a["amb_color"] as Color).lerp(b["amb_color"] as Color, t),
		"amb_energy": lerpf(float(a["amb_energy"]), float(b["amb_energy"]), t),
		"fog_color": (a["fog_color"] as Color).lerp(b["fog_color"] as Color, t),
		"fog_density": lerpf(float(a["fog_density"]), float(b["fog_density"]), t),
		"night": is_night,
		"lamps_on": lamps_on,
		"rain": false,
	}
