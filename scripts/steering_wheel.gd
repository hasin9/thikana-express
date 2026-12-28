extends Control
class_name SteeringWheelWidget

## Premium Nano Banana Steering Wheel using a rotating TextureRect child.
## - Drag anywhere on the rim to steer smoothly (-1.0 left to +1.0 right).
## - Tap the gleaming center gold horn emblem to blow the horn!

signal steer_changed(value: float)
signal horn_pressed
signal horn_released

@export var max_rotation_deg: float = 135.0
@export var return_speed: float = 6.5

var angle_rad: float = 0.0
var _steer_value: float = 0.0
var _wheel_touch_id: int = -1
var _horn_touch_id: int = -1
var _dragging_mouse: bool = false
var _pressing_horn_mouse: bool = false
var _last_angle: float = 0.0

var _wheel_tex: TextureRect
var _horn_glow: Panel

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

	_wheel_tex = TextureRect.new()
	_wheel_tex.texture = load("res://assets/ui/steering_wheel.png") as Texture2D
	_wheel_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_wheel_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_wheel_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_wheel_tex)

	_horn_glow = Panel.new()
	_horn_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_horn_glow.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.85, 0.2, 0.28)
	sb.border_color = Color(1.0, 0.88, 0.28, 0.95)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(999)
	_horn_glow.add_theme_stylebox_override("panel", sb)
	add_child(_horn_glow)

	_sync_layout()
	resized.connect(_sync_layout)

func _sync_layout() -> void:
	var c := size * 0.5
	if _wheel_tex:
		_wheel_tex.pivot_offset = c
	if _horn_glow:
		var hr := _horn_radius()
		_horn_glow.position = c - Vector2(hr, hr)
		_horn_glow.size = Vector2(hr * 2.0, hr * 2.0)

func _center() -> Vector2:
	return size * 0.5

func _radius() -> float:
	return minf(size.x, size.y) * 0.48

func _horn_radius() -> float:
	return _radius() * 0.30

func _gui_input(event: InputEvent) -> void:
	var c := _center()
	if event is InputEventScreenTouch:
		var dist: float = event.position.distance_to(c)
		if event.pressed:
			if dist <= _horn_radius() and _horn_touch_id == -1:
				_horn_touch_id = event.index
				if _horn_glow:
					_horn_glow.visible = true
				horn_pressed.emit()
				accept_event()
			elif dist <= _radius() * 1.25 and _wheel_touch_id == -1:
				_wheel_touch_id = event.index
				_last_angle = (event.position - c).angle()
				accept_event()
		else:
			if event.index == _horn_touch_id:
				_horn_touch_id = -1
				if _horn_glow:
					_horn_glow.visible = false
				horn_released.emit()
				accept_event()
			if event.index == _wheel_touch_id:
				_wheel_touch_id = -1
				accept_event()
	elif event is InputEventScreenDrag:
		if event.index == _wheel_touch_id:
			_apply_drag_angle((event.position - c).angle())
			accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var dist: float = event.position.distance_to(c)
		if event.pressed:
			if dist <= _horn_radius():
				_pressing_horn_mouse = true
				if _horn_glow:
					_horn_glow.visible = true
				horn_pressed.emit()
				accept_event()
			elif dist <= _radius() * 1.25:
				_dragging_mouse = true
				_last_angle = (event.position - c).angle()
				accept_event()
		else:
			if _pressing_horn_mouse:
				_pressing_horn_mouse = false
				if _horn_glow:
					_horn_glow.visible = false
				horn_released.emit()
			_dragging_mouse = false
	elif event is InputEventMouseMotion and _dragging_mouse:
		_apply_drag_angle((event.position - c).angle())

func _apply_drag_angle(cur_angle: float) -> void:
	var diff: float = wrapf(cur_angle - _last_angle, -PI, PI)
	_last_angle = cur_angle
	var max_r: float = deg_to_rad(max_rotation_deg)
	angle_rad = clampf(angle_rad + diff, -max_r, max_r)
	_steer_value = clampf(-angle_rad / max_r, -1.0, 1.0)
	if _wheel_tex:
		_wheel_tex.rotation = angle_rad
	steer_changed.emit(_steer_value)

func _process(delta: float) -> void:
	var active: bool = (_wheel_touch_id != -1) or _dragging_mouse
	if not active and absf(angle_rad) > 0.001:
		var max_r: float = deg_to_rad(max_rotation_deg)
		angle_rad = move_toward(angle_rad, 0.0, return_speed * delta)
		_steer_value = clampf(-angle_rad / max_r, -1.0, 1.0)
		if _wheel_tex:
			_wheel_tex.rotation = angle_rad
		steer_changed.emit(_steer_value)
