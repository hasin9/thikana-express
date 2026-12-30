extends Control
class_name DashGPS

## Crisp In-Dash Embedded GPS Navigation Screen (matches Image 1 BUSSID center-dash GPS!)
## High-contrast dark map, white avenue lines, emerald green route & red-white arrow!

var bus_pos: Vector3 = Vector3(-7.0, 0.0, 34.0)
var bus_yaw: float = 0.0

func update_nav(pos: Vector3, yaw: float) -> void:
	bus_pos = pos
	bus_yaw = yaw
	queue_redraw()

func _to_screen(wx: float, wz: float, center: Vector2, sc: float) -> Vector2:
	var dx: float = wx - bus_pos.x
	var dz: float = wz - bus_pos.z
	# Rotate into heading-up map coordinates!
	var c: float = cos(-bus_yaw)
	var s: float = sin(-bus_yaw)
	var rx: float = dx * c - dz * s
	var rz: float = dx * s + dz * c
	return center + Vector2(rx * sc, rz * sc)

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	draw_rect(Rect2(0, 0, w, h), Color(0.04, 0.05, 0.07), true)
	var center := Vector2(w * 0.5, h * 0.72)
	var sc: float = 0.55

	# Side streets in crisp thin grey-white
	for sg in DhakaRoute.SIGNALS:
		var fr: Dictionary = DhakaRoute.sample(float(sg["s"]))
		var sp: Vector3 = fr["pos"]
		var rt: Vector3 = fr["right"]
		var pa: Vector2 = _to_screen(sp.x - rt.x * 110.0, sp.z - rt.z * 110.0, center, sc)
		var pb: Vector2 = _to_screen(sp.x + rt.x * 110.0, sp.z + rt.z * 110.0, center, sc)
		draw_line(pa, pb, Color(0.72, 0.76, 0.80, 0.85), 5.0, true)

	# Main curving avenue (white curb casing + bright emerald navigation ribbon!)
	var n: int = DhakaRoute.SPLINE_PTS.size() - 1
	for i in range(n):
		var a: Vector2 = DhakaRoute.SPLINE_PTS[i]
		var b: Vector2 = DhakaRoute.SPLINE_PTS[i + 1]
		var pa: Vector2 = _to_screen(a.x, a.y, center, sc)
		var pb: Vector2 = _to_screen(b.x, b.y, center, sc)
		if (pa.y < -40.0 and pb.y < -40.0) or (pa.y > h + 40.0 and pb.y > h + 40.0):
			continue
		draw_line(pa, pb, Color(0.92, 0.94, 0.96, 1.0), 16.0, true)
		draw_line(pa, pb, Color(0.10, 0.76, 0.42, 1.0), 7.5, true)

	# Crisp red-in-white GPS vehicle chevron arrow!
	var outer := PackedVector2Array([center + Vector2(0, -14), center + Vector2(11, 10), center + Vector2(0, 4), center + Vector2(-11, 10)])
	draw_colored_polygon(outer, Color.WHITE)
	var inner := PackedVector2Array([center + Vector2(0, -9), center + Vector2(7, 7), center + Vector2(0, 2.5), center + Vector2(-7, 7)])
	draw_colored_polygon(inner, Color(0.92, 0.16, 0.14))

	# Thin emerald green frame bezel
	draw_rect(Rect2(1, 1, w - 2, h - 2), Color(0.14, 0.82, 0.42, 0.7), false, 2.5)
