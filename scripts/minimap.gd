extends Control
class_name MinimapWidget

## Live Dhaka avenue minimap showing the 27m 6-lane road, MRT median divider,
## 6 Uttara -> Motijheel bus stops, 5 live traffic signals, and player bus marker.

var bus_pos: Vector3 = Vector3(-7.0, 0.0, 0.0)
var bus_yaw: float = 0.0
var sim_time: float = 0.0
var stop_boarded: Array[bool] = []
var next_stop_idx: int = 1

func update_bus(pos: Vector3, yaw: float) -> void:
	bus_pos = pos
	bus_yaw = yaw
	queue_redraw()

func update_route_state(p_sim_time: float, boarded: Array[bool], nxt_idx: int) -> void:
	sim_time = p_sim_time
	stop_boarded = boarded
	next_stop_idx = nxt_idx

func _draw() -> void:
	var w := size.x
	var h := size.y
	# Dark translucent radar card
	draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.08, 0.12, 0.84), true)
	draw_rect(Rect2(0, 0, w, h), Color(0.16, 0.78, 0.52, 0.70), false, 2.0)

	# World-to-map projection centered on bus Z (forward up toward Motijheel -Z)
	var center := Vector2(w * 0.5, h * 0.68)
	var scale_z := 0.20 # 1m -> 0.20px (~480m ahead visible)
	var scale_x := 2.4

	var road_half_px := DhakaRoute.ROAD_HALF * scale_x
	var road_center_x := center.x - bus_pos.x * scale_x
	# 27m asphalt strip
	draw_rect(Rect2(road_center_x - road_half_px, 4, road_half_px * 2.0, h - 8), Color(0.22, 0.25, 0.29, 0.95), true)
	# MRT Line-6 median divider
	draw_rect(Rect2(road_center_x - 2.0, 4, 4.0, h - 8), Color(0.05, 0.55, 0.36, 0.90), true)

	# Traffic signals (live red / yellow / green dots across left carriageway)
	for i in range(DhakaRoute.SIGNALS.size()):
		var sg_z: float = float(DhakaRoute.SIGNALS[i]["z"])
		var py := center.y + (sg_z - bus_pos.z) * scale_z
		if py > 16.0 and py < h - 8.0:
			var s_state := DhakaRoute.get_signal_state(i, sim_time)
			var col := Color(0.95, 0.22, 0.22) if s_state == "red" else (Color(0.96, 0.78, 0.16) if s_state == "yellow" else Color(0.16, 0.92, 0.46))
			draw_line(Vector2(road_center_x - road_half_px, py), Vector2(road_center_x - 2.0, py), col, 2.0, true)

	# 6 Dhaka bus stops on left curb
	for i in range(1, DhakaRoute.STOPS.size()):
		var st_z: float = float(DhakaRoute.STOPS[i]["z"])
		var py := center.y + (st_z - bus_pos.z) * scale_z
		if py > 16.0 and py < h - 8.0:
			var is_done: bool = i < stop_boarded.size() and stop_boarded[i]
			var is_next: bool = (i == next_stop_idx)
			var px := road_center_x - road_half_px - 4.0
			var c := Color(0.12, 0.85, 0.52) if is_done else (Color(0.98, 0.76, 0.14) if is_next else Color(0.68, 0.76, 0.82))
			draw_circle(Vector2(px, py), 5.0 if is_next else 4.0, c)
			draw_circle(Vector2(px, py), 1.8, Color(1, 1, 1, 0.95))

	# Moving bus triangle marker
	var fwd := Vector2(-sin(bus_yaw), -cos(bus_yaw)).normalized()
	var right := Vector2(-fwd.y, fwd.x)
	var tri := PackedVector2Array([
		center + fwd * 9.5,
		center - fwd * 6.5 + right * 5.5,
		center - fwd * 3.5,
		center - fwd * 6.5 - right * 5.5,
	])
	draw_colored_polygon(tri, Color(0.18, 0.95, 0.58, 1.0))
	draw_polyline(tri + PackedVector2Array([tri[0]]), Color(1, 1, 1, 0.95), 1.4, true)

	# Header tag
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(8, 14), "DHAKA MAP", HORIZONTAL_ALIGNMENT_LEFT, w - 16, 9, Color(0.84, 0.95, 0.90, 0.95))
