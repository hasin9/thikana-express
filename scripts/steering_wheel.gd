extends Control
class_name SteeringWheelWidget

## Premium Nano Banana textured Steering Wheel with true Android multi-touch.
## - Drag/rotate rim with thumb to steer smoothly (-1.0 left to +1.0 right).
## - Tap the gleaming center gold horn emblem to blow the horn!

signal steer_changed(value: float)
signal horn_pressed
signal horn_released

@export var max_rotation_deg: float = 135.0
@export var return_speed: float = 6.0

const WHEEL_TEX := preload("res://assets/ui/steering_wheel.png")

var angle_rad: float = 0.0
var _steer_value: float = 0.0
var _wheel_touch_id: int = -1
var _horn_touch_id: int = -1
var _dragging_mouse: bool = false
var _pressing_horn_mouse: bool = false
var _last_angle: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

func _center() -> Vector2:
	return size * 0.5

func _radius() -> float:
	return minf(size.x, size.y) * 0.48

func _horn_radius() -> float:
	return _radius() * 0.30

func _gui_input(event: InputEvent) -> void:
	var c := _center()
	if event is InputEventScreenTouch:
		var dist := event.position.distance_to(c)
		if event.pressed:
			if dist <= _horn_radius() and _horn_touch_id == -1:
				_horn_touch_id = event.index
				horn_pressed.emit()
				queue_redraw()
				accept_event()
			elif dist <= _radius() * 1.25 and _wheel_touch_id == -1:
				_wheel_touch_id = event.index
				_last_angle = (event.position - c).angle()
				accept_event()
		else:
			if event.index == _horn_touch_id:
				_horn_touch_id = -1
				horn_released.emit()
				queue_redraw()
				accept_event()
			if event.index == _wheel_touch_id:
				_wheel_touch_id = -1
				accept_event()
	elif event is InputEventScreenDrag:
		if event.index == _wheel_touch_id:
			var cur := (event.position - c).angle()
			var diff := wrapf(cur - _last_angle, -PI, PI)
			_last_angle = cur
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
				_pressing_horn_mouse = true
				horn_pressed.emit()
				queue_redraw()
				accept_event()
			elif dist <= _radius() * 1.25:
				_dragging_mouse = true
				_last_angle = (event.position - c).angle()
				accept_event()
		else:
			if _pressing_horn_mouse:
				_pressing_horn_mouse = false
				horn_released.emit()
				queue_redraw()
			_dragging_mouse = false
	elif event is InputEventMouseMotion and _dragging_mouse:
		var cur := (event.position - c).angle()
		var diff := wrapf(cur - _last_angle, -PI, PI)
		_last_angle = cur
		var max_r := deg_to_rad(max_rotation_deg)
		angle_rad = clampf(angle_rad + diff, -max_r, max_r)
		_steer_value = clampf(-angle_rad / max_r, -1.0, 1.0)
		steer_changed.emit(_steer_value)
		queue_redraw()

func _process(delta: float) -> void:
	var active := (_wheel_touch_id != -1) or _dragging_mouse
	if not active and absf(angle_rad) > 0.001:
		var max_r := deg_to_rad(max_rotation_deg)
		angle_rad = move_toward(angle_rad, 0.0, return_speed * delta)
		_steer_value = clampf(-angle_rad / max_r, -1.0, 1.0)
		steer_changed.emit(_steer_value)
		queue_redraw()

func _draw() -> void:
	var c := _center()
	var s := minf(size.x, size.y)
	var half := s * 0.5
	var horn_active := (_horn_touch_id != -1) or _pressing_horn_mouse

	draw_set_transform(c, angle_rad, Vector2.ONE)
	draw_texture_rect(WHEEL_TEX, Rect2(-half, -half, s, s), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if horn_active:
		draw_circle(c, _horn_radius(), Color(1.0, 0.85, 0.2, 0.35))
		draw_arc(c, _horn_radius(), 0, TAU, 32, Color(1.0, 0.88, 0.28, 0.95), 3.0, true)
