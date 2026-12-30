extends Control
class_name HexButton

## Crisp DPI-independent Thikana Express GREEN Hexagonal / Pill Controller Button!
## Draws razor-sharp vector icons matching the custom Thikana Express controller UI.
## Supports press/hold signals and active emerald glow state — ZERO lambdas!

signal btn_pressed()
signal btn_down()
signal btn_up()

@export var icon_name: String = "engine"
@export var is_hex: bool = true
@export var corner_mode: String = "hex" # "hex" | "circle" | "pill" | "rect"
@export var label_text: String = ""

var active: bool = false:
	set(v):
		if active != v:
			active = v
			queue_redraw()

var warn_active: bool = false:
	set(v):
		if warn_active != v:
			warn_active = v
			queue_redraw()

var _held: bool = false
var _touch_id: int = -1

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_gui_input)

func _on_gui_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed and _touch_id == -1:
			_touch_id = ev.index
			_held = true
			queue_redraw()
			btn_down.emit()
			btn_pressed.emit()
		elif not ev.pressed and ev.index == _touch_id:
			_touch_id = -1
			_held = false
			queue_redraw()
			btn_up.emit()
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_held = true
			queue_redraw()
			btn_down.emit()
			btn_pressed.emit()
		else:
			_held = false
			queue_redraw()
			btn_up.emit()

func _hex_poly(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(6):
		var a: float = float(i) * TAU / 6.0 - PI * 0.5
		pts.append(c + Vector2(cos(a) * r, sin(a) * r))
	return pts

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var c := Vector2(w * 0.5, h * 0.5)
	var r: float = minf(w, h) * 0.46

	var fill_col := Color(0.05, 0.08, 0.07, 0.80)
	var border_col := Color(0.76, 0.86, 0.80, 0.62)
	var icon_col := Color(0.92, 0.96, 0.94, 0.96)

	if warn_active:
		fill_col = Color(0.46, 0.12, 0.10, 0.92)
		border_col = Color(1.0, 0.36, 0.28, 1.0)
		icon_col = Color(1.0, 0.88, 0.82, 1.0)
	elif active:
		fill_col = Color(0.06, 0.38, 0.20, 0.92)
		border_col = Color(0.18, 0.92, 0.46, 1.0)
		icon_col = Color(0.55, 1.0, 0.72, 1.0)

	if _held:
		fill_col = fill_col.lightened(0.22)

	if corner_mode == "hex":
		var poly := _hex_poly(c, r)
		var outer := _hex_poly(c, r + 1.5)
		draw_colored_polygon(poly, fill_col)
		var loop := outer.duplicate()
		loop.append(outer[0])
		draw_polyline(loop, border_col, 2.2, true)
	elif corner_mode == "circle":
		draw_circle(c, r, fill_col)
		draw_arc(c, r, 0.0, TAU, 28, border_col, 2.4, true)
	else:
		var sb_rect := Rect2(2.0, 2.0, w - 4.0, h - 4.0)
		draw_rect(sb_rect, fill_col, true)
		draw_rect(sb_rect, border_col, false, 2.4)

	# Draw crisp minimal vector icons!
	var s: float = r * 0.48
	if label_text != "":
		var font := ThemeDB.fallback_font
		var fsize: int = int(clampf(minf(w, h) * 0.40, 12.0, 26.0))
		var tw: float = font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
		draw_string(font, c + Vector2(-tw * 0.5, float(fsize) * 0.34), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, icon_col)
		return

	match icon_name:
		"pause":
			draw_rect(Rect2(c.x - s * 0.55, c.y - s * 0.75, s * 0.36, s * 1.5), icon_col, true)
			draw_rect(Rect2(c.x + s * 0.19, c.y - s * 0.75, s * 0.36, s * 1.5), icon_col, true)
		"left":
			var pl := PackedVector2Array([c + Vector2(-s, 0), c + Vector2(s * 0.1, -s * 0.85), c + Vector2(s * 0.1, -s * 0.34), c + Vector2(s, -s * 0.34), c + Vector2(s, s * 0.34), c + Vector2(s * 0.1, s * 0.34), c + Vector2(s * 0.1, s * 0.85)])
			draw_colored_polygon(pl, icon_col)
		"right":
			var pr := PackedVector2Array([c + Vector2(s, 0), c + Vector2(-s * 0.1, -s * 0.85), c + Vector2(-s * 0.1, -s * 0.34), c + Vector2(-s, -s * 0.34), c + Vector2(-s, s * 0.34), c + Vector2(-s * 0.1, s * 0.34), c + Vector2(-s * 0.1, s * 0.85)])
			draw_colored_polygon(pr, icon_col)
		"light":
			draw_arc(c + Vector2(s * 0.15, 0), s * 0.65, PI * 0.5, PI * 1.5, 14, icon_col, 2.2, true)
			draw_line(c + Vector2(s * 0.15, -s * 0.65), c + Vector2(s * 0.15, s * 0.65), icon_col, 2.2)
			for ry in [-0.46, 0.0, 0.46]:
				draw_line(c + Vector2(-s * 0.55, s * float(ry)), c + Vector2(-s * 0.98, s * float(ry) + 1.5), icon_col, 2.0)
		"dipper":
			draw_arc(c + Vector2(s * 0.15, 0), s * 0.62, PI * 0.5, PI * 1.5, 14, icon_col, 2.2, true)
			for ry in [-0.44, 0.0, 0.44]:
				draw_line(c + Vector2(-s * 0.52, s * float(ry)), c + Vector2(-s * 1.0, s * float(ry) - 2.0), icon_col, 2.0)
		"hazard":
			var tri := PackedVector2Array([c + Vector2(0, -s * 0.88), c + Vector2(s * 0.92, s * 0.72), c + Vector2(-s * 0.92, s * 0.72)])
			var tl := tri.duplicate(); tl.append(tri[0])
			draw_polyline(tl, icon_col, 2.2, true)
			var tri2 := PackedVector2Array([c + Vector2(0, -s * 0.38), c + Vector2(s * 0.42, s * 0.42), c + Vector2(-s * 0.42, s * 0.42)])
			var tl2 := tri2.duplicate(); tl2.append(tri2[0])
			draw_polyline(tl2, icon_col, 1.8, true)
		"horn1", "horn2", "horn3":
			var horn := PackedVector2Array([c + Vector2(-s * 0.78, -s * 0.28), c + Vector2(-s * 0.35, -s * 0.28), c + Vector2(s * 0.25, -s * 0.78), c + Vector2(s * 0.25, s * 0.78), c + Vector2(-s * 0.35, s * 0.28), c + Vector2(-s * 0.78, s * 0.28)])
			draw_colored_polygon(horn, icon_col)
			var f := ThemeDB.fallback_font
			var dg := "1" if icon_name == "horn1" else ("2" if icon_name == "horn2" else "3")
			draw_string(f, c + Vector2(s * 0.36, 4.0), dg, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, icon_col)
		"tow":
			draw_rect(Rect2(c.x - s * 0.85, c.y - s * 0.2, s * 1.15, s * 0.65), icon_col, false, 2.0)
			draw_line(c + Vector2(s * 0.3, s * 0.45), c + Vector2(s * 0.85, -s * 0.55), icon_col, 2.2)
			draw_circle(c + Vector2(-s * 0.45, s * 0.55), s * 0.22, icon_col)
			draw_circle(c + Vector2(s * 0.15, s * 0.55), s * 0.22, icon_col)
		"pin":
			draw_arc(c + Vector2(0, -s * 0.25), s * 0.50, 0.0, TAU, 18, icon_col, 2.2, true)
			draw_circle(c + Vector2(0, -s * 0.25), s * 0.18, icon_col)
			draw_line(c + Vector2(-s * 0.36, s * 0.06), c + Vector2(0, s * 0.90), icon_col, 2.2)
			draw_line(c + Vector2(s * 0.36, s * 0.06), c + Vector2(0, s * 0.90), icon_col, 2.2)
		"hide":
			draw_arc(c, s * 0.72, 0.25, PI - 0.25, 14, icon_col, 2.0, true)
			draw_arc(c, s * 0.72, PI + 0.25, TAU - 0.25, 14, icon_col, 2.0, true)
			draw_line(c + Vector2(-s * 0.72, -s * 0.68), c + Vector2(s * 0.72, s * 0.68), icon_col, 2.2)
		"cam":
			draw_rect(Rect2(c.x - s * 0.78, c.y - s * 0.45, s * 1.56, s * 1.05), icon_col, false, 2.2)
			draw_circle(c + Vector2(0, s * 0.08), s * 0.32, icon_col)
			draw_rect(Rect2(c.x - s * 0.32, c.y - s * 0.72, s * 0.64, s * 0.28), icon_col, true)
		"hb":
			draw_arc(c, s * 0.62, 0.0, TAU, 20, icon_col, 2.2, true)
			draw_line(c + Vector2(0, -s * 0.34), c + Vector2(0, s * 0.08), icon_col, 2.6)
			draw_circle(c + Vector2(0, s * 0.28), 2.0, icon_col)
			draw_arc(c, s * 0.88, -0.85, 0.85, 10, icon_col, 2.0, true)
			draw_arc(c, s * 0.88, PI - 0.85, PI + 0.85, 10, icon_col, 2.0, true)
		"wiper":
			draw_arc(c + Vector2(0, s * 0.55), s * 1.08, -PI * 0.82, -PI * 0.18, 16, icon_col, 2.2, true)
			draw_line(c + Vector2(-s * 0.62, -s * 0.35), c + Vector2(0, s * 0.55), icon_col, 2.4)
			draw_line(c + Vector2(0, s * 0.55), c + Vector2(s * 0.36, -s * 0.48), icon_col, 2.2)
		"pax":
			draw_rect(Rect2(c.x - s * 0.62, c.y - s * 0.72, s * 1.24, s * 1.32), icon_col, false, 2.2)
			draw_rect(Rect2(c.x - s * 0.42, c.y - s * 0.46, s * 0.84, s * 0.52), icon_col, false, 1.8)
			draw_circle(c + Vector2(-s * 0.32, s * 0.38), s * 0.14, icon_col)
			draw_circle(c + Vector2(s * 0.32, s * 0.38), s * 0.14, icon_col)
		"daynight":
			draw_circle(c, s * 0.36, icon_col)
			for i in range(8):
				var a: float = float(i) * TAU / 8.0
				draw_line(c + Vector2(cos(a), sin(a)) * s * 0.56, c + Vector2(cos(a), sin(a)) * s * 0.86, icon_col, 2.0)
		"sfx":
			var spk := PackedVector2Array([c + Vector2(-s * 0.72, -s * 0.25), c + Vector2(-s * 0.28, -s * 0.25), c + Vector2(s * 0.22, -s * 0.68), c + Vector2(s * 0.22, s * 0.68), c + Vector2(-s * 0.28, s * 0.25), c + Vector2(-s * 0.72, s * 0.25)])
			draw_colored_polygon(spk, icon_col)
			draw_arc(c + Vector2(s * 0.18, 0), s * 0.46, -0.75, 0.75, 10, icon_col, 2.0, true)
		"view":
			draw_rect(Rect2(c.x - s * 0.78, c.y - s * 0.45, s * 1.15, s * 0.90), icon_col, false, 2.0)
			var tri_v := PackedVector2Array([c + Vector2(s * 0.37, -s * 0.1), c + Vector2(s * 0.85, -s * 0.42), c + Vector2(s * 0.85, s * 0.42)])
			draw_colored_polygon(tri_v, icon_col)
