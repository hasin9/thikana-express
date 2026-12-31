extends RefCounted
class_name DhakaRoute

## REAL Cox's Bazar Highway Corridor extracted directly from user's `game` file!
## Continuous mesh chain: P1_Cox -> P2_Cox -> P3_Cox_Tunel -> P4_Cox -> P5_Cox -> P6_Cox -> P7_Cox
## Arc-length parameter `s`: 0.0m = P1 Highway Start, 7506.1m = P7 Cox's Bazar Terminal Roundabout!

const ROUTE_NAME: String = "Cox's Bazar P1 -> P7"
const ROAD_HALF: float = 16.5
const MEDIAN_HALF: float = 1.4
const CURB_X: float = -16.2
const ROUTE_START_S: float = 0.0
const ROUTE_END_S: float = 7506.1
const ROAD_MIN_S: float = 0.0
const ROAD_MAX_S: float = 7506.1

# Keep-left Bangladesh driving along the real divided Cox's Bazar highway
const PLAYER_LANES: Array[float] = [-10.8, -7.2, -3.8]
const ONCOMING_LANES: Array[float] = [3.8, 7.2, 10.8]

const SPLINE_PTS: Array[Vector2] = [
	Vector2(-1.73, -5.92),
	Vector2(-33.11, -115.07),
	Vector2(-70.54, -232.81),
	Vector2(-51.43, -366.44),
	Vector2(-57.97, -484.71),
	Vector2(-71.13, -597.91),
	Vector2(-96.42, -720.25),
	Vector2(-115.03, -846.01),
	Vector2(-172.57, -972.04),
	Vector2(-206.14, -1071.28),
	Vector2(-206.37, -1189.57),
	Vector2(-211.93, -1310.45),
	Vector2(-217.74, -1428.01),
	Vector2(-226.69, -1565.65),
	Vector2(-245.36, -1678.59),
	Vector2(-263.88, -1791.09),
	Vector2(-275.18, -1904.52),
	Vector2(-291.68, -2152.38),
	Vector2(-357.94, -2367.41),
	Vector2(-421.61, -2425.89),
	Vector2(-480.58, -2458.98),
	Vector2(-557.11, -2492.29),
	Vector2(-668.52, -2547.82),
	Vector2(-761.76, -2617.63),
	Vector2(-898.40, -2649.36),
	Vector2(-1025.64, -2619.56),
	Vector2(-1138.48, -2568.99),
	Vector2(-1258.09, -2511.59),
	Vector2(-1377.32, -2477.68),
	Vector2(-1500.60, -2444.50),
	Vector2(-1646.69, -2418.37),
	Vector2(-1810.05, -2386.38),
	Vector2(-1824.24, -2202.71),
	Vector2(-1817.32, -2020.41),
	Vector2(-1808.83, -1915.03),
	Vector2(-1881.27, -1730.37),
	Vector2(-2051.91, -1746.78),
	Vector2(-2140.99, -1744.44),
	Vector2(-2232.99, -1722.00),
	Vector2(-2334.00, -1719.26),
	Vector2(-2434.66, -1812.04),
	Vector2(-2534.62, -2041.24),
	Vector2(-2564.56, -2244.49),
	Vector2(-2578.52, -2353.34),
	Vector2(-2624.18, -2486.13),
	Vector2(-2721.18, -2653.41),
	Vector2(-2812.40, -2757.24),
	Vector2(-2924.41, -2783.98),
	Vector2(-3022.20, -2775.35),
	Vector2(-3123.70, -2750.29),
	Vector2(-3226.75, -2721.37),
	Vector2(-3299.92, -2711.02),
	Vector2(-3402.73, -2697.51),
	Vector2(-3519.77, -2689.16),
	Vector2(-3653.66, -2699.73),
	Vector2(-3710.23, -2734.93),
	Vector2(-3827.47, -2663.34),
	Vector2(-3943.40, -2647.45),
	Vector2(-3982.56, -2621.83)
]

const SPLINE_Y: Array[float] = [
	0.00,
	0.00,
	0.00,
	0.00,
	0.00,
	0.00,
	0.00,
	0.00,
	0.00,
	0.56,
	0.00,
	0.00,
	0.00,
	0.00,
	0.00,
	0.00,
	0.00,
	0.83,
	0.83,
	0.83,
	0.83,
	0.83,
	0.83,
	0.83,
	0.83,
	0.83,
	0.83,
	0.83,
	0.83,
	-0.14,
	-1.47,
	-2.39,
	-2.39,
	-2.39,
	-2.04,
	-2.66,
	-2.39,
	-2.39,
	-2.39,
	-2.39,
	-2.39,
	-2.39,
	-2.39,
	-2.39,
	-2.39,
	-2.39,
	-2.39,
	-2.39,
	-2.39,
	-2.39,
	-2.39,
	-2.39,
	-2.39,
	-2.39,
	-2.66,
	-2.39,
	-2.39,
	-2.39,
	-2.39
]

const SPLINE_S: Array[float] = [
	0.00,
	113.57,
	237.12,
	372.11,
	490.56,
	604.52,
	729.45,
	856.58,
	995.12,
	1099.88,
	1218.17,
	1339.18,
	1456.88,
	1594.81,
	1709.28,
	1823.29,
	1937.28,
	2185.69,
	2410.70,
	2497.15,
	2564.77,
	2648.23,
	2772.71,
	2889.19,
	3029.47,
	3160.15,
	3283.80,
	3416.47,
	3540.43,
	3668.10,
	3816.51,
	3982.97,
	4167.19,
	4349.62,
	4455.34,
	4653.70,
	4825.13,
	4914.24,
	5008.94,
	5109.99,
	5246.89,
	5496.94,
	5702.38,
	5812.12,
	5952.54,
	6145.91,
	6284.12,
	6399.28,
	6497.45,
	6602.00,
	6709.03,
	6782.93,
	6886.62,
	7003.96,
	7138.27,
	7204.90,
	7342.27,
	7459.28,
	7506.08
]

# Authentic highway stops along P1_Cox -> P7_Cox
const STOPS: Array = [
	{"name": "P1 Highway Start",  "s":   24.0, "pax_wait":  0, "jam": 0.30},
	{"name": "Chakaria Bazar",    "s":  760.0, "pax_wait":  8, "jam": 0.56},
	{"name": "Police Toll Gate",  "s": 1340.0, "pax_wait":  6, "jam": 0.64},
	{"name": "Tunnel East Gate",  "s": 2180.0, "pax_wait":  7, "jam": 0.44},
	{"name": "Ramu Junction",     "s": 3180.0, "pax_wait":  9, "jam": 0.58},
	{"name": "Cox Toll Plaza",    "s": 3740.0, "pax_wait":  8, "jam": 0.72},
	{"name": "P4 Roundabout",     "s": 4420.0, "pax_wait":  9, "jam": 0.78},
	{"name": "Marine Drive Turn", "s": 5480.0, "pax_wait":  7, "jam": 0.48},
	{"name": "Kalatoli More",     "s": 6420.0, "pax_wait": 10, "jam": 0.66},
	{"name": "Cox's Bazar P7",    "s": 7466.1, "pax_wait": 12, "jam": 0.75}
]

const SIGNALS: Array = [
	{"name": "P1 Junction",        "s":  540.0, "phase":  2.0, "red_s": 11.0, "cyc_s": 26.0},
	{"name": "Toll Checkpost",     "s": 1280.0, "phase":  8.0, "red_s": 10.0, "cyc_s": 24.0},
	{"name": "Tunnel Approach",    "s": 2080.0, "phase": 14.0, "red_s": 12.0, "cyc_s": 26.0},
	{"name": "P4 Entry Signal",    "s": 3920.0, "phase":  4.0, "red_s": 13.0, "cyc_s": 27.0},
	{"name": "P4 Roundabout Exit", "s": 4580.0, "phase": 10.0, "red_s": 12.0, "cyc_s": 26.0},
	{"name": "P6 Highway Signal",  "s": 5820.0, "phase":  6.0, "red_s": 10.0, "cyc_s": 25.0},
	{"name": "Cox Final Signal",   "s": 7286.1, "phase": 12.0, "red_s": 12.0, "cyc_s": 26.0},
]

const ENV_ORDER: Array[String] = ["auto", "day", "sunset", "night", "rain"]
const AUTO_CYCLE_SECONDS: float = 1080.0

const ENV_PRESETS: Dictionary = {
	"auto": {"label": "AUTO", "sky_top": Color(0.14, 0.44, 0.80), "sky_horizon": Color(0.68, 0.80, 0.88), "ground_bottom": Color(0.16, 0.24, 0.14), "ground_horizon": Color(0.46, 0.54, 0.52), "sun_color": Color(1.0, 0.94, 0.82), "sun_energy": 1.15, "sun_pitch_deg": -44.0, "sun_yaw_deg": 38.0, "amb_color": Color(0.60, 0.72, 0.84), "amb_energy": 0.36, "fog_color": Color(0.68, 0.78, 0.84), "fog_density": 0.0014, "night": false, "lamps_on": false, "rain": false},
	"day": {"label": "DAY", "sky_top": Color(0.14, 0.44, 0.80), "sky_horizon": Color(0.68, 0.80, 0.88), "ground_bottom": Color(0.16, 0.24, 0.14), "ground_horizon": Color(0.46, 0.54, 0.52), "sun_color": Color(1.0, 0.94, 0.82), "sun_energy": 1.15, "sun_pitch_deg": -44.0, "sun_yaw_deg": 38.0, "amb_color": Color(0.60, 0.72, 0.84), "amb_energy": 0.36, "fog_color": Color(0.68, 0.78, 0.84), "fog_density": 0.0014, "night": false, "lamps_on": false, "rain": false},
	"sunset": {"label": "SUNSET", "sky_top": Color(0.14, 0.18, 0.42), "sky_horizon": Color(0.95, 0.52, 0.28), "ground_bottom": Color(0.16, 0.11, 0.11), "ground_horizon": Color(0.68, 0.42, 0.30), "sun_color": Color(1.0, 0.58, 0.30), "sun_energy": 0.92, "sun_pitch_deg": -15.0, "sun_yaw_deg": -42.0, "amb_color": Color(0.56, 0.38, 0.42), "amb_energy": 0.36, "fog_color": Color(0.76, 0.48, 0.36), "fog_density": 0.0024, "night": false, "lamps_on": true, "rain": false},
	"night": {"label": "NIGHT", "sky_top": Color(0.02, 0.04, 0.11), "sky_horizon": Color(0.10, 0.13, 0.22), "ground_bottom": Color(0.03, 0.04, 0.07), "ground_horizon": Color(0.08, 0.10, 0.16), "sun_color": Color(0.42, 0.54, 0.80), "sun_energy": 0.34, "sun_pitch_deg": -52.0, "sun_yaw_deg": -28.0, "amb_color": Color(0.22, 0.26, 0.38), "amb_energy": 0.32, "fog_color": Color(0.08, 0.10, 0.17), "fog_density": 0.0034, "night": true, "lamps_on": true, "rain": false},
	"rain": {"label": "RAIN", "sky_top": Color(0.16, 0.21, 0.28), "sky_horizon": Color(0.44, 0.50, 0.54), "ground_bottom": Color(0.13, 0.16, 0.18), "ground_horizon": Color(0.34, 0.38, 0.42), "sun_color": Color(0.70, 0.76, 0.82), "sun_energy": 0.58, "sun_pitch_deg": -62.0, "sun_yaw_deg": 18.0, "amb_color": Color(0.44, 0.48, 0.54), "amb_energy": 0.46, "fog_color": Color(0.44, 0.49, 0.54), "fog_density": 0.0048, "night": false, "lamps_on": true, "rain": true},
}

static func sample(s: float) -> Dictionary:
	var n: int = SPLINE_S.size()
	var sc: float = clampf(s, SPLINE_S[0], SPLINE_S[n - 1])
	var lo: int = 0
	var hi: int = n - 2
	while lo < hi:
		var mid: int = (lo + hi + 1) >> 1
		if SPLINE_S[mid] <= sc:
			lo = mid
		else:
			hi = mid - 1
	var seg: float = maxf(0.001, SPLINE_S[lo + 1] - SPLINE_S[lo])
	var t: float = clampf((sc - SPLINE_S[lo]) / seg, 0.0, 1.0)
	var p0: Vector2 = SPLINE_PTS[lo]
	var p1: Vector2 = SPLINE_PTS[lo + 1]
	var p: Vector2 = p0.lerp(p1, t)
	var py: float = lerpf(SPLINE_Y[lo], SPLINE_Y[lo + 1], t)
	var d2: Vector2 = (p1 - p0).normalized()
	if lo > 0 and t < 0.35:
		var dp: Vector2 = (p0 - SPLINE_PTS[lo - 1]).normalized()
		d2 = dp.lerp(d2, (t + 0.35) / 0.70).normalized()
	elif lo < n - 2 and t > 0.65:
		var dn: Vector2 = (SPLINE_PTS[lo + 2] - p1).normalized()
		d2 = d2.lerp(dn, (t - 0.65) / 0.70).normalized()
	var fwd := Vector3(d2.x, 0.0, d2.y)
	var right := Vector3(-d2.y, 0.0, d2.x)
	var yaw: float = atan2(-fwd.x, -fwd.z)
	return {"pos": Vector3(p.x, py, p.y), "fwd": fwd, "right": right, "yaw": yaw}

static func world_to_spline(wp: Vector3) -> Dictionary:
	var best_d2: float = 1e18
	var best_s: float = 0.0
	var best_lat: float = 0.0
	var px: float = wp.x
	var pz: float = wp.z
	var n: int = SPLINE_PTS.size() - 1
	for i in range(n):
		var a: Vector2 = SPLINE_PTS[i]
		var b: Vector2 = SPLINE_PTS[i + 1]
		var abx: float = b.x - a.x
		var abz: float = b.y - a.y
		var ab2: float = maxf(0.001, abx * abx + abz * abz)
		var t: float = clampf(((px - a.x) * abx + (pz - a.y) * abz) / ab2, 0.0, 1.0)
		var cx: float = a.x + abx * t
		var cz: float = a.y + abz * t
		var dx: float = px - cx
		var dz: float = pz - cz
		var d2: float = dx * dx + dz * dz
		if d2 < best_d2:
			best_d2 = d2
			best_s = SPLINE_S[i] + (SPLINE_S[i + 1] - SPLINE_S[i]) * t
			var inv_l: float = 1.0 / sqrt(ab2)
			best_lat = (-abz * dx + abx * dz) * inv_l
	return {"s": best_s, "lat": best_lat, "dist": sqrt(best_d2)}

static func get_signal_state(sig_idx: int, sim_time: float) -> String:
	var sg: Dictionary = SIGNALS[sig_idx]
	var cyc_len: float = float(sg.get("cyc_s", 26.0))
	var red_len: float = float(sg.get("red_s", 12.0))
	var cyc: float = fposmod(sim_time + float(sg["phase"]), cyc_len)
	if cyc < red_len:
		return "red"
	if cyc < red_len + 2.0:
		return "yellow"
	return "green"

static func get_jam_at_s(s: float) -> Dictionary:
	var best_level: float = 0.25
	var best_name: String = "Cox's Bazar Hwy"
	for i in range(STOPS.size()):
		var st: Dictionary = STOPS[i]
		var dist: float = absf(s - float(st["s"]))
		var w: float = clampf(1.0 - dist / 240.0, 0.0, 1.0)
		var lv: float = lerpf(0.24, float(st["jam"]), w * w)
		if lv > best_level:
			best_level = lv
			best_name = String(st["name"])
	var label: String
	var col: Color
	if best_level >= 0.84:
		label = "EXTREME JAM"; col = Color(0.95, 0.18, 0.16)
	elif best_level >= 0.66:
		label = "HEAVY JAM"; col = Color(0.96, 0.42, 0.14)
	elif best_level >= 0.46:
		label = "MODERATE"; col = Color(0.98, 0.78, 0.16)
	else:
		label = "SMOOTH"; col = Color(0.18, 0.88, 0.50)
	return {"level": best_level, "label": label, "color": col, "zone": best_name}

static func sample_auto_env(day_phase: float) -> Dictionary:
	var p: float = fposmod(day_phase, 1.0)
	var day_p: Dictionary = ENV_PRESETS["day"]
	var set_p: Dictionary = ENV_PRESETS["sunset"]
	var ngt_p: Dictionary = ENV_PRESETS["night"]
	var a: Dictionary
	var b: Dictionary
	var t: float = 0.0
	if p < 0.20: a = ngt_p; b = ngt_p; t = 0.0
	elif p < 0.29: a = ngt_p; b = set_p; t = (p - 0.20) / 0.09
	elif p < 0.37: a = set_p; b = day_p; t = (p - 0.29) / 0.08
	elif p < 0.68: a = day_p; b = day_p; t = 0.0
	elif p < 0.77: a = day_p; b = set_p; t = (p - 0.68) / 0.09
	elif p < 0.85: a = set_p; b = ngt_p; t = (p - 0.77) / 0.08
	else: a = ngt_p; b = ngt_p; t = 0.0
	var sun_elev: float = sin((p - 0.25) * TAU)
	var pitch_deg: float = -clampf(sun_elev * 68.0 + 12.0, 12.0, 74.0)
	var yaw_deg: float = lerpf(-65.0, 65.0, p)
	var night_factor: float = clampf((0.20 - sun_elev) / 0.45, 0.0, 1.0)
	var total_mins: int = int(p * 1440.0) % 1440
	var clock_str: String = "%02d:%02d" % [total_mins / 60, total_mins % 60]
	return {
		"label": "AUTO %s" % clock_str,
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
		"night": night_factor > 0.56,
		"lamps_on": night_factor > 0.36,
		"rain": false,
	}
