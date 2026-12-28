extends Control
class_name SpeedometerWidget

## Custom-drawn analog + digital bus speedometer with RPM arc and Damage bar.

var speed_kmh: float = 0.0
var rpm_ratio: float = 0.12
var gear_text: String = "N"
var damage_pct: float = 0.0
var engine_on: bool = true

func update_values(spd: float, rpm: float, gear: String, dmg: float, eng: bool) -> void:
	speed_kmh = spd
	rpm_ratio = rpm
	gear_text = gear
	damage_pct = dmg
	engine_on = eng
	queue_redraw()

func _draw() -> void:
	var c := Vector2(size.x * 0.5, size.y * 0.52)
	var r := minf(size.x, size.y) * 0.44
	var start_a := deg_to_rad(135.0)
	var sweep := deg_to_rad(270.0)

	# Dark glass dial background
	draw_circle(c, r + 6.0, Color(0.05, 0.07, 0.09, 0.84))
	draw_arc(c, r + 6.0, 0, TAU, 48, Color(0.18, 0.82, 0.54, 0.55), 2.5, true)

	# Background track arc
	draw_arc(c, r - 6.0, start_a, start_a + sweep, 48, Color(0.22, 0.26, 0.30, 0.85), 8.0, true)

	# Active speed arc
	var spd_ratio := clampf(speed_kmh / 120.0, 0.0, 1.0)
	var arc_col := Color(0.10, 0.85, 0.55) if spd_ratio < 0.7 else (Color(1.0, 0.75, 0.15) if spd_ratio < 0.88 else Color(1.0, 0.24, 0.20))
	if spd_ratio > 0.01:
		draw_arc(c, r - 6.0, start_a, start_a + sweep * spd_ratio, 36, arc_col, 8.0, true)

	# Inner thin RPM arc
	var rpm_col := Color(0.35, 0.78, 1.0) if rpm_ratio < 0.82 else Color(1.0, 0.30, 0.20)
	if engine_on:
		draw_arc(c, r - 17.0, start_a, start_a + sweep * clampf(rpm_ratio, 0.0, 1.0), 28, rpm_col, 3.5, true)

	# Tick marks every 10 km/h
	for i in range(13):
		var t := float(i) / 12.0
		var ang := start_a + sweep * t
		var is_major := (i % 2 == 0)
		var p1 := c + Vector2(cos(ang), sin(ang)) * (r - (14.0 if is_major else 10.0))
		var p2 := c + Vector2(cos(ang), sin(ang)) * (r - 1.5)
		var tick_col := Color(1.0, 0.32, 0.25) if i >= 10 else Color(0.9, 0.94, 0.96, 0.85)
		draw_line(p1, p2, tick_col, 2.5 if is_major else 1.5, true)

	# Sweeping needle
	var n_ang := start_a + sweep * spd_ratio
	var n_tip := c + Vector2(cos(n_ang), sin(n_ang)) * (r - 12.0)
	var n_tail := c - Vector2(cos(n_ang), sin(n_ang)) * 12.0
	draw_line(n_tail, n_tip, Color(1.0, 0.30, 0.18, 0.95), 3.0, true)
	draw_circle(c, 5.0, Color(0.85, 0.90, 0.94))

	# Digital speed & unit
	var font := ThemeDB.fallback_font
	var spd_str := "%d" % int(round(speed_kmh))
	draw_string(font, c + Vector2(-24, 24), spd_str, HORIZONTAL_ALIGNMENT_CENTER, 48, 22, Color(0.96, 0.99, 0.97))
	draw_string(font, c + Vector2(-24, 37), "km/h", HORIZONTAL_ALIGNMENT_CENTER, 48, 10, Color(0.68, 0.78, 0.74))

	# Gear pill at top inner center
	var g_col := Color(1.0, 0.42, 0.28) if gear_text == "R" else (Color(1.0, 0.84, 0.22) if gear_text == "N" else Color(0.18, 0.92, 0.56))
	draw_string(font, c + Vector2(-18, -14), gear_text, HORIZONTAL_ALIGNMENT_CENTER, 36, 18, g_col)

	# Compact damage bar below dial
	var bar_w := size.x * 0.74
	var bar_x := (size.x - bar_w) * 0.5
	var bar_y := size.y - 10.0
	var health := clampf(1.0 - damage_pct / 100.0, 0.0, 1.0)
	var hp_col := Color(0.14, 0.86, 0.48) if health > 0.6 else (Color(1.0, 0.72, 0.14) if health > 0.3 else Color(1.0, 0.22, 0.20))
	draw_rect(Rect2(bar_x, bar_y, bar_w, 6.0), Color(0.12, 0.14, 0.16, 0.9))
	draw_rect(Rect2(bar_x, bar_y, bar_w * health, 6.0), hp_col)
