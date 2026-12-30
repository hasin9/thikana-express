extends Control
class_name MinimapWidget

## Google Maps-style Live Dhaka Navigation Radar!
## - Soft light-slate city blocks & park grounds (authentic navigation app feel)
## - Two-carriageway asphalt road + MRT Line-6 green corridor
## - Glowing cyan-blue active route line leading to the next bus stop
## - ALL live AI traffic dots (cars, bikes, CNGs, rickshaws, pulsing red/blue ambulance!)
## - Live red / yellow / green traffic signal bars
## - Named bus stop pins + live distance & ETA header pill + compass 'N' badge!

var bus_pos: Vector3 = Vector3(-7.0, 0.0, 0.0)
var bus_yaw: float = 0.0
var sim_time: float = 0.0
var stop_boarded: Array[bool] = []
var next_stop_idx: int = 1
var next_stop_name: String = "Mirpur 10"
var next_stop_dist: int = 480
var traffic_points: Array = []

func update_bus(pos: Vector3, yaw: float) -> void:
	bus_pos = pos
	bus_yaw = yaw
	queue_redraw()

func update_route_state(p_sim_time: float, boarded: Array[bool], nxt_idx: int, nxt_name: String = "", nxt_dist: int = 0, traffic_snap: Array = []) -> void:
	sim_time = p_sim_time
	stop_boarded = boarded
	next_stop_idx = nxt_idx
	if nxt_name != "":
		next_stop_name = nxt_name
	next_stop_dist = nxt_dist
	traffic_points = traffic_snap

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var font := ThemeDB.fallback_font

	# Google Maps-style dark-mode navigation base (crisp & readable day/night!)
	draw_rect(Rect2(0, 0, w, h), Color(0.11, 0.14, 0.19, 0.94), true)

	# World-to-map transform centered on player bus (Motijheel -Z is UP!)
	var center := Vector2(w * 0.5, h * 0.72)
	var scale_z: float = 0.30 # 1m = 0.30px (~320m ahead visible)
	var scale_x: float = 2.05

	var road_half_px: float = DhakaRoute.ROAD_HALF * scale_x
	var road_cx: float = center.x - bus_pos.x * scale_x

	# Soft city block footprints scrolling cleanly with world Z
	var block_spacing: float = 34.0
	var first_bz: float = floor((bus_pos.z + 120.0) / block_spacing) * block_spacing
	for k in range(18):
		var bz: float = first_bz - float(k) * block_spacing
		var py: float = center.y + (bz - bus_pos.z) * scale_z
		if py < -20.0 or py > h + 20.0:
			continue
		var bh: float = block_spacing * scale_z - 3.0
		# Left & right Dhaka blocks
		draw_rect(Rect2(4, py, maxf(0.0, road_cx - road_half_px - 8.0), bh), Color(0.16, 0.20, 0.26, 1.0), true)
		var rx0: float = road_cx + road_half_px + 6.0
		draw_rect(Rect2(rx0, py, maxf(0.0, w - rx0 - 4.0), bh), Color(0.16, 0.20, 0.26, 1.0), true)
		# Subtle green park accents every 4th block
		if int(absf(bz / block_spacing)) % 4 == 0:
			draw_rect(Rect2(4, py, maxf(0.0, road_cx - road_half_px - 10.0), bh * 0.55), Color(0.12, 0.26, 0.20, 0.90), true)

	# Full 27m asphalt corridor
	draw_rect(Rect2(road_cx - road_half_px, 0, road_half_px * 2.0, h), Color(0.24, 0.28, 0.34, 1.0), true)
	draw_line(Vector2(road_cx - road_half_px, 0), Vector2(road_cx - road_half_px, h), Color(0.38, 0.44, 0.52, 0.9), 1.5)
	draw_line(Vector2(road_cx + road_half_px, 0), Vector2(road_cx + road_half_px, h), Color(0.38, 0.44, 0.52, 0.9), 1.5)

	# MRT Line-6 green median line
	draw_rect(Rect2(road_cx - 2.0, 0, 4.0, h), Color(0.06, 0.58, 0.38, 0.95), true)

	# Google Maps-style LIVE traffic-colored route polyline (Blue/Green smooth -> Amber moderate -> Red JAM!)
	var nav_lane_x: float = road_cx - 7.0 * scale_x
	var seg_px: float = 16.0
	var sy: float = center.y
	while sy > 24.0:
		var sy_next: float = maxf(24.0, sy - seg_px)
		var world_z: float = bus_pos.z + (sy - center.y) / scale_z
		var jam_c: Color = DhakaRoute.get_jam_at(world_z)["color"]
		draw_line(Vector2(nav_lane_x, sy), Vector2(nav_lane_x, sy_next), jam_c, 4.6, true)
		sy = sy_next

	# Live traffic signals (red / yellow / green crosswalk bars)
	for i in range(DhakaRoute.SIGNALS.size()):
		var sg_z: float = float(DhakaRoute.SIGNALS[i]["z"])
		var py: float = center.y + (sg_z - bus_pos.z) * scale_z
		if py > 26.0 and py < h - 6.0:
			var s_state := DhakaRoute.get_signal_state(i, sim_time)
			var sc := Color(0.96, 0.22, 0.22) if s_state == "red" else (Color(0.98, 0.80, 0.16) if s_state == "yellow" else Color(0.16, 0.94, 0.48))
			draw_line(Vector2(road_cx - road_half_px, py), Vector2(road_cx - 2.0, py), sc, 2.8, true)

	# Live AI traffic dots (cars, CNGs, bikes, rickshaws & pulsing ambulance!)
	var pulse_red: bool = fposmod(sim_time, 0.5) < 0.25
	for tp in traffic_points:
		var pos: Vector3 = tp["pos"]
		var py: float = center.y + (pos.z - bus_pos.z) * scale_z
		var px: float = road_cx + pos.x * scale_x
		if py < 26.0 or py > h - 6.0 or px < 4.0 or px > w - 4.0:
			continue
		var kind: String = String(tp["kind"])
		var side: int = int(tp["side"])
		if kind == "ambulance":
			var ac := Color(1.0, 0.20, 0.20) if pulse_red else Color(0.20, 0.62, 1.0)
			draw_circle(Vector2(px, py), 4.0, ac)
		elif kind == "police":
			draw_circle(Vector2(px, py), 3.0, Color(0.28, 0.68, 1.0))
		elif kind == "bike":
			draw_circle(Vector2(px, py), 2.2, Color(1.0, 0.72, 0.22))
		else:
			var vc := Color(0.88, 0.92, 0.96, 0.88) if side > 0 else Color(0.98, 0.56, 0.36, 0.78)
			draw_circle(Vector2(px, py), 2.6, vc)

	# Bus stop pins & labels
	for i in range(1, DhakaRoute.STOPS.size()):
		var st: Dictionary = DhakaRoute.STOPS[i]
		var st_z: float = float(st["z"])
		var py: float = center.y + (st_z - bus_pos.z) * scale_z
		if py > 26.0 and py < h - 6.0:
			var is_done: bool = i < stop_boarded.size() and stop_boarded[i]
			var is_next: bool = (i == next_stop_idx)
			var px: float = road_cx - road_half_px - 3.0
			var pin_c := Color(0.14, 0.86, 0.52) if is_done else (Color(0.98, 0.78, 0.14) if is_next else Color(0.70, 0.78, 0.86))
			draw_circle(Vector2(px, py), 5.5 if is_next else 4.0, pin_c)
			draw_circle(Vector2(px, py), 2.0, Color.WHITE)
			if is_next:
				draw_string(font, Vector2(6, py + 4), String(st["name"]), HORIZONTAL_ALIGNMENT_LEFT, w - 12, 9, Color(1.0, 0.92, 0.52))

	# Player glowing GPS navigation arrow!
	var fwd := Vector2(-sin(bus_yaw), -cos(bus_yaw)).normalized()
	var right := Vector2(-fwd.y, fwd.x)
	draw_circle(center, 11.0, Color(0.16, 0.64, 1.0, 0.28))
	var tri := PackedVector2Array([
		center + fwd * 9.5,
		center - fwd * 6.5 + right * 6.0,
		center - fwd * 3.0,
		center - fwd * 6.5 - right * 6.0,
	])
	draw_colored_polygon(tri, Color(0.20, 0.74, 1.0, 1.0))
	draw_polyline(tri + PackedVector2Array([tri[0]]), Color.WHITE, 1.8, true)

	var jam_here: Dictionary = DhakaRoute.get_jam_at(bus_pos.z)
	# Google Maps-style top green navigation banner pill + live Jam dot!
	draw_rect(Rect2(0, 0, w, 24.0), Color(0.05, 0.44, 0.30, 0.96), true)
	draw_circle(Vector2(10, 12), 4.5, jam_here["color"])
	draw_string(font, Vector2(18, 15), "↑ %dm %s" % [next_stop_dist, next_stop_name], HORIZONTAL_ALIGNMENT_LEFT, w - 38, 9, Color.WHITE)
	# Compass N badge
	draw_circle(Vector2(w - 13, 12), 8.0, Color(0.08, 0.12, 0.16, 0.90))
	draw_string(font, Vector2(w - 20, 15), "N", HORIZONTAL_ALIGNMENT_CENTER, 14, 9, Color(1.0, 0.38, 0.34))

	# Crisp outer frame border
	draw_rect(Rect2(0, 0, w, h), Color(0.24, 0.76, 0.56, 0.85), false, 2.0)
