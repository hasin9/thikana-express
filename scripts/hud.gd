extends CanvasLayer
class_name GameHUD

## Premium Mobile Bus Simulator HUD for Thikana Express.

@export var bus_path: NodePath
@export var camera_rig_path: NodePath

@onready var minimap: MinimapWidget = $Minimap
@onready var speedo: SpeedometerWidget = $Speedometer
@onready var wheel: SteeringWheelWidget = $SteeringWheel

@onready var engine_btn: Button = $TopRight/HBox/EngineBtn
@onready var cam_btn: Button = $TopRight/HBox/CamBtn
@onready var repair_btn: Button = $TopRight/HBox/RepairBtn

@onready var ind_l_btn: Button = $QuickBar/HBox/IndLeftBtn
@onready var hazard_btn: Button = $QuickBar/HBox/HazardBtn
@onready var ind_r_btn: Button = $QuickBar/HBox/IndRightBtn
@onready var light_btn: Button = $QuickBar/HBox/LightBtn
@onready var dipper_btn: Button = $QuickBar/HBox/DipperBtn
@onready var door_btn: Button = $QuickBar/HBox/DoorBtn
@onready var hb_btn: Button = $QuickBar/HBox/HandbrakeBtn

@onready var gear_box: VBoxContainer = $GearPanel/VBox
@onready var brake_btn: Button = $Pedals/BrakeBtn
@onready var gas_btn: Button = $Pedals/GasBtn

var _bus: BusController
var _cam_rig: BusCameraRig
var _gear_buttons: Dictionary = {}

var _gas_held: bool = false
var _brake_held: bool = false
var _wheel_steer: float = 0.0

var _style_active_green: StyleBoxFlat
var _style_active_amber: StyleBoxFlat
var _style_active_red: StyleBoxFlat
var _style_idle: StyleBoxFlat
var _style_gear_on: StyleBoxFlat
var _style_gear_off: StyleBoxFlat

func _ready() -> void:
	_make_styles()

	if bus_path != NodePath(""):
		_bus = get_node_or_null(bus_path) as BusController
	if camera_rig_path != NodePath(""):
		_cam_rig = get_node_or_null(camera_rig_path) as BusCameraRig

	if _bus:
		_bus.state_updated.connect(_on_bus_state_updated)

	# Steering wheel & center horn
	if wheel:
		wheel.steer_changed.connect(func(v: float) -> void: _wheel_steer = v)
		wheel.horn_pressed.connect(func() -> void: if _bus: _bus.play_horn())
		wheel.horn_released.connect(func() -> void: if _bus: _bus.stop_horn())

	# Top-right actions
	if engine_btn:
		engine_btn.pressed.connect(func() -> void: if _bus: _bus.toggle_engine())
	if cam_btn:
		cam_btn.pressed.connect(_on_cam_pressed)
		if _cam_rig:
			cam_btn.text = "CAM: " + _cam_rig.get_mode_name()
	if repair_btn:
		repair_btn.pressed.connect(func() -> void: if _bus: _bus.reset_and_repair())

	# Quick bar toggles
	if ind_l_btn: ind_l_btn.pressed.connect(func() -> void: if _bus: _bus.set_indicator(1))
	if ind_r_btn: ind_r_btn.pressed.connect(func() -> void: if _bus: _bus.set_indicator(2))
	if hazard_btn: hazard_btn.pressed.connect(func() -> void: if _bus: _bus.set_indicator(3))
	if light_btn: light_btn.pressed.connect(func() -> void: if _bus: _bus.cycle_headlights())
	if dipper_btn:
		dipper_btn.button_down.connect(func() -> void: if _bus: _bus.set_dipper(true))
		dipper_btn.button_up.connect(func() -> void: if _bus: _bus.set_dipper(false))
		dipper_btn.mouse_exited.connect(func() -> void: if _bus: _bus.set_dipper(false))
	if door_btn: door_btn.pressed.connect(func() -> void: if _bus: _bus.toggle_door())
	if hb_btn: hb_btn.pressed.connect(func() -> void: if _bus: _bus.toggle_handbrake())

	# Build real gear selector buttons (5 down to R)
	if gear_box:
		var order := [6, 5, 4, 3, 2, 1, 0] # 5,4,3,2,1,N,R
		for idx in order:
			var label_txt: String = BusController.GEARS[idx]
			var btn := Button.new()
			btn.text = label_txt
			btn.custom_minimum_size = Vector2(54, 36)
			btn.focus_mode = Control.FOCUS_NONE
			btn.add_theme_font_size_override("font_size", 15)
			btn.add_theme_stylebox_override("normal", _style_gear_off)
			var g_idx: int = idx
			btn.pressed.connect(func() -> void: if _bus: _bus.shift_gear_to(g_idx))
			gear_box.add_child(btn)
			_gear_buttons[idx] = btn

	# Pedals (Gas & Pure Brake)
	_bind_hold(gas_btn, func(v: bool) -> void: _gas_held = v)
	_bind_hold(brake_btn, func(v: bool) -> void: _brake_held = v)

	for b in [engine_btn, cam_btn, repair_btn, ind_l_btn, hazard_btn, ind_r_btn, light_btn, dipper_btn, door_btn, hb_btn]:
		if b:
			b.add_theme_stylebox_override("normal", _style_idle)

func _make_style(bg: Color, border: Color, radius: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	return sb

func _make_styles() -> void:
	_style_idle = _make_style(Color(0.07, 0.09, 0.12, 0.84), Color(0.32, 0.38, 0.44, 0.72), 10)
	_style_active_green = _make_style(Color(0.06, 0.48, 0.30, 0.92), Color(0.20, 0.92, 0.58, 0.95), 10)
	_style_active_amber = _make_style(Color(0.58, 0.38, 0.04, 0.94), Color(1.0, 0.80, 0.18, 0.98), 10)
	_style_active_red = _make_style(Color(0.55, 0.10, 0.10, 0.92), Color(1.0, 0.32, 0.25, 0.95), 10)
	_style_gear_off = _make_style(Color(0.08, 0.10, 0.13, 0.82), Color(0.28, 0.32, 0.38, 0.6), 8)
	_style_gear_on = _make_style(Color(0.08, 0.56, 0.34, 0.96), Color(0.25, 0.96, 0.62, 1.0), 8)

func _bind_hold(btn: Button, setter: Callable) -> void:
	if btn == null:
		return
	btn.button_down.connect(func() -> void: setter.call(true))
	btn.button_up.connect(func() -> void: setter.call(false))
	btn.mouse_exited.connect(func() -> void: setter.call(false))

func _process(_delta: float) -> void:
	if _bus == null:
		return
	var throttle := 1.0 if _gas_held else 0.0
	var brake_v := 1.0 if _brake_held else 0.0
	_bus.set_touch_controls(throttle, brake_v, _wheel_steer)

func _on_cam_pressed() -> void:
	if _cam_rig and cam_btn:
		cam_btn.text = "CAM: " + _cam_rig.cycle_camera()

func _on_bus_state_updated(d: Dictionary) -> void:
	if speedo:
		speedo.update_values(d["speed_kmh"], d["rpm"], d["gear"], d["damage"], d["engine_on"])
	if minimap:
		minimap.update_bus(d["pos"], d["yaw"])

	if engine_btn:
		engine_btn.text = "ENGINE ON" if d["engine_on"] else "START ENG"
		engine_btn.add_theme_stylebox_override("normal", _style_active_green if d["engine_on"] else _style_active_red)

	if ind_l_btn:
		var on_l: bool = (d["indicator_mode"] == 1 or d["indicator_mode"] == 3) and d["blink_on"]
		ind_l_btn.add_theme_stylebox_override("normal", _style_active_amber if on_l else _style_idle)
	if ind_r_btn:
		var on_r: bool = (d["indicator_mode"] == 2 or d["indicator_mode"] == 3) and d["blink_on"]
		ind_r_btn.add_theme_stylebox_override("normal", _style_active_amber if on_r else _style_idle)
	if hazard_btn:
		hazard_btn.add_theme_stylebox_override("normal", _style_active_red if d["indicator_mode"] == 3 else _style_idle)

	if light_btn:
		var hl: int = d["headlight_mode"]
		light_btn.text = "LIGHT OFF" if hl == 0 else ("LOW BEAM" if hl == 1 else "HIGH BEAM")
		light_btn.add_theme_stylebox_override("normal", _style_active_amber if hl > 0 else _style_idle)

	if dipper_btn:
		dipper_btn.add_theme_stylebox_override("normal", _style_active_amber if d["dipper"] else _style_idle)

	if door_btn:
		door_btn.text = "DOOR OPEN" if d["door_open"] else "DOOR"
		door_btn.add_theme_stylebox_override("normal", _style_active_green if d["door_open"] else _style_idle)

	if hb_btn:
		hb_btn.add_theme_stylebox_override("normal", _style_active_red if d["handbrake"] else _style_idle)

	var active_g: int = d["gear_index"]
	for idx in _gear_buttons.keys():
		var btn: Button = _gear_buttons[idx]
		btn.add_theme_stylebox_override("normal", _style_gear_on if idx == active_g else _style_gear_off)
