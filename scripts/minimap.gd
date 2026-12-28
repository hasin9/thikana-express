extends Control
class_name MinimapWidget

## Live route minimap showing the highway corridor, yellow guide line,
## Thikana Express bus stops, and moving bus position marker.

var bus_pos: Vector3 = Vector3.ZERO
var bus_yaw: float = 0.0
var road_length: float = 1200.0
var road_width: float = 11.0
var stop_positions_z: Array[float] = [-120.0, -380.0, -640.0, -900.0]

func update_bus(pos: Vector3, yaw: float) -> void:
	bus_pos = pos
	bus_yaw = yaw
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	# Dark translucent radar card
	draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.08, 0.11, 0.82), true)
	draw_rect(Rect2(0, 0, w, h), Color(0.16, 0.78, 0.52, 0.65), false, 2.0)

	# World-to-map projection centered on bus Z (forward up)
	var center := Vector2(w * 0.5, h * 0.68)
	var scale_z := 0.24 # 1 meter -> 0.24 px vertically (~300m ahead visible)
	var scale_x := 2.4

	# Highway strip
	var road_half_px := (road_width * 0.5) * scale_x
	draw_rect(Rect2(center.x - road_half_px - bus_pos.x * scale_x, 4, road_half_px * 2.0, h - 8), Color(0.24, 0.27, 0.30, 0.95), true)

	# Center route guide line (bright glowing cyan/yellow line to follow!)
	var line_x := center.x - bus_pos.x * scale_x
	draw_line(Vector2(line_x, 6), Vector2(line_x, h - 6), Color(0.98, 0.82, 0.18, 0.9), 2.5, true)

	# Draw bus stops along route
	for sz in stop_positions_z:
		var dy := (sz - bus_pos.z) * scale_z
		var py := center.y + dy
		if py > 8.0 and py < h - 8.0:
			var px := line_x + road_half_px + 7.0
			draw_circle(Vector2(px, py), 5.0, Color(0.12, 0.92, 0.55, 1.0))
			draw_circle(Vector2(px, py), 2.2, Color(1, 1, 1, 0.95))

	# Draw moving bus triangle marker pointing forward
	var fwd := Vector2(-sin(bus_yaw), -cos(bus_yaw)).normalized()
	var right := Vector2(-fwd.y, fwd.x)
	var tri := PackedVector2Array([
		center + fwd * 10.0,
		center - fwd * 7.0 + right * 6.0,
		center - fwd * 4.0,
		center - fwd * 7.0 - right * 6.0,
	])
	draw_colored_polygon(tri, Color(0.18, 0.95, 0.58, 1.0))
	draw_polyline(tri + PackedVector2Array([tri[0]]), Color(1, 1, 1, 0.9), 1.5, true)

	# Title tag
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(8, 15), "ROUTE MAP", HORIZONTAL_ALIGNMENT_LEFT, w - 16, 10, Color(0.82, 0.94, 0.88, 0.9))
