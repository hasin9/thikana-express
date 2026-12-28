extends CanvasLayer
class_name GameHUD

## Premium Nano Banana HUD with rock-solid Android multi-touch controls.

@export var bus_path: NodePath
@export var camera_rig_path: NodePath

@onready var minimap: MinimapWidget = $Minimap
@onready var speedo: SpeedometerWidget = $Speedometer
@onready var wheel: SteeringWheelWidget = $SteeringWheel

@onready var engine_btn: TextureButton = $TopRight/EngineWrap/EngineBtn
@onready var cam_btn: TextureButton = $TopRight/CamWrap/CamBtn
@onready var cam_lbl: Label = $TopRight/CamWrap/CamLbl
@onready var light_btn: TextureButton = $TopRight/LightWrap/LightBtn
@onready var door_btn: TextureButton = $TopRight/DoorWrap/DoorBtn
@onready var repair_btn: Button = $TopRight/RepairBtn

@onready var ind_l_btn: Button = $QuickBar/IndLeftBtn
@onready var hazard_btn: Button = $QuickBar/HazardBtn
@onready var ind_r_btn: Button = $QuickBar/IndRightBtn
@onready var dipper_btn: Button = $QuickBar/DipperBtn
@onready var hb_btn: Button = $QuickBar/HandbrakeBtn

@onready var gear_box: VBoxContainer = $GearPanel/VBox
@onready var horn_btn: TextureButton = $HornBtn
@onready var brake_btn: TextureButton = $Pedals/BrakeBtn
@onready var gas_btn: TextureButton = $Pedals/GasBtn

var _bus: BusController
var _cam_rig: BusCameraRig
var _gear_buttons: Dictionary = {}

# True multi-touch states
var _gas_touch_id: int = -1
var _brake_touch_id: int = -1
var _gas_mouse: bool = false
var _brake_mouse: bool = false
var _wheel_steer: float = 0.0

var _style_active_green: StyleBoxFlat
var _style_active_amber: StyleBoxFlat
var _style_active_red: StyleBoxFlat
var _style_idle: StyleBoxFlat
var _style_gear_on: StyleBoxFlat
var _style_gear_off: StyleBoxFlat

func _ready() -> void:
	_make_styles()

	# Make display widgets pass touches straight through!
	if minimap: minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if speedo: speedo.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if bus_path != NodePath(""):
		_bus = get_node_or_null(bus_path) as BusController
	if camera_rig_path != NodePath(""):
		_cam_rig = get_node_or_null(camera_rig_path) as BusCameraRig

	if _bus:
		_bus.state_updated.connect(_on_bus_state_updated)

	# Steering wheel + center horn
	if wheel:
		wheel.steer_changed.connect(func(v: float) -> void: _wheel_steer = v)
		wheel.horn_pressed.connect(func() -> void: if _bus: _bus.play_horn())
		wheel.horn_released.connect(func() -> void: if _bus: _bus.stop_horn())

	# Dedicated horn TextureButton (multi-touch safe)
	if horn_btn:
		horn_btn.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventScreenTouch:
				if ev.pressed:
					horn_btn.modulate = Color(1.2, 1.1, 0.85, 1.0)
					if _bus: _bus.play_horn()
				else:
					horn_btn.modulate = Color.WHITE
					if _bus: _bus.stop_horn()
			elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
				if ev.pressed:
					horn_btn.modulate = Color(1.2, 1.1, 0.85, 1.0)
					if _bus: _bus.play_horn()
				else:
					horn_btn.modulate = Color.WHITE
					if _bus: _bus.stop_horn()
		)

	# Premium Nano Banana TextureButton toggles
	if engine_btn:
		engine_btn.pressed.connect(func() -> void: if _bus: _bus.toggle_engine())
	if cam_btn:
		cam_btn.pressed.connect(_on_cam_pressed)
		if _cam_rig and cam_lbl:
			cam_lbl.text = _cam_rig.get_mode_name()
	if light_btn:
		light_btn.pressed.connect(func() -> void: if _bus: _bus.cycle_headlights())
	if door_btn:
		door_btn.pressed.connect(func() -> void: if _bus: _bus.toggle_door())
	if repair_btn:
		repair_btn.pressed.connect(func() -> void: if _bus: _bus.reset_and_repair())
		_apply_all_states(repair_btn, _style_idle)

	# QuickBar controls
	if ind_l_btn: ind_l_btn.pressed.connect(func() -> void: if _bus: _bus.set_indicator(1))
	if ind_r_btn: ind_r_btn.pressed.connect(func() -> void: if _bus: _bus.set_indicator(2))
	if hazard_btn: hazard_btn.pressed.connect(func() -> void: if _bus: _bus.set_indicator(3))
	if hb_btn: hb_btn.pressed.connect(func() -> void: if _bus: _bus.toggle_handbrake())

	# Dipper (hold to flash high beams — multi-touch safe!)
	if dipper_btn:
		dipper_btn.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventScreenTouch:
				if _bus: _bus.set_dipper(ev.pressed)
			elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
				if _bus: _bus.set_dipper(ev.pressed)
		)

	for b in [ind_l_btn, hazard_btn, ind_r_btn, dipper_btn, hb_btn]:
		if b:
			_apply_all_states(b, _style_idle)

	# Build real Gear Selector buttons (5 down to R)
	if gear_box:
		var order := [6, 5, 4, 3, 2, 1, 0] # 5, 4, 3, 2, 1, N, R
		for idx in order:
			var btn := Button.new()
			btn.text = BusController.GEARS[idx]
			btn.custom_minimum_size = Vector2(54, 34)
			btn.focus_mode = Control.FOCUS_NONE
			btn.add_theme_font_size_override("font_size", 15)
			btn.add_theme_color_override("font_color", Color(0.95, 0.98, 0.96))
			_apply_all_states(btn, _style_gear_off)
			var g_idx: int = idx
			btn.pressed.connect(func() -> void: if _bus: _bus.shift_gear_to(g_idx))
			gear_box.add_child(btn)
			_gear_buttons[idx] = btn

	# Rock-solid multi-touch GAS & BRAKE pedals (NO mouse_exited bugs!)
	if gas_btn:
		gas_btn.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventScreenTouch:
				if ev.pressed and _gas_touch_id == -1:
					_gas_touch_id = ev.index
					gas_btn.modulate = Color(1.18, 1.25, 1.18, 1.0)
				elif not ev.pressed and ev.index == _gas_touch_id:
					_gas_touch_id = -1
					gas_btn.modulate = Color.WHITE
			elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
				_gas_mouse = ev.pressed
				gas_btn.modulate = Color(1.18, 1.25, 1.18, 1.0) if ev.pressed else Color.WHITE
		)
	if brake_btn:
		brake_btn.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventScreenTouch:
				if ev.pressed and _brake_touch_id == -1:
					_brake_touch_id = ev.index
					brake_btn.modulate = Color(1.25, 0.95, 0.95, 1.0)
				elif not ev.pressed and ev.index == _brake_touch_id:
					_brake_touch_id = -1
					brake_btn.modulate = Color.WHITE
			elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
				_brake_mouse = ev.pressed
				brake_btn.modulate = Color(1.25, 0.95, 0.95, 1.0) if ev.pressed else Color.WHITE
		)

func _make_style(bg: Color, border: Color, radius: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	return sb

func _apply_all_states(btn: Button, sb: StyleBoxFlat) -> void:
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_stylebox_override("focus", sb)

func _make_styles() -> void:
	_style_idle = _make_style(Color(0.06, 0.08, 0.11, 0.88), Color(0.32, 0.38, 0.44, 0.80), 10)
	_style_active_green = _make_style(Color(0.06, 0.48, 0.30, 0.95), Color(0.20, 0.95, 0.58, 1.0), 10)
	_style_active_amber = _make_style(Color(0.62, 0.40, 0.04, 0.96), Color(1.0, 0.82, 0.18, 1.0), 10)
	_style_active_red = _make_style(Color(0.58, 0.10, 0.10, 0.95), Color(1.0, 0.32, 0.25, 1.0), 10)
	_style_gear_off = _make_style(Color(0.07, 0.09, 0.12, 0.86), Color(0.28, 0.33, 0.40, 0.65), 8)
	_style_gear_on = _make_style(Color(0.06, 0.58, 0.35, 0.98), Color(0.26, 0.98, 0.64, 1.0), 8)

func _process(_delta: float) -> void:
	if _bus == null:
		return
	var gas_on: bool = (_gas_touch_id != -1) or _gas_mouse
	var brk_on: bool = (_brake_touch_id != -1) or _brake_mouse
	_bus.set_touch_controls(1.0 if gas_on else 0.0, 1.0 if brk_on else 0.0, _wheel_steer)

func _on_cam_pressed() -> void:
	if _cam_rig and cam_lbl:
		cam_lbl.text = _cam_rig.cycle_camera()

func _on_bus_state_updated(d: Dictionary) -> void:
	if speedo:
		speedo.update_values(d["speed_kmh"], d["rpm"], d["gear"], d["damage"], d["engine_on"])
	if minimap:
		minimap.update_bus(d["pos"], d["yaw"])

	if engine_btn:
		engine_btn.modulate = Color(1.0, 1.0, 1.0, 1.0) if d["engine_on"] else Color(0.85, 0.35, 0.35, 0.92)
	if light_btn:
		var hl: int = d["headlight_mode"]
		light_btn.modulate = Color(0.65, 0.68, 0.72, 0.82) if hl == 0 else (Color(1.05, 1.0, 0.85, 1.0) if hl == 1 else Color(1.3, 1.2, 0.75, 1.0))
	if door_btn:
		door_btn.modulate = Color(1.15, 1.28, 1.15, 1.0) if d["door_open"] else Color(0.82, 0.88, 0.90, 0.92)

	if ind_l_btn:
		var on_l: bool = (d["indicator_mode"] == 1 or d["indicator_mode"] == 3) and d["blink_on"]
		_apply_all_states(ind_l_btn, _style_active_amber if on_l else _style_idle)
	if ind_r_btn:
		var on_r: bool = (d["indicator_mode"] == 2 or d["indicator_mode"] == 3) and d["blink_on"]
		_apply_all_states(ind_r_btn, _style_active_amber if on_r else _style_idle)
	if hazard_btn:
		_apply_all_states(hazard_btn, _style_active_red if d["indicator_mode"] == 3 else _style_idle)
	if dipper_btn:
		_apply_all_states(dipper_btn, _style_active_amber if d["dipper"] else _style_idle)
	if hb_btn:
		_apply_all_states(hb_btn, _style_active_red if d["handbrake"] else _style_idle)

	var active_g: int = d["gear_index"]
	for idx in _gear_buttons.keys():
		var btn: Button = _gear_buttons[idx]
		_apply_all_states(btn, _style_gear_on if idx == active_g else _style_gear_off)
