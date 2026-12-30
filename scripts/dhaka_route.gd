extends RefCounted
class_name DhakaRoute

## Real-world inspired Azimpur -> Mirpur 10 Dhaka Bus Corridor (derived from OpenStreetMap).
## Route spine: Azimpur -> New Market -> Science Lab -> Kalabagan -> Farmgate
##              -> Bijoy Sarani -> Agargaon -> Shewrapara -> Kazipara -> Mirpur 10 Roundabout
## Includes authentic per-zone Dhaka traffic jam density & real signal timings.

const ROAD_HALF: float = 13.5        # Total asphalt width: 27m (6 lanes)
const MEDIAN_HALF: float = 1.25      # Median island & MRT Line-6 piers at X = 0
const CURB_X: float = -13.6
const ROUTE_START_Z: float = 0.0
const ROUTE_END_Z: float = -4020.0   # Mirpur 10 Golchattar finale (~4.0 km condensed drive)
const ROAD_MIN_Z: float = -4180.0
const ROAD_MAX_Z: float = 140.0

# Authentic Dhaka MRT Line-6 elevated viaduct starts at Farmgate -> Mirpur 10!
# (Mirpur Road from Azimpur to Kalabagan stays open-sky just like real Dhaka!)
const MRT_START_Z: float = -1700.0
const MRT_END_Z: float = -4180.0

# Keep-left Bangladesh driving: player drives toward -Z on X < 0
const PLAYER_LANES: Array[float] = [-10.6, -7.0, -3.5] # Curb/rickshaw, Mid/bus, Fast
const ONCOMING_LANES: Array[float] = [3.6, 7.2, 10.6]  # Fast, Mid/bus, Curb/rickshaw

# 10 real Azimpur -> Mirpur 10 stops with real-world Dhaka jam levels (0.0 smooth .. 1.0 extreme!)
const STOPS: Array = [
	{"name": "Azimpur",      "z":     0.0, "pax_wait": 0,  "jam": 0.45},
	{"name": "New Market",   "z":  -460.0, "pax_wait": 9,  "jam": 0.86}, # Very heavy market jam!
	{"name": "Science Lab",  "z":  -890.0, "pax_wait": 8,  "jam": 0.84}, # Heavy crossing jam!
	{"name": "Kalabagan",    "z": -1340.0, "pax_wait": 6,  "jam": 0.62},
	{"name": "Farmgate",     "z": -1840.0, "pax_wait": 11, "jam": 0.96}, # Extreme Dhaka hub jam!
	{"name": "Bijoy Sarani", "z": -2280.0, "pax_wait": 6,  "jam": 0.68},
	{"name": "Agargaon",     "z": -2740.0, "pax_wait": 8,  "jam": 0.28}, # Wide smooth stretch!
	{"name": "Shewrapara",   "z": -3160.0, "pax_wait": 7,  "jam": 0.56},
	{"name": "Kazipara",     "z": -3560.0, "pax_wait": 8,  "jam": 0.80}, # Congested metro zone!
	{"name": "Mirpur 10",    "z": -4020.0, "pax_wait": 12, "jam": 0.90}, # Golchattar finale jam!
]

# 8 real traffic intersections with realistic red-light duration (longer red at heavy jams!)
const SIGNALS: Array = [
	{"name": "New Market Crossing", "z":  -410.0, "phase":  2.0, "red_s": 13.0, "cyc_s": 25.0},
	{"name": "Science Lab More",    "z":  -835.0, "phase":  9.0, "red_s": 14.0, "cyc_s": 26.0},
	{"name": "Kalabagan Signal",    "z": -1285.0, "phase": 15.0, "red_s": 10.0, "cyc_s": 24.0},
	{"name": "Farmgate Crossing",   "z": -1775.0, "phase":  4.0, "red_s": 16.0, "cyc_s": 28.0},
	{"name": "Bijoy Sarani More",   "z": -2225.0, "phase": 11.0, "red_s": 12.0, "cyc_s": 25.0},
	{"name": "Agargaon Crossing",   "z": -2690.0, "phase":  6.0, "red_s":  8.0, "cyc_s": 24.0},
	{"name": "Kazipara Signal",     "z": -3505.0, "phase": 14.0, "red_s": 13.0, "cyc_s": 26.0},
	{"name": "Mirpur 10 Signal",    "z": -3945.0, "phase":  1.0, "red_s": 15.0, "cyc_s": 28.0},
]

# Real MRT Line-6 Elevated Station locations along the route
const MRT_STATIONS: Array = [
	{"name": "FARMGATE",   "z": -1865.0},
	{"name": "AGARGAON",   "z": -2745.0},
	{"name": "SHEWRAPARA", "z": -3165.0},
	{"name": "KAZIPARA",   "z": -3565.0},
	{"name": "MIRPUR 10",  "z": -3995.0},
]

# Real curved steel-truss foot overbridges
const OVERBRIDGES: Array = [
	{"name": "New Market",   "z":  -510.0},
	{"name": "Science Lab",  "z":  -910.0},
	{"name": "Kalabagan",    "z": -1365.0},
	{"name": "Bijoy Sarani", "z": -2315.0},
]

const SHOP_SIGNS: Array = [
	{"bg": Color(0.72, 0.11, 0.11), "fg": Color(1.0, 0.94, 0.54), "txt": "BISMILLAH BIRIYANI"},
	{"bg": Color(0.02, 0.47, 0.34), "fg": Color(1.0, 1.0, 1.0),  "txt": "JANATA PHARMACY"},
	{"bg": Color(0.11, 0.31, 0.85), "fg": Color(0.99, 0.88, 0.28),"txt": "PADMA ELECTRONICS"},
	{"bg": Color(0.49, 0.18, 0.07), "fg": Color(1.0, 0.95, 0.78), "txt": "MA-BABA TEA STALL"},
	{"bg": Color(0.06, 0.46, 0.43), "fg": Color(1.0, 1.0, 1.0),  "txt": "DHAKA BOOK HOUSE"},
	{"bg": Color(0.75, 0.09, 0.36), "fg": Color(1.0, 1.0, 1.0),  "txt": "NEW MARKET FASHION"},
	{"bg": Color(0.14, 0.22, 0.44), "fg": Color(0.98, 0.86, 0.32),"txt": "SCIENCE LAB CLINIC"},
	{"bg": Color(0.04, 0.40, 0.28), "fg": Color(1.0, 1.0, 1.0),  "txt": "FARMGATE SUPER MART"},
]

const BILLBOARDS: Array = [
	{"bg": Color(0.02, 0.37, 0.27), "fg": Color(0.98, 0.80, 0.08), "t1": "DHAKA METRO RAIL", "t2": "MRT LINE-6"},
	{"bg": Color(0.12, 0.23, 0.54), "fg": Color(1.0, 1.0, 1.0),    "t1": "AZIMPUR - MIRPUR 10", "t2": "THIKANA EXPRESS"},
	{"bg": Color(0.56, 0.12, 0.12), "fg": Color(1.0, 0.94, 0.62),  "t1": "DRIVE SAFE DHAKA", "t2": "OBEY TRAFFIC SIGNALS"},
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
		"fog_density": 0.0024,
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
		"fog_density": 0.0024,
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
		"fog_density": 0.0034,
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
		"fog_density": 0.0040,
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
		"fog_density": 0.0062,
		"night": false,
		"lamps_on": true,
		"rain": true,
	},
}

## Authentic per-intersection traffic signal cycle (longer red lights at jam hubs!)
static func get_signal_state(sig_idx: int, sim_time: float) -> String:
	var sg: Dictionary = SIGNALS[sig_idx]
	var cyc_len: float = float(sg.get("cyc_s", 24.0))
	var red_len: float = float(sg.get("red_s", 10.0))
	var cyc: float = fposmod(sim_time + float(sg["phase"]), cyc_len)
	if cyc < red_len:
		return "red"
	if cyc < red_len + 2.0:
		return "yellow"
	return "green"

## Returns real-world Dhaka traffic jam intensity [0.0..1.0], label & Google Maps traffic color at world Z!
static func get_jam_at(z: float) -> Dictionary:
	var best_level: float = 0.35
	var best_name: String = "Dhaka Road"
	for i in range(STOPS.size()):
		var st: Dictionary = STOPS[i]
		var dist: float = absf(z - float(st["z"]))
		if i == 0:
			var w0: float = clampf(1.0 - dist / 240.0, 0.0, 1.0)
			var lv0: float = lerpf(0.35, float(st["jam"]), w0)
			if lv0 > best_level:
				best_level = lv0
				best_name = String(st["name"])
		else:
			var w: float = clampf(1.0 - dist / 210.0, 0.0, 1.0)
			var lv: float = lerpf(0.30, float(st["jam"]), w * w)
			if lv > best_level:
				best_level = lv
				best_name = String(st["name"])
	var label: String
	var col: Color
	if best_level >= 0.85:
		label = "EXTREME JAM"
		col = Color(0.95, 0.18, 0.16)
	elif best_level >= 0.68:
		label = "HEAVY JAM"
		col = Color(0.96, 0.42, 0.14)
	elif best_level >= 0.46:
		label = "MODERATE"
		col = Color(0.98, 0.78, 0.16)
	else:
		label = "SMOOTH"
		col = Color(0.18, 0.88, 0.50)
	return {"level": best_level, "label": label, "color": col, "zone": best_name}

## Smoothly interpolates Day -> Sunset -> Night -> Dawn from normalized day phase [0..1).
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

	var sun_elev: float = sin((p - 0.25) * TAU)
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
