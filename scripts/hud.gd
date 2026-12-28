extends CanvasLayer
class_name GameHUD

## Mobile touch + desktop HUD for Thikana Express.

@export var bus_path: NodePath
@export var camera_rig_path: NodePath

@onready var speed_label: Label = $TopCenter/Panel/VBox/SpeedRow/SpeedValue
@onready var gear_label: Label = $TopCenter/Panel/VBox/SpeedRow/GearBadge
@onready var rpm_bar: ProgressBar = $TopCenter/Panel/VBox/RpmBar
@onready var camera_btn: Button = $TopRight/HBox/CameraBtn
@onready var reset_btn: Button = $TopRight/HBox/ResetBtn

@onready var left_btn: Button = $TouchLeft/LeftBtn
@onready var right_btn: Button = $TouchLeft/RightBtn
@onready var brake_btn: Button = $TouchRight/BrakeBtn
@onready var gas_btn: Button = $TouchRight/GasBtn

var _bus: BusController
var _camera_rig: BusCameraRig

var _steer_left: bool = false
var _steer_right: bool = false
var _gas_pressed: bool = false
var _brake_pressed: bool = false

func _ready() -> void:
	if bus_path != NodePath(""):
		_bus = get_node_or_null(bus_path) as BusController
	if camera_rig_path != NodePath(""):
		_camera_rig = get_node_or_null(camera_rig_path) as BusCameraRig

	if _bus:
		_bus.speed_changed.connect(_on_speed_changed)
		_bus.camera_mode_changed.connect(_on_camera_mode_changed)

	if camera_btn:
		camera_btn.pressed.connect(_on_camera_pressed)
		if _camera_rig:
			camera_btn.text = "CAM: " + _camera_rig.get_mode_name()

	if reset_btn:
		reset_btn.pressed.connect(_on_reset_pressed)

	# Connect press/release signals for responsive mobile touch controls
	_bind_hold(left_btn, func(v: bool) -> void: _steer_left = v)
	_bind_hold(right_btn, func(v: bool) -> void: _steer_right = v)
	_bind_hold(gas_btn, func(v: bool) -> void: _gas_pressed = v)
	_bind_hold(brake_btn, func(v: bool) -> void: _brake_pressed = v)

func _bind_hold(btn: Button, setter: Callable) -> void:
	if btn == null:
		return
	btn.button_down.connect(func() -> void: setter.call(true))
	btn.button_up.connect(func() -> void: setter.call(false))
	btn.mouse_exited.connect(func() -> void: setter.call(false))

func _process(_delta: float) -> void:
	if _bus == null:
		return
	var steer: float = (1.0 if _steer_left else 0.0) - (1.0 if _steer_right else 0.0)
	var throttle: float = 1.0 if _gas_pressed else 0.0
	var brake_val: float = 1.0 if _brake_pressed else 0.0
	_bus.set_touch_controls(throttle, brake_val, steer, false)

func _on_speed_changed(speed_kmh: float, gear: String, rpm_ratio: float) -> void:
	if speed_label:
		speed_label.text = "%03d" % int(round(speed_kmh))
	if gear_label:
		gear_label.text = gear
	if rpm_bar:
		rpm_bar.value = rpm_ratio * 100.0

func _on_camera_pressed() -> void:
	if _camera_rig:
		var mode_name: String = _camera_rig.cycle_camera()
		camera_btn.text = "CAM: " + mode_name

func _on_camera_mode_changed(mode_name: String) -> void:
	if camera_btn:
		camera_btn.text = "CAM: " + mode_name

func _on_reset_pressed() -> void:
	if _bus:
		_bus.reset_bus()
