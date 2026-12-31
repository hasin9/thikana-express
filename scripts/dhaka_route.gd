extends RefCounted
class_name DhakaRoute

## REAL OpenStreetMap curving Azimpur -> Mirpur 10 Dhaka Corridor!
## Follows Mirpur Road (left/right bends) -> Science Lab -> Kalabagan -> Asad Gate
## -> Khamarbari -> Farmgate curve -> Bijoy Sarani -> Begum Rokeya Sarani -> Mirpur 10.
## Arc-length parameter `s`: 0.0m = Azimpur Start, 4015.6m = Mirpur 10 Roundabout!

const ROAD_HALF: float = 13.5        # Total asphalt width: 27m (6 lanes)
const MEDIAN_HALF: float = 1.25      # Median island & MRT Line-6 piers at lateral = 0
const CURB_X: float = -13.6
const ROUTE_START_S: float = 0.0
const ROUTE_END_S: float = 4015.6
const ROAD_MIN_S: float = -45.0
const ROAD_MAX_S: float = 4015.6

# Authentic MRT Line-6 elevated viaduct starts at Farmgate (s=1720m) -> Mirpur 10!
const MRT_START_S: float = 1720.0
const MRT_END_S: float = 4015.6

# Keep-left Bangladesh driving (negative lateral offset = left side along forward tangent!)
const PLAYER_LANES: Array[float] = [-10.6, -7.0, -3.5]
const ONCOMING_LANES: Array[float] = [3.6, 7.2, 10.6]

const SPLINE_PTS: Array[Vector2] = [
	Vector2(0.00, 50.00),
	Vector2(0.00, 0.00),
	Vector2(-0.00, -42.00),
	Vector2(-0.93, -83.99),
	Vector2(-5.84, -125.65),
	Vector2(-18.40, -165.69),
	Vector2(-25.01, -206.99),
	Vector2(-20.98, -248.73),
	Vector2(-11.96, -289.74),
	Vector2(-0.98, -330.28),
	Vector2(10.60, -370.65),
	Vector2(21.88, -411.11),
	Vector2(32.09, -451.84),
	Vector2(40.69, -492.95),
	Vector2(47.35, -534.42),
	Vector2(52.37, -576.11),
	Vector2(56.31, -617.93),
	Vector2(59.73, -659.79),
	Vector2(63.06, -701.66),
	Vector2(66.38, -743.52),
	Vector2(69.60, -785.40),
	Vector2(72.66, -827.29),
	Vector2(75.50, -869.19),
	Vector2(78.08, -911.11),
	Vector2(80.26, -953.06),
	Vector2(81.80, -995.03),
	Vector2(82.52, -1037.02),
	Vector2(82.62, -1079.02),
	Vector2(82.85, -1121.02),
	Vector2(84.16, -1163.00),
	Vector2(87.07, -1204.89),
	Vector2(91.07, -1246.70),
	Vector2(97.40, -1288.20),
	Vector2(111.98, -1327.40),
	Vector2(139.98, -1358.30),
	Vector2(176.58, -1378.68),
	Vector2(216.20, -1392.53),
	Vector2(256.91, -1402.80),
	Vector2(298.13, -1410.85),
	Vector2(339.68, -1416.94),
	Vector2(381.55, -1419.99),
	Vector2(423.51, -1418.83),
	Vector2(465.33, -1414.96),
	Vector2(507.25, -1413.00),
	Vector2(546.60, -1425.27),
	Vector2(563.87, -1462.32),
	Vector2(563.08, -1504.24),
	Vector2(557.90, -1545.92),
	Vector2(552.83, -1587.61),
	Vector2(549.52, -1629.47),
	Vector2(548.08, -1671.44),
	Vector2(547.60, -1713.44),
	Vector2(547.52, -1755.44),
	Vector2(547.60, -1797.44),
	Vector2(547.75, -1839.44),
	Vector2(547.90, -1881.44),
	Vector2(548.03, -1923.44),
	Vector2(548.12, -1965.44),
	Vector2(548.18, -2007.44),
	Vector2(548.26, -2049.44),
	Vector2(548.43, -2091.44),
	Vector2(548.76, -2133.44),
	Vector2(549.30, -2175.43),
	Vector2(550.07, -2217.43),
	Vector2(551.07, -2259.42),
	Vector2(552.27, -2301.40),
	Vector2(553.71, -2343.37),
	Vector2(555.51, -2385.33),
	Vector2(557.76, -2427.27),
	Vector2(560.73, -2469.17),
	Vector2(564.67, -2510.98),
	Vector2(569.91, -2552.65),
	Vector2(576.30, -2594.16),
	Vector2(582.81, -2635.65),
	Vector2(588.44, -2677.27),
	Vector2(592.95, -2719.03),
	Vector2(596.42, -2760.88),
	Vector2(599.14, -2802.80),
	Vector2(601.38, -2844.74),
	Vector2(603.37, -2886.69),
	Vector2(605.27, -2928.65),
	Vector2(607.22, -2970.60),
	Vector2(609.40, -3012.54),
	Vector2(611.90, -3054.47),
	Vector2(614.86, -3096.36),
	Vector2(618.43, -3138.21),
	Vector2(622.58, -3180.00),
	Vector2(627.47, -3221.72),
	Vector2(632.90, -3263.37),
	Vector2(638.83, -3304.94),
	Vector2(645.19, -3346.46),
	Vector2(651.83, -3387.93),
	Vector2(658.72, -3429.36),
	Vector2(665.80, -3470.76),
	Vector2(672.98, -3512.14),
	Vector2(680.23, -3553.51),
	Vector2(687.49, -3594.88),
	Vector2(692.44, -3623.19)
]

const SPLINE_S: Array[float] = [
	-50.00,
	0.00,
	42.00,
	84.00,
	125.94,
	167.92,
	209.74,
	251.67,
	293.66,
	335.66,
	377.66,
	419.66,
	461.66,
	503.65,
	545.65,
	587.65,
	629.65,
	671.65,
	713.65,
	755.65,
	797.65,
	839.65,
	881.65,
	923.65,
	965.65,
	1007.65,
	1049.65,
	1091.65,
	1133.65,
	1175.64,
	1217.64,
	1259.64,
	1301.62,
	1343.44,
	1385.15,
	1427.04,
	1469.00,
	1511.00,
	1552.99,
	1594.99,
	1636.97,
	1678.95,
	1720.94,
	1762.91,
	1804.13,
	1845.01,
	1886.93,
	1928.93,
	1970.93,
	2012.92,
	2054.92,
	2096.92,
	2138.92,
	2180.92,
	2222.92,
	2264.92,
	2306.92,
	2348.92,
	2390.92,
	2432.92,
	2474.92,
	2516.92,
	2558.92,
	2600.92,
	2642.92,
	2684.92,
	2726.92,
	2768.92,
	2810.92,
	2852.92,
	2894.92,
	2936.91,
	2978.91,
	3020.91,
	3062.91,
	3104.91,
	3146.91,
	3188.91,
	3230.91,
	3272.91,
	3314.91,
	3356.91,
	3398.91,
	3440.91,
	3482.91,
	3524.91,
	3566.91,
	3608.91,
	3650.91,
	3692.90,
	3734.90,
	3776.90,
	3818.90,
	3860.90,
	3902.90,
	3944.90,
	3986.90,
	4015.64
]

# 11 real Azimpur -> Mirpur 10 stops with real-world jam intensity (0.0 smooth .. 1.0 extreme)
const STOPS: Array = [
	{"name": "Azimpur", "s": 0.0, "pax_wait": 0, "jam": 0.42},
	{"name": "New Market", "s": 209.7, "pax_wait": 9, "jam": 0.85},
	{"name": "Science Lab", "s": 503.7, "pax_wait": 8, "jam": 0.82},
	{"name": "Kalabagan", "s": 1007.6, "pax_wait": 6, "jam": 0.62},
	{"name": "Asad Gate", "s": 1385.1, "pax_wait": 7, "jam": 0.72},
	{"name": "Farmgate", "s": 1804.1, "pax_wait": 11, "jam": 0.96},
	{"name": "Bijoy Sarani", "s": 2012.9, "pax_wait": 7, "jam": 0.72},
	{"name": "Agargaon", "s": 2600.9, "pax_wait": 8, "jam": 0.28},
	{"name": "Shewrapara", "s": 3104.9, "pax_wait": 7, "jam": 0.56},
	{"name": "Kazipara", "s": 3566.9, "pax_wait": 8, "jam": 0.8},
	{"name": "Mirpur 10", "s": 4015.6, "pax_wait": 12, "jam": 0.9}
]

# 8 real traffic intersections along the curve
const SIGNALS: Array = [
	{"name": "New Market Crossing", "s":  172.0, "phase":  2.0, "red_s": 13.0, "cyc_s": 26.0},
	{"name": "Science Lab More",    "s":  462.0, "phase":  9.0, "red_s": 14.0, "cyc_s": 27.0},
	{"name": "Kalabagan Signal",    "s":  965.0, "phase": 15.0, "red_s": 10.0, "cyc_s": 25.0},
	{"name": "Asad Gate Signal",    "s": 1345.0, "phase":  4.0, "red_s": 12.0, "cyc_s": 25.0},
	{"name": "Farmgate Crossing",   "s": 1765.0, "phase": 11.0, "red_s": 16.0, "cyc_s": 29.0},
	{"name": "Bijoy Sarani More",   "s": 1978.0, "phase":  6.0, "red_s": 13.0, "cyc_s": 26.0},
	{"name": "Agargaon Crossing",   "s": 2560.0, "phase": 14.0, "red_s":  8.0, "cyc_s": 24.0},
	{"name": "Kazipara Signal",     "s": 3525.0, "phase":  1.0, "red_s": 13.0, "cyc_s": 26.0},
	{"name": "Mirpur 10 Signal",    "s": 3955.0, "phase":  7.0, "red_s": 15.0, "cyc_s": 28.0},
]

const MRT_STATIONS: Array = [
	{"name": "FARMGATE",   "s": 1820.0},
	{"name": "AGARGAON",   "s": 2610.0},
	{"name": "SHEWRAPARA", "s": 3110.0},
	{"name": "KAZIPARA",   "s": 3570.0},
	{"name": "MIRPUR 10",  "s": 3995.0},
]

const OVERBRIDGES: Array = [
	{"name": "New Market",   "s":  265.0},
	{"name": "Science Lab",  "s":  545.0},
	{"name": "Kalabagan",    "s": 1055.0},
	{"name": "Bijoy Sarani", "s": 2065.0},
]

const SHOP_SIGNS: Array = [
	{"bg": Color(0.72, 0.11, 0.11), "fg": Color(1.0, 0.94, 0.54), "txt": "BISMILLAH BIRIYANI"},
	{"bg": Color(0.02, 0.47, 0.34), "fg": Color(1.0, 1.0, 1.0),  "txt": "JANATA PHARMACY"},
	{"bg": Color(0.11, 0.31, 0.85), "fg": Color(0.99, 0.88, 0.28),"txt": "PADMA ELECTRONICS"},
	{"bg": Color(0.49, 0.18, 0.07), "fg": Color(1.0, 0.95, 0.78), "txt": "MA-BABA TEA STALL"},
	{"bg": Color(0.06, 0.46, 0.43), "fg": Color(1.0, 1.0, 1.0),  "txt": "DHAKA BOOK HOUSE"},
	{"bg": Color(0.75, 0.09, 0.36), "fg": Color(1.0, 1.0, 1.0),  "txt": "NEW MARKET FASHION"},
]

const ENV_ORDER: Array[String] = ["auto", "day", "sunset", "night", "rain"]
const AUTO_CYCLE_SECONDS: float = 1080.0 # Slow realistic 18-min 24h cycle!

const ENV_PRESETS: Dictionary = {
	"auto": {"label": "AUTO", "sky_top": Color(0.14, 0.42, 0.78), "sky_horizon": Color(0.68, 0.78, 0.86), "ground_bottom": Color(0.16, 0.22, 0.14), "ground_horizon": Color(0.46, 0.52, 0.50), "sun_color": Color(1.0, 0.93, 0.80), "sun_energy": 1.08, "sun_pitch_deg": -44.0, "sun_yaw_deg": 38.0, "amb_color": Color(0.60, 0.70, 0.84), "amb_energy": 0.34, "fog_color": Color(0.68, 0.76, 0.82), "fog_density": 0.0017, "night": false, "lamps_on": false, "rain": false},
	"day": {"label": "DAY", "sky_top": Color(0.14, 0.42, 0.78), "sky_horizon": Color(0.68, 0.78, 0.86), "ground_bottom": Color(0.16, 0.22, 0.14), "ground_horizon": Color(0.46, 0.52, 0.50), "sun_color": Color(1.0, 0.93, 0.80), "sun_energy": 1.08, "sun_pitch_deg": -44.0, "sun_yaw_deg": 38.0, "amb_color": Color(0.60, 0.70, 0.84), "amb_energy": 0.34, "fog_color": Color(0.68, 0.76, 0.82), "fog_density": 0.0017, "night": false, "lamps_on": false, "rain": false},
	"sunset": {"label": "SUNSET", "sky_top": Color(0.14, 0.18, 0.42), "sky_horizon": Color(0.95, 0.52, 0.28), "ground_bottom": Color(0.16, 0.11, 0.11), "ground_horizon": Color(0.68, 0.42, 0.30), "sun_color": Color(1.0, 0.58, 0.30), "sun_energy": 0.92, "sun_pitch_deg": -15.0, "sun_yaw_deg": -42.0, "amb_color": Color(0.56, 0.38, 0.42), "amb_energy": 0.36, "fog_color": Color(0.76, 0.48, 0.36), "fog_density": 0.0028, "night": false, "lamps_on": true, "rain": false},
	"night": {"label": "NIGHT", "sky_top": Color(0.02, 0.04, 0.11), "sky_horizon": Color(0.10, 0.13, 0.22), "ground_bottom": Color(0.03, 0.04, 0.07), "ground_horizon": Color(0.08, 0.10, 0.16), "sun_color": Color(0.42, 0.54, 0.80), "sun_energy": 0.34, "sun_pitch_deg": -52.0, "sun_yaw_deg": -28.0, "amb_color": Color(0.22, 0.26, 0.38), "amb_energy": 0.32, "fog_color": Color(0.08, 0.10, 0.17), "fog_density": 0.0036, "night": true, "lamps_on": true, "rain": false},
	"rain": {"label": "RAIN", "sky_top": Color(0.16, 0.21, 0.28), "sky_horizon": Color(0.44, 0.50, 0.54), "ground_bottom": Color(0.13, 0.16, 0.18), "ground_horizon": Color(0.34, 0.38, 0.42), "sun_color": Color(0.70, 0.76, 0.82), "sun_energy": 0.58, "sun_pitch_deg": -62.0, "sun_yaw_deg": 18.0, "amb_color": Color(0.44, 0.48, 0.54), "amb_energy": 0.46, "fog_color": Color(0.44, 0.49, 0.54), "fog_density": 0.0052, "night": false, "lamps_on": true, "rain": true},
}

## Samples real curving road frame at arc-length `s`:
## returns {pos: Vector3, fwd: Vector3, right: Vector3, yaw: float}
static func sample(s: float) -> Dictionary:
	var n: int = SPLINE_S.size()
	var sc: float = clampf(s, SPLINE_S[0], SPLINE_S[n - 1])
	# Binary search segment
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
	var d2: Vector2 = (p1 - p0).normalized()
	# Smooth tangent slightly across adjacent vertices for silky bus/traffic turns!
	if lo > 0 and t < 0.35:
		var dp: Vector2 = (p0 - SPLINE_PTS[lo - 1]).normalized()
		d2 = dp.lerp(d2, (t + 0.35) / 0.70).normalized()
	elif lo < n - 2 and t > 0.65:
		var dn: Vector2 = (SPLINE_PTS[lo + 2] - p1).normalized()
		d2 = d2.lerp(dn, (t - 0.65) / 0.70).normalized()
	var fwd := Vector3(d2.x, 0.0, d2.y)
	var right := Vector3(-d2.y, 0.0, d2.x) # +right points to right side of forward!
	var yaw: float = atan2(-fwd.x, -fwd.z)  # Godot Y-rotation where local -Z aligns with fwd!
	return {"pos": Vector3(p.x, 0.0, p.y), "fwd": fwd, "right": right, "yaw": yaw}

## World XZ -> nearest spline (s, lateral) coordinates (super fast hint-free lookup!)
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
			# right = (-abz, abx) / len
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
	var best_level: float = 0.32
	var best_name: String = "Dhaka Road"
	for i in range(STOPS.size()):
		var st: Dictionary = STOPS[i]
		var dist: float = absf(s - float(st["s"]))
		var w: float = clampf(1.0 - dist / 190.0, 0.0, 1.0)
		var lv: float = lerpf(0.28, float(st["jam"]), w * w)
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
