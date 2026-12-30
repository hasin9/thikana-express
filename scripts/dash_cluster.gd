extends Control
class_name DashClusterWidget

## Live animated instrument cluster rendered inside a SubViewport
## onto the real dashboard dials of Thikana_Express_bus.glb!
## - Real sweeping analog Speedometer (0-120 km/h) + RPM Tachometer (0-8K)
## - Crisp digital km/h + live GEAR readout
## - Blinking Left/Right indicators, High-Beam blue icon, Handbrake & Engine LEDs
## - Warm illuminated dial backlight at dusk/night!

var speed_kmh: float = 0.0
var rpm: float = 0.14
var gear: String = "1"
var engine_on: bool = true
var hl_mode: int = 0
var ind_mode: int = 0
var blink_on: bool = false
var handbrake: bool = false
var damage: float = 0.0

func update_state(d: Dictionary) -> void:
	speed_kmh = float(d.get("speed_kmh", 0.0))
	rpm = float(d.get("rpm", 0.14))
	gear = String(d.get("gear", "1"))
	engine_on = bool(d.get("engine_on", true))
	hl_mode = int(d.get("headlight_mode", 0))
	ind_mode = int(d.get("indicator_mode", 0))
	blink_on = bool(d.get("blink_on", false))
	handbrake = bool(d.get("handbrake", false))
	damage = float(d.get("damage", 0.0))
	queue_redraw()

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var night_glow: bool = hl_mode > 0

	# Deep matte curved instrument cluster background
	draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.07, 0.10, 1.0), true)
	draw_rect(Rect2(4, 4, w - 8, h - 8), Color(0.16, 0.22, 0.28, 1.0), false, 3.0)

	var font := ThemeDB.fallback_font
	var cy: float = h * 0.54
	var r_big: float = h * 0.38
	var r_sm: float = h * 0.29

	# 1. Left Dial: RPM Tachometer (0..8)
	var c_rpm := Vector2(w * 0.22, cy)
	_draw_dial(c_rpm, r_sm, clampf(rpm, 0.0, 1.0), 8, Color(0.96, 0.26, 0.22), night_glow, "RPM", font)

	# 2. Center Dial: Real Working Speedometer (0..120 km/h)
	var c_spd := Vector2(w * 0.50, cy - 2.0)
	_draw_dial(c_spd, r_big, clampf(speed_kmh / 120.0, 0.0, 1.0), 12, Color(0.98, 0.28, 0.18), night_glow, "km/h", font)
	# Crisp digital speed + gear pill inside center dial
	draw_rect(Rect2(c_spd.x - 36, c_spd.y + 18, 72, 26), Color(0.03, 0.14, 0.12, 0.95), true)
	draw_rect(Rect2(c_spd.x - 36, c_spd.y + 18, 72, 26), Color(0.12, 0.85, 0.56, 0.85), false, 1.5)
	draw_string(font, Vector2(c_spd.x - 32, c_spd.y + 36), "%d" % int(round(speed_kmh)), HORIZONTAL_ALIGNMENT_CENTER, 42, 16, Color(0.32, 0.98, 0.70))
	draw_string(font, Vector2(c_spd.x + 10, c_spd.y + 36), gear, HORIZONTAL_ALIGNMENT_CENTER, 24, 16, Color(1.0, 0.86, 0.28))

	# 3. Right Dial: Fuel / Temp & Health Bar
	var c_aux := Vector2(w * 0.79, cy)
	var hp_ratio: float = clampf(1.0 - damage / 100.0, 0.0, 1.0)
	_draw_dial(c_aux, r_sm, hp_ratio, 6, Color(0.18, 0.88, 0.52), night_glow, "BUS %", font)

	# 4. Top Warning & Indicator Tell-Tale Strip
	var top_y: float = 20.0
	var ind_l_on: bool = blink_on and (ind_mode == 1 or ind_mode == 3)
	var ind_r_on: bool = blink_on and (ind_mode == 2 or ind_mode == 3)
	draw_string(font, Vector2(w * 0.34, top_y), "◀", HORIZONTAL_ALIGNMENT_CENTER, 28, 18, Color(0.18, 0.98, 0.42) if ind_l_on else Color(0.14, 0.22, 0.16))
	draw_string(font, Vector2(w * 0.60, top_y), "▶", HORIZONTAL_ALIGNMENT_CENTER, 28, 18, Color(0.18, 0.98, 0.42) if ind_r_on else Color(0.14, 0.22, 0.16))

	# High/Low beam icon
	var hl_col := Color(0.24, 0.64, 1.0) if hl_mode == 2 else (Color(0.22, 0.92, 0.46) if hl_mode == 1 else Color(0.16, 0.19, 0.24))
	draw_circle(Vector2(w * 0.44, top_y - 6.0), 5.5, hl_col)
	# Handbrake (P) icon
	draw_circle(Vector2(w * 0.50, top_y - 6.0), 5.5, Color(1.0, 0.22, 0.18) if handbrake else Color(0.20, 0.14, 0.14))
	# Engine icon
	draw_circle(Vector2(w * 0.56, top_y - 6.0), 5.5, Color(0.20, 0.92, 0.48) if engine_on else Color(1.0, 0.62, 0.12))

func _draw_dial(center: Vector2, radius: float, ratio: float, ticks: int, needle_col: Color, glow: bool, label: String, font: Font) -> void:
	var face_col := Color(0.08, 0.11, 0.15) if glow else Color(0.92, 0.91, 0.87)
	var tick_col := Color(0.84, 0.94, 1.0) if glow else Color(0.16, 0.18, 0.22)
	var rim_col := Color(0.55, 0.62, 0.72)

	draw_circle(center, radius + 3.0, rim_col)
	draw_circle(center, radius, face_col)

	var a_start: float = PI * 0.75
	var a_span: float = PI * 1.50
	for i in range(ticks + 1):
		var t: float = float(i) / float(ticks)
		var ang: float = a_start + t * a_span
		var p0 := center + Vector2(cos(ang), sin(ang)) * (radius * 0.76)
		var p1 := center + Vector2(cos(ang), sin(ang)) * (radius * 0.94)
		var tc := Color(0.94, 0.24, 0.20) if (t >= 0.82 and label == "RPM") else tick_col
		draw_line(p0, p1, tc, 2.2, true)

	draw_string(font, Vector2(center.x - 26, center.y - radius * 0.28), label, HORIZONTAL_ALIGNMENT_CENTER, 52, 10, tick_col)

	# Rotating Needle
	var n_ang: float = a_start + clampf(ratio, 0.0, 1.0) * a_span
	var n_tip := center + Vector2(cos(n_ang), sin(n_ang)) * (radius * 0.84)
	var n_back := center - Vector2(cos(n_ang), sin(n_ang)) * (radius * 0.18)
	draw_line(n_back, n_tip, needle_col, 3.2, true)
	draw_circle(center, 6.0, Color(0.18, 0.20, 0.24))
	draw_circle(center, 3.0, needle_col)
