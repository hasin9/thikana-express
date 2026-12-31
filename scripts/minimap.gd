extends Control
class_name MinimapWidget

## Sleek Thikana Express GREEN-Framed Navigation GPS Map (matches Image 2 top-right!)
## Heading-up monochrome street network, bright emerald green route path,
## red-in-white directional chevron arrow & live zoom support!

var bus_pos: Vector3 = Vector3(-7.0, 0.0, 34.0)
var bus_yaw: float = 0.0
var bus_s: float = 0.0
var bus_lat: float = -7.0
var sim_time: float = 0.0
var stop_boarded: Array[bool] = []
var next_stop_idx: int = 1
var next_stop_name: String = "Chakaria Bazar"
var next_stop_dist: int = 210
var traffic_points: Array = []
var zoom_scale: float = 0.42

func update_bus(pos: Vector3, yaw: float) -> void:
	bus_pos = pos
	bus_yaw = yaw

func zoom_by(mult: float) -> void:
	zoom_scale = clampf(zoom_scale * mult, 0.16, 1.05)
	queue_redraw()

func update_route_state(p_sim_time: float, boarded: Array[bool], nxt_idx: int, nxt_name: String = "", nxt_dist: int = 0, traffic_snap: Array = [], p_s: float = 0.0, p_lat: float = -7.0) -> void:
	sim_time = p_sim_time
	stop_boarded = boarded
	next_stop_idx = nxt_idx
	if nxt_name != "": next_stop_name = nxt_name
	next_stop_dist = nxt_dist
	traffic_points = traffic_snap
	bus_s = p_s
	bus_lat = p_lat
	queue_redraw()

func _world_to_map(wx: float, wz: float, center: Vector2, sc: float) -> Vector2:
	var dx: float = wx - bus_pos.x
	var dz: float = wz - bus_pos.z
	var c: float = cos(-bus_yaw)
	var s: float = sin(-bus_yaw)
	return center + Vector2((dx * c - dz * s) * sc, (dx * s + dz * c) * sc)

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.08, 0.07, 0.94), true)

	var center := Vector2(w * 0.5, h * 0.68)
	var sc: float = zoom_scale

	# Side streets (crisp dark/white monochrome like Image 2!)
	for sg_r in DhakaRoute.SIGNALS:
		var fr_s: Dictionary = DhakaRoute.sample(float(sg_r["s"]))
		var sp_w: Vector3 = fr_s["pos"]
		var rt_w: Vector3 = fr_s["right"]
		var p_l: Vector2 = _world_to_map(sp_w.x - rt_w.x * 110.0, sp_w.z - rt_w.z * 110.0, center, sc)
		var p_r: Vector2 = _world_to_map(sp_w.x + rt_w.x * 110.0, sp_w.z + rt_w.z * 110.0, center, sc)
		if (p_l.y < -30.0 and p_r.y < -30.0) or (p_l.y > h + 30.0 and p_r.y > h + 30.0):
			continue
		draw_line(p_l, p_r, Color(0.84, 0.88, 0.86, 0.85), 5.0, true)

	# Main curving avenue (clean white curb casing + signature emerald green navigation route!)
	var n: int = DhakaRoute.SPLINE_PTS.size() - 1
	for i in range(n):
		var a2: Vector2 = DhakaRoute.SPLINE_PTS[i]
		var b2: Vector2 = DhakaRoute.SPLINE_PTS[i + 1]
		var pa: Vector2 = _world_to_map(a2.x, a2.y, center, sc)
		var pb: Vector2 = _world_to_map(b2.x, b2.y, center, sc)
		if (pa.y < -40.0 and pb.y < -40.0) or (pa.y > h + 40.0 and pb.y > h + 40.0):
			continue
		var seg_s: float = DhakaRoute.SPLINE_S[i]
		var jam_lv: float = float(DhakaRoute.get_jam_at_s(seg_s)["level"])
		var rc: Color = Color(0.10, 0.78, 0.42) if jam_lv < 0.65 else (Color(0.95, 0.68, 0.14) if jam_lv < 0.84 else Color(0.92, 0.22, 0.18))
		draw_line(pa, pb, Color(0.92, 0.96, 0.94, 0.96), 13.0, true)
		draw_line(pa, pb, rc, 6.2, true)

	# Live traffic dots
	for tp in traffic_points:
		var fr_t: Dictionary = DhakaRoute.sample(float(tp["s"]))
		var wp: Vector3 = (fr_t["pos"] as Vector3) + (fr_t["right"] as Vector3) * float(tp["lat"])
		var mp: Vector2 = _world_to_map(wp.x, wp.z, center, sc)
		if mp.x > 6.0 and mp.x < w - 6.0 and mp.y > 26.0 and mp.y < h - 6.0:
			var kind := String(tp["kind"])
			var dc: Color = Color(0.98, 0.24, 0.22) if kind == "ambulance" else Color(0.96, 0.88, 0.46)
			draw_circle(mp, 2.5 if kind == "ambulance" else 1.8, dc)

	# Stop destination pin
	if next_stop_idx > 0 and next_stop_idx < DhakaRoute.STOPS.size():
		var fr_st: Dictionary = DhakaRoute.sample(float(DhakaRoute.STOPS[next_stop_idx]["s"]))
		var mp_st: Vector2 = _world_to_map((fr_st["pos"] as Vector3).x, (fr_st["pos"] as Vector3).z, center, sc)
		if mp_st.x > 6.0 and mp_st.x < w - 6.0 and mp_st.y > 26.0 and mp_st.y < h - 6.0:
			draw_circle(mp_st, 5.2, Color(0.99, 0.84, 0.22))
			draw_circle(mp_st, 2.4, Color(0.08, 0.14, 0.10))

	# Crisp red-in-white GPS chevron arrow (Image 2!)
	draw_circle(center, 9.0, Color(0.10, 0.56, 0.28, 0.85))
	var arrow_out := PackedVector2Array([center + Vector2(0, -10), center + Vector2(8, 7), center + Vector2(0, 2.5), center + Vector2(-8, 7)])
	draw_colored_polygon(arrow_out, Color.WHITE)
	var arrow_in := PackedVector2Array([center + Vector2(0, -6.5), center + Vector2(5.2, 4.8), center + Vector2(0, 1.8), center + Vector2(-5.2, 4.8)])
	draw_colored_polygon(arrow_in, Color(0.92, 0.16, 0.14))

	# Header bar matching Image 2 ("AZIMPUR -> MIRPUR 10")
	draw_rect(Rect2(0, 0, w, 24), Color(0.04, 0.08, 0.06, 0.96), true)
	draw_line(Vector2(0, 24), Vector2(w, 24), Color(0.16, 0.84, 0.44, 0.72), 1.5)
	var hdr := "%s  •  %dm" % [next_stop_name.to_upper(), next_stop_dist]
	draw_string(font, Vector2(8, 16), hdr, HORIZONTAL_ALIGNMENT_LEFT, w - 16, 10, Color(0.84, 1.0, 0.90))

	# Emerald green outer frame!
	draw_rect(Rect2(1, 1, w - 2, h - 2), Color(0.16, 0.86, 0.44, 0.92), false, 2.2)
