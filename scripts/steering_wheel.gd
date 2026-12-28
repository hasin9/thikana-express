extends Control
class_name SteeringWheelWidget

## Premium custom-drawn interactive Bus Steering Wheel.
## - Drag/rotate the rim to steer smoothly (-1.0 left to +1.0 right).
## - Tap the center hub pad to blow the horn!

signal steer_changed(value: float)
signal horn_pressed
signal horn_released

@export var max_rotation_deg: float = 135.0
@export var return_speed: float = 5.5

var angle_rad: float = 0.0
var _steer_value: float = 0.0
var _dragging_wheel: bool = false
var _pressing_horn: bool = false
var _touch_id: int = -1
var _horn_touch_id: int = -1
var _last_pointer_angle: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

func _center() -> Vector2:
	return size * 0.5

func _radius() -> float:
	return minf(size.x, size.y) * 0.44

func _horn_radius() -> float:
	return _radius() * 0.36

func _gui_input(event: InputEvent) -> void:
	var c := _center()
	if event is InputEventScreenTouch:
		var dist := event.position.distance_to(c)
		if event.pressed:
			if dist <= _horn_radius() and _horn_touch_id == -1:
				_horn_touch_id = event.index
				_pressing_horn = true
				horn_pressed.emit()
				queue_redraw()
				accept_event()
			elif dist <= _radius() * 1.35 and _touch_id == -1:
				_touch_id = event.index
				_dragging_wheel = true
				_last_pointer_angle = (event.position - c).angle()
				accept_event()
		else:
			if event.index == _horn_touch_id:
				_horn_touch_id = -1
				_pressing_horn = false
				horn_released.emit()
				queue_redraw()
			if event.index == _touch_id:
				_touch_id = -1
				_dragging_wheel = false
	elif event is InputEventScreenDrag:
		if event.index == _touch_id and _dragging_wheel:
			var cur := (event.position - c).angle()
			var diff := wrapf(cur - _last_pointer_angle, -PI, PI)
			_last_pointer_angle = cur
			var max_r := deg_to_rad(max_rotation_deg)
			angle_rad = clampf(angle_rad + diff, -max_r, max_r)
			_steer_value = clampf(-angle_rad / max_r, -1.0, 1.0)
			steer_changed.emit(_steer_value)
			queue_redraw()
			accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var dist := event.position.distance_to(c)
		if event.pressed:
			if dist <= _horn_radius():
				_pressing_horn = true
				horn_pressed.emit()
				queue_redraw()
			elif dist <= _radius() * 1.35:
				_dragging_wheel = true
				_last_pointer_angle = (event.position - c).angle()
		else:
			if _pressing_horn:
				_pressing_horn = false
				horn_released.emit()
				queue_redraw()
			_dragging_wheel = false
	elif event is InputEventMouseMotion and _dragging_wheel:
		var cur := (event.position - c).angle()
		var diff := wrapf(cur - _last_pointer_angle, -PI, PI)
		_last_pointer_angle = cur
		var max_r := deg_to_rad(max_rotation_deg)
		angle_rad = clampf(angle_rad + diff, -max_r, max_r)
		_steer_value = clampf(-angle_rad / max_r, -1.0, 1.0)
		steer_changed.emit(_steer_value)
		queue_redraw()

func _process(delta: float) -> void:
	if not _dragging_wheel and absf(angle_rad) > 0.001:
		var max_r := deg_to_rad(max_rotation_deg)
		angle_rad = move_toward(angle_rad, 0.0, return_speed * delta)
		_steer_value = clampf(-angle_rad / max_r, -1.0, 1.0)
		steer_changed.emit(_steer_value)
		queue_redraw()

func _draw() -> void:
	var c := _center()
	var r := _radius()

	# Soft translucent drop shadow behind wheel
	draw_circle(c + Vector2(0, 4), r + 10.0, Color(0, 0, 0, 0.35))

	# Outer leather grip ring
	draw_arc(c, r, 0, TAU, 48, Color(0.11, 0.12, 0.14, 0.96), 20.0, true)
	draw_arc(c, r, 0, TAU, 48, Color(0.24, 0.27, 0.31, 0.65), 14.0, true)
	draw_arc(c, r + 9.0, 0, TAU, 48, Color(0.45, 0.50, 0.56, 0.35), 2.0, true)

	# Rotating elements (top stripe + 3 brushed metal spokes + grip notches)
	var a := angle_rad
	var spoke_angles := [a, a + PI, a + PI * 0.5]
	for ang in spoke_angles:
		var p1 := c + Vector2(cos(ang), sin(ang)) * (_horn_radius() * 0.85)
		var p2 := c + Vector2(cos(ang), sin(ang)) * (r - 6.0)
		draw_line(p1, p2, Color(0.18, 0.20, 0.23, 0.98), 22.0, true)
		draw_line(p1, p2, Color(0.62, 0.68, 0.74, 0.85), 6.0, true)

	# Emerald Thikana Express center-top marker stripe on rim
	var top_ang := a - PI * 0.5
	draw_arc(c, r, top_ang - 0.10, top_ang + 0.10, 10, Color(0.08, 0.82, 0.50, 1.0), 16.0, true)

	# Side thumb grips
	for side_ang in [a - 0.22, a + 0.22, a + PI - 0.22, a + PI + 0.22]:
		draw_arc(c, r - 2.0, side_ang - 0.08, side_ang + 0.08, 6, Color(0.07, 0.08, 0.09, 0.95), 22.0, true)

	# Center Horn Pad (gleaming metallic ring + glowing horn button)
	var hr := _horn_radius()
	var pad_color := Color(0.95, 0.72, 0.12, 0.98) if _pressing_horn else Color(0.13, 0.15, 0.18, 0.98)
	var ring_color := Color(1.0, 0.85, 0.25, 1.0) if _pressing_horn else Color(0.08, 0.78, 0.48, 0.95)
	draw_circle(c, hr + 3.0, ring_color)
	draw_circle(c, hr, pad_color)
	draw_arc(c, hr - 5.0, 0, TAU, 32, Color(1, 1, 1, 0.18), 1.5, true)

	# Crisp stylized horn icon + label in center
	var icon_col := Color(0.1, 0.1, 0.1, 1.0) if _pressing_horn else Color(0.96, 0.98, 0.96, 0.95)
	# Horn bell polygon
	var bell := PackedVector2Array([
		c + Vector2(-13, -4),
		c + Vector2(-3, -4),
		c + Vector2(8, -11),
		c + Vector2(8, 11),
		c + Vector2(-3, 4),
		c + Vector2(-13, 4),
	])
	draw_colored_polygon(bell, icon_col)
	# Sound wave arcs
	draw_arc(c + Vector2(9, 0), 5.0, -0.7, 0.7, 8, icon_col, 2.0, true)
	draw_arc(c + Vector2(9, 0), 9.5, -0.65, 0.65, 8, icon_col, 2.0, true)
