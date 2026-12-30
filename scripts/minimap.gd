extends Control
class_name MinimapWidget

## REAL OpenStreetMap Google Maps-style Live Dhaka Navigation Radar!
## Draws the TRUE curving Azimpur -> New Market -> Science Lab -> Kalabagan
## -> Asad Gate -> Farmgate -> Bijoy Sarani -> Agargaon -> Mirpur 10 route!
## Color-coded live traffic jams, moving traffic dots, signals & compass!

var bus_pos: Vector3 = Vector3(-7.0, 0.0, 0.0)
var bus_yaw: float = 0.0
var bus_s: float = 0.0
var bus_lat: float = -7.0
var sim_time: float = 0.0
var stop_boarded: Array[bool] = []
var next_stop_idx: int = 1
var next_stop_name: String = "New Market"
var next_stop_dist: int = 210
var traffic_points: Array = []

func update_bus(pos: Vector3, yaw: float) -> void:
	bus_pos = pos
	bus_yaw = yaw

func update_route_state(p_sim_time: float, boarded: Array[bool], nxt_idx: int, nxt_name: String = "", nxt_dist: int = 0, traffic_snap: Array = [], p_s: float = 0.0, p_lat: float = -7.0) -> void:
	sim_time = p_sim_time
	stop_boarded = boarded
	next_stop_idx = nxt_idx
	if nxt_name != "": next_stop_name = nxt_name
	next_stop_dist = nxt_dist
	traffic_points = traffic_snap
	bus_s = p_s
	bus_lat = p_lat
	queue_redraw() # Throttled cleanly at 10 Hz from GameManager!

func _world_to_map(wx: float, wz: float, center: Vector2, scale_px: float) -> Vector2:
	return center + Vector2((wx - bus_pos.x) * scale_px, (wz - bus_pos.z) * scale_px)

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(0, 0, w, h), Color(0.10, 0.13, 0.18, 0.94), true)

	var center := Vector2(w * 0.5, h * 0.66)
	var scale_px: float = 0.28 # Real North-Up Google Maps zoom (~500m visible!)

	# Draw intersecting left & right side streets at all 9 major crossings!
	for sg_r in DhakaRoute.SIGNALS:
		var fr_s: Dictionary = DhakaRoute.sample(float(sg_r["s"]))
		var sp_w: Vector3 = fr_s["pos"]
		var rt_w: Vector3 = fr_s["right"]
		var p_l: Vector2 = _world_to_map(sp_w.x - rt_w.x * 110.0, sp_w.z - rt_w.z * 110.0, center, scale_px)
		var p_r: Vector2 = _world_to_map(sp_w.x + rt_w.x * 110.0, sp_w.z + rt_w.z * 110.0, center, scale_px)
		if (p_l.y < -30.0 and p_r.y < -30.0) or (p_l.y > h + 30.0 and p_r.y > h + 30.0):
			continue
		draw_line(p_l, p_r, Color(0.24, 0.28, 0.34, 0.95), 6.0, true)

	# Draw REAL curving OpenStreetMap Dhaka avenue with live jam colors!
	var n: int = DhakaRoute.SPLINE_PTS.size() - 1
	for i in range(n):
		var a2: Vector2 = DhakaRoute.SPLINE_PTS[i]
		var b2: Vector2 = DhakaRoute.SPLINE_PTS[i + 1]
		var pa: Vector2 = _world_to_map(a2.x, a2.y, center, scale_px)
		var pb: Vector2 = _world_to_map(b2.x, b2.y, center, scale_px)
		if (pa.y < -30.0 and pb.y < -30.0) or (pa.y > h + 30.0 and pb.y > h + 30.0):
			continue
		var seg_s: float = DhakaRoute.SPLINE_S[i]
		var jam_c: Color = DhakaRoute.get_jam_at_s(seg_s)["color"]
		draw_line(pa, pb, Color(0.24, 0.28, 0.34, 1.0), 11.0, true)
		draw_line(pa, pb, jam_c, 4.2, true)

	# Traffic signal pins on curve
	for i in range(DhakaRoute.SIGNALS.size()):
		var sg: Dictionary = DhakaRoute.SIGNALS[i]
		var fr: Dictionary = DhakaRoute.sample(float(sg["s"]))
		var mp: Vector2 = _world_to_map((fr["pos"] as Vector3).x, (fr["pos"] as Vector3).z, center, scale_px)
		if mp.x > 4.0 and mp.x < w - 4.0 and mp.y > 26.0 and mp.y < h - 4.0:
			var st := DhakaRoute.get_signal_state(i, sim_time)
			var sc := Color(0.96, 0.22, 0.22) if st == "red" else (Color(0.98, 0.80, 0.16) if st == "yellow" else Color(0.16, 0.94, 0.48))
			draw_circle(mp, 3.2, sc)

	# Live AI traffic dots along real curve
	var pulse_red: bool = fposmod(sim_time, 0.5) < 0.25
	for tp in traffic_points:
		var fr_t: Dictionary = DhakaRoute.sample(float(tp["s"]))
		var wp: Vector3 = (fr_t["pos"] as Vector3) + (fr_t["right"] as Vector3) * float(tp["lat"])
		var mp: Vector2 = _world_to_map(wp.x, wp.z, center, scale_px)
		if mp.x < 4.0 or mp.x > w - 4.0 or mp.y < 26.0 or mp.y > h - 4.0: continue
		var kind: String = String(tp["kind"])
		var dc := Color(1.0, 0.20, 0.20) if (kind == "ambulance" and pulse_red) else (Color(0.20, 0.62, 1.0) if kind == "ambulance" else (Color(1.0, 0.72, 0.22) if kind == "bike" else Color(0.92, 0.95, 1.0, 0.85)))
		draw_circle(mp, 3.4 if kind == "ambulance" else 2.2, dc)

	# Real bus stop pins & next stop label
	for i in range(1, DhakaRoute.STOPS.size()):
		var st: Dictionary = DhakaRoute.STOPS[i]
		var fr_s: Dictionary = DhakaRoute.sample(float(st["s"]))
		var mp: Vector2 = _world_to_map((fr_s["pos"] as Vector3).x, (fr_s["pos"] as Vector3).z, center, scale_px)
		if mp.x < 4.0 or mp.x > w - 4.0 or mp.y < 26.0 or mp.y > h - 4.0: continue
		var is_done: bool = i < stop_boarded.size() and stop_boarded[i]
		var is_next: bool = (i == next_stop_idx)
		draw_circle(mp, 5.2 if is_next else 3.6, Color(0.14, 0.86, 0.52) if is_done else (Color(0.98, 0.78, 0.14) if is_next else Color(0.75, 0.82, 0.90)))
		draw_circle(mp, 1.8, Color.WHITE)
		if is_next:
			draw_string(font, Vector2(clampf(mp.x - 24.0, 6.0, w - 72.0), mp.y - 8.0), String(st["name"]), HORIZONTAL_ALIGNMENT_LEFT, 72, 9, Color(1.0, 0.92, 0.52))

	# Player glowing GPS arrow rotated by real bus yaw!
	var fwd := Vector2(-sin(bus_yaw), -cos(bus_yaw)).normalized()
	var right := Vector2(-fwd.y, fwd.x)
	draw_circle(center, 10.5, Color(0.16, 0.64, 1.0, 0.28))
	var tri := PackedVector2Array([
		center + fwd * 9.0,
		center - fwd * 6.0 + right * 5.8,
		center - fwd * 3.0,
		center - fwd * 6.0 - right * 5.8,
	])
	draw_colored_polygon(tri, Color(0.20, 0.74, 1.0, 1.0))
	draw_polyline(tri + PackedVector2Array([tri[0]]), Color.WHITE, 1.6, true)

	# Google Maps-style green top header banner + live jam dot
	var jam_here: Dictionary = DhakaRoute.get_jam_at_s(bus_s)
	draw_rect(Rect2(0, 0, w, 24.0), Color(0.05, 0.44, 0.30, 0.96), true)
	draw_circle(Vector2(10, 12), 4.5, jam_here["color"])
	draw_string(font, Vector2(18, 15), "↑ %dm %s" % [next_stop_dist, next_stop_name], HORIZONTAL_ALIGNMENT_LEFT, w - 38, 9, Color.WHITE)
	draw_circle(Vector2(w - 13, 12), 8.0, Color(0.08, 0.12, 0.16, 0.90))
	draw_string(font, Vector2(w - 20, 15), "N", HORIZONTAL_ALIGNMENT_CENTER, 14, 9, Color(1.0, 0.38, 0.34))
	draw_rect(Rect2(0, 0, w, h), Color(0.24, 0.76, 0.56, 0.85), false, 2.0)
