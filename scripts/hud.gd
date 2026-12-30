extends CanvasLayer
class_name GameHUD

## Mixed Thikana Express + Dhaka Bus Simulator 3D HUD (Godot 4.3).
## Preserves all Nano Banana touch controls with ZERO inline lambdas,
## plus adds: Trip Cash/Pax/Next-Stop bar, Weather/Mute/Menu buttons,
## Live Signal Warning, Toast Banner, Boarding Bar, Title Screen & Summary Modal.

@export var bus_path: NodePath
@export var camera_rig_path: NodePath
@export var game_manager_path: NodePath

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

@onready var gear_panel: PanelContainer = $GearPanel
@onready var gear_box: VBoxContainer = $GearPanel/VBox
@onready var horn_btn: TextureButton = $HornBtn
@onready var brake_btn: TextureButton = $Pedals/BrakeBtn
@onready var gas_btn: TextureButton = $Pedals/GasBtn

@onready var top_right: Control = $TopRight
@onready var quick_bar: Control = $QuickBar
@onready var pedals: Control = $Pedals

var _bus: BusController
var _cam_rig: BusCameraRig
var _gm: GameManager
var _gear_buttons: Dictionary = {}

# Dynamic Dhaka overlay widgets (built cleanly in code so hud.tscn stays compact)
var _trip_strip: PanelContainer
var _lbl_cash: Label
var _lbl_pax: Label
var _lbl_stop: Label
var _lbl_dist: Label
var _route_bar: ProgressBar
var _btn_weather: Button
var _btn_mute: Button
var _btn_menu: Button

var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_timer: float = 0.0

var _sig_panel: PanelContainer
var _sig_dot: ColorRect
var _sig_lbl: Label

var _board_panel: PanelContainer
var _board_lbl: Label
var _board_bar: ProgressBar

var _title_modal: Control
var _env_chips: Dictionary = {}
var _finish_modal: Control
var _fin_badge: Label
var _fin_title: Label
var _fin_stats: Label

# True multi-touch finger tracking
var _gas_touch_id: int = -1
var _brake_touch_id: int = -1
var _gas_mouse: bool = false
var _brake_mouse: bool = false
var _wheel_steer: float = 0.0
var _gauge_tick: int = 0

var _style_active_green: StyleBoxFlat
var _style_active_amber: StyleBoxFlat
var _style_active_red: StyleBoxFlat
var _style_idle: StyleBoxFlat
var _style_gear_on: StyleBoxFlat
var _style_gear_off: StyleBoxFlat
var _style_gear_panel: StyleBoxFlat
var _style_glass: StyleBoxFlat
var _style_modal: StyleBoxFlat
var _style_toast_stop: StyleBoxFlat
var _style_toast_warn: StyleBoxFlat
var _style_toast_info: StyleBoxFlat

func _ready() -> void:
	_make_styles()

	if minimap:
		minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if speedo:
		speedo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if gear_panel:
		gear_panel.add_theme_stylebox_override("panel", _style_gear_panel)

	if bus_path != NodePath(""):
		_bus = get_node_or_null(bus_path) as BusController
	if camera_rig_path != NodePath(""):
		_cam_rig = get_node_or_null(camera_rig_path) as BusCameraRig
	if game_manager_path != NodePath(""):
		_gm = get_node_or_null(game_manager_path) as GameManager

	if _bus:
		_bus.state_updated.connect(_on_bus_state_updated)

	if _gm:
		_gm.toast_requested.connect(_on_toast_requested)
		_gm.trip_state_changed.connect(_on_trip_state_changed)
		_gm.hud_metrics_updated.connect(_on_metrics_updated)

	if wheel:
		wheel.steer_changed.connect(_on_steer_changed)
		wheel.horn_pressed.connect(_on_horn_pressed)
		wheel.horn_released.connect(_on_horn_released)

	if horn_btn:
		horn_btn.gui_input.connect(_on_horn_gui_input)
	if engine_btn:
		engine_btn.pressed.connect(_on_engine_pressed)
	if cam_btn:
		cam_btn.pressed.connect(_on_cam_pressed)
		if _cam_rig and cam_lbl:
			cam_lbl.text = _cam_rig.get_mode_name()
	if light_btn:
		light_btn.pressed.connect(_on_light_pressed)
	if door_btn:
		door_btn.pressed.connect(_on_door_pressed)
	if repair_btn:
		repair_btn.pressed.connect(_on_repair_pressed)
		_apply_all_states(repair_btn, _style_idle)

	if ind_l_btn:
		ind_l_btn.pressed.connect(_on_ind_left_pressed)
	if ind_r_btn:
		ind_r_btn.pressed.connect(_on_ind_right_pressed)
	if hazard_btn:
		hazard_btn.pressed.connect(_on_hazard_pressed)
	if hb_btn:
		hb_btn.pressed.connect(_on_handbrake_pressed)
	if dipper_btn:
		dipper_btn.gui_input.connect(_on_dipper_gui_input)

	for b in [ind_l_btn, hazard_btn, ind_r_btn, dipper_btn, hb_btn]:
		if b:
			_apply_all_states(b, _style_idle)

	if gear_box:
		var order: Array[int] = [6, 5, 4, 3, 2, 1, 0] # 5, 4, 3, 2, 1, N, R
		for idx in order:
			var btn := Button.new()
			btn.text = BusController.GEARS[idx]
			btn.custom_minimum_size = Vector2(54, 34)
			btn.focus_mode = Control.FOCUS_NONE
			btn.add_theme_font_size_override("font_size", 15)
			btn.add_theme_color_override("font_color", Color(0.95, 0.99, 0.97))
			_apply_all_states(btn, _style_gear_off)
			btn.pressed.connect(_on_gear_pressed.bind(idx))
			gear_box.add_child(btn)
			_gear_buttons[idx] = btn

	if gas_btn:
		gas_btn.gui_input.connect(_on_gas_gui_input)
	if brake_btn:
		brake_btn.gui_input.connect(_on_brake_gui_input)

	_build_trip_strip()
	_build_banners_and_boarding()
	_build_title_modal()
	_build_finish_modal()

	_set_gameplay_hud_visible(false)

func _make_style(bg: Color, border: Color, radius: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	return sb

func _apply_all_states(btn: Button, sb: StyleBoxFlat) -> void:
	if btn.has_meta("sb") and btn.get_meta("sb") == sb:
		return
	btn.set_meta("sb", sb)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_stylebox_override("focus", sb)

func _make_styles() -> void:
	_style_idle = _make_style(Color(0.06, 0.08, 0.12, 0.90), Color(0.28, 0.36, 0.44, 0.85), 10)
	_style_active_green = _make_style(Color(0.05, 0.50, 0.30, 0.96), Color(0.20, 0.96, 0.58, 1.0), 10)
	_style_active_amber = _make_style(Color(0.62, 0.40, 0.04, 0.96), Color(1.0, 0.82, 0.18, 1.0), 10)
	_style_active_red = _make_style(Color(0.58, 0.10, 0.10, 0.96), Color(1.0, 0.32, 0.25, 1.0), 10)
	_style_gear_off = _make_style(Color(0.07, 0.09, 0.13, 0.88), Color(0.26, 0.32, 0.40, 0.72), 8)
	_style_gear_on = _make_style(Color(0.06, 0.60, 0.36, 0.98), Color(0.26, 0.98, 0.64, 1.0), 8)
	_style_gear_panel = _make_style(Color(0.04, 0.06, 0.09, 0.78), Color(0.16, 0.72, 0.48, 0.55), 12)
	_style_glass = _make_style(Color(0.04, 0.07, 0.12, 0.82), Color(0.24, 0.44, 0.48, 0.72), 12)
	_style_modal = _make_style(Color(0.04, 0.07, 0.12, 0.90), Color(0.18, 0.78, 0.54, 0.80), 18)
	_style_toast_stop = _make_style(Color(0.06, 0.58, 0.36, 0.94), Color(0.32, 0.98, 0.66, 1.0), 16)
	_style_toast_warn = _make_style(Color(0.76, 0.14, 0.14, 0.94), Color(1.0, 0.46, 0.46, 1.0), 16)
	_style_toast_info = _make_style(Color(0.68, 0.44, 0.06, 0.94), Color(1.0, 0.82, 0.24, 1.0), 16)

func _build_trip_strip() -> void:
	_trip_strip = PanelContainer.new()
	_trip_strip.add_theme_stylebox_override("panel", _style_glass)
	_trip_strip.position = Vector2(196.0, 12.0)
	_trip_strip.custom_minimum_size = Vector2(360.0, 76.0)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_trip_strip.add_child(v)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 14)
	v.add_child(row1)

	_lbl_cash = Label.new()
	_lbl_cash.text = "Tk 0"
	_lbl_cash.add_theme_font_size_override("font_size", 15)
	_lbl_cash.add_theme_color_override("font_color", Color(0.24, 0.94, 0.60))
	row1.add_child(_lbl_cash)

	_lbl_pax = Label.new()
	_lbl_pax.text = "PAX 0/40"
	_lbl_pax.add_theme_font_size_override("font_size", 13)
	_lbl_pax.add_theme_color_override("font_color", Color(0.99, 0.80, 0.24))
	row1.add_child(_lbl_pax)

	_lbl_stop = Label.new()
	_lbl_stop.text = "Next: Mirpur 10"
	_lbl_stop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_stop.add_theme_font_size_override("font_size", 13)
	_lbl_stop.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	row1.add_child(_lbl_stop)

	_lbl_dist = Label.new()
	_lbl_dist.text = "480m"
	_lbl_dist.add_theme_font_size_override("font_size", 13)
	_lbl_dist.add_theme_color_override("font_color", Color(0.32, 0.96, 0.66))
	row1.add_child(_lbl_dist)

	_route_bar = ProgressBar.new()
	_route_bar.custom_minimum_size = Vector2(330.0, 8.0)
	_route_bar.show_percentage = false
	_route_bar.min_value = 0.0
	_route_bar.max_value = 100.0
	v.add_child(_route_bar)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 6)
	v.add_child(row2)

	var route_lbl := Label.new()
	route_lbl.text = "Azimpur -> Mirpur 10"
	route_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	route_lbl.add_theme_font_size_override("font_size", 10)
	route_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.90))
	row2.add_child(route_lbl)

	var jam_lbl := Label.new()
	jam_lbl.name = "JamBadge"
	jam_lbl.text = "MODERATE"
	jam_lbl.add_theme_font_size_override("font_size", 10)
	jam_lbl.add_theme_color_override("font_color", Color(0.98, 0.78, 0.16))
	row2.add_child(jam_lbl)

	_btn_weather = Button.new()
	_btn_weather.text = "AUTO"
	_btn_weather.focus_mode = Control.FOCUS_NONE
	_btn_weather.custom_minimum_size = Vector2(86.0, 24.0)
	_btn_weather.add_theme_font_size_override("font_size", 10)
	_apply_all_states(_btn_weather, _style_idle)
	_btn_weather.pressed.connect(_on_weather_cycle_pressed)
	row2.add_child(_btn_weather)

	_btn_mute = Button.new()
	_btn_mute.text = "SFX"
	_btn_mute.focus_mode = Control.FOCUS_NONE
	_btn_mute.custom_minimum_size = Vector2(46.0, 24.0)
	_btn_mute.add_theme_font_size_override("font_size", 10)
	_apply_all_states(_btn_mute, _style_active_green)
	_btn_mute.pressed.connect(_on_mute_pressed)
	row2.add_child(_btn_mute)

	_btn_menu = Button.new()
	_btn_menu.text = "MENU"
	_btn_menu.focus_mode = Control.FOCUS_NONE
	_btn_menu.custom_minimum_size = Vector2(54.0, 24.0)
	_btn_menu.add_theme_font_size_override("font_size", 10)
	_apply_all_states(_btn_menu, _style_idle)
	_btn_menu.pressed.connect(_on_menu_pressed)
	row2.add_child(_btn_menu)

	add_child(_trip_strip)

func _build_banners_and_boarding() -> void:
	# Traffic Signal warning banner (top center below speedometer)
	_sig_panel = PanelContainer.new()
	_sig_panel.add_theme_stylebox_override("panel", _style_glass)
	_sig_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_sig_panel.offset_left = -150.0
	_sig_panel.offset_right = 150.0
	_sig_panel.offset_top = 160.0
	_sig_panel.offset_bottom = 196.0
	_sig_panel.visible = false
	_sig_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := HBoxContainer.new()
	sh.alignment = BoxContainer.ALIGNMENT_CENTER
	sh.add_theme_constant_override("separation", 10)
	_sig_panel.add_child(sh)
	_sig_dot = ColorRect.new()
	_sig_dot.custom_minimum_size = Vector2(14.0, 14.0)
	sh.add_child(_sig_dot)
	_sig_lbl = Label.new()
	_sig_lbl.add_theme_font_size_override("font_size", 13)
	_sig_lbl.add_theme_color_override("font_color", Color.WHITE)
	sh.add_child(_sig_lbl)
	add_child(_sig_panel)

	# Toast event banner
	_toast_panel = PanelContainer.new()
	_toast_panel.add_theme_stylebox_override("panel", _style_toast_info)
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_left = -180.0
	_toast_panel.offset_right = 180.0
	_toast_panel.offset_top = 202.0
	_toast_panel.offset_bottom = 238.0
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_lbl = Label.new()
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 13)
	_toast_lbl.add_theme_color_override("font_color", Color.WHITE)
	_toast_panel.add_child(_toast_lbl)
	add_child(_toast_panel)

	# Passenger boarding progress bar (bottom center)
	_board_panel = PanelContainer.new()
	_board_panel.add_theme_stylebox_override("panel", _style_glass)
	_board_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_board_panel.offset_left = -140.0
	_board_panel.offset_right = 140.0
	_board_panel.offset_top = -120.0
	_board_panel.offset_bottom = -62.0
	_board_panel.visible = false
	_board_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bv := VBoxContainer.new()
	bv.alignment = BoxContainer.ALIGNMENT_CENTER
	bv.add_theme_constant_override("separation", 6)
	_board_panel.add_child(bv)
	_board_lbl = Label.new()
	_board_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_board_lbl.add_theme_font_size_override("font_size", 13)
	_board_lbl.add_theme_color_override("font_color", Color(0.99, 0.88, 0.36))
	bv.add_child(_board_lbl)
	_board_bar = ProgressBar.new()
	_board_bar.custom_minimum_size = Vector2(240.0, 12.0)
	_board_bar.show_percentage = false
	bv.add_child(_board_bar)
	add_child(_board_panel)

func _build_title_modal() -> void:
	_title_modal = Control.new()
	_title_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.04, 0.08, 0.38)
	_title_modal.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_modal.add_child(center)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _style_modal)
	card.custom_minimum_size = Vector2(440.0, 0.0)
	center.add_child(card)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 20)
	m.add_theme_constant_override("margin_bottom", 20)
	card.add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	var badge := Label.new()
	badge.text = "DHAKA EDITION  •  3D MODELS + MRT LINE-6"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 11)
	badge.add_theme_color_override("font_color", Color(0.32, 0.96, 0.66))
	v.add_child(badge)

	var title := Label.new()
	title.text = "THIKANA EXPRESS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color.WHITE)
	v.add_child(title)

	var sub := Label.new()
	sub.text = "Azimpur -> New Market -> Science Lab -> Farmgate -> Agargaon -> Kazipara -> Mirpur 10"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 11)
	sub.add_theme_color_override("font_color", Color(0.78, 0.86, 0.92))
	v.add_child(sub)

	var env_lbl := Label.new()
	env_lbl.text = "WEATHER / TIME"
	env_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	env_lbl.add_theme_font_size_override("font_size", 11)
	env_lbl.add_theme_color_override("font_color", Color(0.86, 0.92, 0.96))
	v.add_child(env_lbl)

	var env_row := HBoxContainer.new()
	env_row.alignment = BoxContainer.ALIGNMENT_CENTER
	env_row.add_theme_constant_override("separation", 8)
	v.add_child(env_row)

	for env_key in DhakaRoute.ENV_ORDER:
		var eb := Button.new()
		eb.text = String(DhakaRoute.ENV_PRESETS[env_key]["label"])
		eb.focus_mode = Control.FOCUS_NONE
		eb.custom_minimum_size = Vector2(72.0, 36.0)
		_apply_all_states(eb, _style_active_green if env_key == "auto" else _style_idle)
		eb.pressed.connect(_on_env_chip_pressed.bind(env_key))
		env_row.add_child(eb)
		_env_chips[env_key] = eb

	var start_btn := Button.new()
	start_btn.text = "START TRIP"
	start_btn.focus_mode = Control.FOCUS_NONE
	start_btn.custom_minimum_size = Vector2(0.0, 48.0)
	start_btn.add_theme_font_size_override("font_size", 17)
	_apply_all_states(start_btn, _style_active_green)
	start_btn.pressed.connect(_on_start_pressed)
	v.add_child(start_btn)

	var hint := Label.new()
	hint.text = "PC: WASD Drive | Space Handbrake | H Horn | F Door | C Cam | L Light | T Weather"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color(0.72, 0.80, 0.88))
	v.add_child(hint)

	add_child(_title_modal)

func _build_finish_modal() -> void:
	_finish_modal = Control.new()
	_finish_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_finish_modal.visible = false
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.04, 0.08, 0.56)
	_finish_modal.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_finish_modal.add_child(center)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _style_modal)
	card.custom_minimum_size = Vector2(400.0, 0.0)
	center.add_child(card)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 20)
	m.add_theme_constant_override("margin_bottom", 20)
	card.add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)

	_fin_badge = Label.new()
	_fin_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fin_badge.add_theme_font_size_override("font_size", 12)
	_fin_badge.add_theme_color_override("font_color", Color(0.32, 0.96, 0.66))
	v.add_child(_fin_badge)

	_fin_title = Label.new()
	_fin_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fin_title.add_theme_font_size_override("font_size", 24)
	_fin_title.add_theme_color_override("font_color", Color.WHITE)
	v.add_child(_fin_title)

	_fin_stats = Label.new()
	_fin_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fin_stats.add_theme_font_size_override("font_size", 15)
	_fin_stats.add_theme_color_override("font_color", Color(0.92, 0.96, 0.98))
	v.add_child(_fin_stats)

	var replay_btn := Button.new()
	replay_btn.text = "PLAY AGAIN"
	replay_btn.focus_mode = Control.FOCUS_NONE
	replay_btn.custom_minimum_size = Vector2(0.0, 44.0)
	replay_btn.add_theme_font_size_override("font_size", 16)
	_apply_all_states(replay_btn, _style_active_green)
	replay_btn.pressed.connect(_on_start_pressed)
	v.add_child(replay_btn)

	add_child(_finish_modal)

func _set_gameplay_hud_visible(vis: bool) -> void:
	for n in [minimap, speedo, wheel, top_right, quick_bar, gear_panel, horn_btn, pedals, _trip_strip]:
		if n:
			n.visible = vis
	if not vis:
		if _sig_panel:
			_sig_panel.visible = false
		if _board_panel:
			_board_panel.visible = false
		if _toast_panel:
			_toast_panel.visible = false

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel:
			_toast_panel.visible = false

	if _bus == null:
		return
	var gas_on: bool = (_gas_touch_id != -1) or _gas_mouse
	var brk_on: bool = (_brake_touch_id != -1) or _brake_mouse
	_bus.set_touch_controls(1.0 if gas_on else 0.0, 1.0 if brk_on else 0.0, _wheel_steer)

# --- Clean named signal handlers (zero lambda parse risk) ---

func _on_start_pressed() -> void:
	if _gm:
		_gm.start_trip()

func _on_menu_pressed() -> void:
	if _gm:
		_gm.return_to_menu()

func _on_env_chip_pressed(env_key: String) -> void:
	if _gm:
		_gm.set_env_preset(env_key)
	_sync_env_chips(env_key)

func _on_weather_cycle_pressed() -> void:
	if _gm:
		var env_key := _gm.cycle_env()
		_sync_env_chips(env_key)

func _sync_env_chips(active_key: String) -> void:
	if _btn_weather and DhakaRoute.ENV_PRESETS.has(active_key):
		_btn_weather.text = String(DhakaRoute.ENV_PRESETS[active_key]["label"])
	for k in _env_chips.keys():
		var b: Button = _env_chips[k]
		_apply_all_states(b, _style_active_green if k == active_key else _style_idle)

func _on_mute_pressed() -> void:
	if _gm and _btn_mute:
		var is_muted := _gm.toggle_mute()
		_btn_mute.text = "OFF" if is_muted else "SFX"
		_apply_all_states(_btn_mute, _style_active_red if is_muted else _style_active_green)

func _on_trip_state_changed(state_name: String) -> void:
	if state_name == "playing":
		_title_modal.visible = false
		_finish_modal.visible = false
		_set_gameplay_hud_visible(true)
	elif state_name == "title":
		_title_modal.visible = true
		_finish_modal.visible = false
		_set_gameplay_hud_visible(false)
	elif state_name == "finished":
		_title_modal.visible = false
		_finish_modal.visible = true
		_set_gameplay_hud_visible(false)

func _on_toast_requested(msg: String, kind: String, duration: float) -> void:
	if _toast_panel == null or _toast_lbl == null:
		return
	var sb := _style_toast_info
	if kind == "stop":
		sb = _style_toast_stop
	elif kind == "warn":
		sb = _style_toast_warn
	_toast_panel.add_theme_stylebox_override("panel", sb)
	_toast_lbl.text = msg
	_toast_panel.visible = true
	_toast_timer = duration

func _on_metrics_updated(m: Dictionary) -> void:
	var mode_s: String = String(m.get("mode", "playing"))
	if mode_s == "finished":
		var crashed: bool = bool(m.get("crashed", false))
		_fin_badge.text = "BUS BREAKDOWN" if crashed else "TRIP COMPLETE"
		_fin_title.text = "Bus Heavily Damaged" if crashed else "Arrived at Mirpur 10!"
		var total_sec: int = int(m.get("trip_time", 0.0))
		var mins: int = total_sec / 60
		var secs: int = total_sec % 60
		_fin_stats.text = "Income: Tk %d\nPassengers: %d\nSafety: %d%%\nTime: %d:%02d\nViolations: %d  |  Collisions: %d" % [
			int(m.get("cash", 0)),
			int(m.get("pax_total", 0)),
			int(m.get("safety", 100)),
			mins, secs,
			int(m.get("violations", 0)),
			int(m.get("bumps", 0)),
		]
		return

	if _lbl_cash:
		_lbl_cash.text = "Tk %d" % int(m.get("cash", 0))
	if _lbl_pax:
		_lbl_pax.text = "PAX %d/40" % int(m.get("pax", 6))
	if _lbl_stop:
		_lbl_stop.text = "Next: %s" % String(m.get("next_stop_name", ""))
	if _lbl_dist:
		_lbl_dist.text = "%dm" % int(m.get("next_stop_dist", 0))
	if _route_bar:
		_route_bar.value = float(m.get("progress", 0.0)) * 100.0
	if _trip_strip and m.has("jam_label"):
		var jb := _trip_strip.find_child("JamBadge", true, false) as Label
		if jb:
			jb.text = String(m["jam_label"])
			jb.add_theme_color_override("font_color", m["jam_color"])
	if _btn_weather and m.has("env_label"):
		_btn_weather.text = String(m["env_label"])

	if minimap:
		var boarded_arr: Array[bool] = []
		if m.has("stop_boarded"):
			for v in m["stop_boarded"]:
				boarded_arr.append(bool(v))
		var t_snap: Array = m.get("traffic_snap", [])
		minimap.update_route_state(
			float(m.get("sim_time", 0.0)),
			boarded_arr,
			int(m.get("next_stop_idx", 1)),
			String(m.get("next_stop_name", "New Market")),
			int(m.get("next_stop_dist", 0)),
			t_snap,
			float(m.get("bus_s", 0.0)),
			float(m.get("bus_lat", -7.0))
		)

	if _board_panel:
		var is_b: bool = bool(m.get("boarding", false))
		_board_panel.visible = is_b
		if is_b:
			_board_lbl.text = "%s - Boarding..." % String(m.get("board_stop_name", ""))
			_board_bar.value = float(m.get("board_pct", 0.0)) * 100.0

	if _sig_panel and m.has("signal_banner"):
		var sb: Dictionary = m["signal_banner"]
		var show_s: bool = bool(sb.get("show", false))
		_sig_panel.visible = show_s
		if show_s:
			var st: String = String(sb.get("state", "green"))
			_sig_dot.color = Color(0.96, 0.22, 0.22) if st == "red" else (Color(0.98, 0.80, 0.16) if st == "yellow" else Color(0.16, 0.94, 0.46))
			_sig_lbl.text = String(sb.get("text", ""))

func _on_steer_changed(v: float) -> void:
	_wheel_steer = v

func _on_horn_pressed() -> void:
	if _bus:
		_bus.play_horn()

func _on_horn_released() -> void:
	if _bus:
		_bus.stop_horn()

func _on_horn_gui_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			horn_btn.modulate = Color(1.22, 1.12, 0.82, 1.0)
			if _bus:
				_bus.play_horn()
		else:
			horn_btn.modulate = Color.WHITE
			if _bus:
				_bus.stop_horn()
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			horn_btn.modulate = Color(1.22, 1.12, 0.82, 1.0)
			if _bus:
				_bus.play_horn()
		else:
			horn_btn.modulate = Color.WHITE
			if _bus:
				_bus.stop_horn()

func _on_engine_pressed() -> void:
	if _bus:
		_bus.toggle_engine()

func _on_cam_pressed() -> void:
	if _cam_rig and cam_lbl:
		cam_lbl.text = _cam_rig.cycle_camera()

func _on_light_pressed() -> void:
	if _bus:
		_bus.cycle_headlights()

func _on_door_pressed() -> void:
	if _bus:
		_bus.toggle_door()

func _on_repair_pressed() -> void:
	if _bus:
		_bus.reset_and_repair()

func _on_ind_left_pressed() -> void:
	if _bus:
		_bus.set_indicator(1)

func _on_ind_right_pressed() -> void:
	if _bus:
		_bus.set_indicator(2)

func _on_hazard_pressed() -> void:
	if _bus:
		_bus.set_indicator(3)

func _on_handbrake_pressed() -> void:
	if _bus:
		_bus.toggle_handbrake()

func _on_dipper_gui_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if _bus:
			_bus.set_dipper(ev.pressed)
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if _bus:
			_bus.set_dipper(ev.pressed)

func _on_gear_pressed(idx: int) -> void:
	if _bus:
		_bus.shift_gear_to(idx)

func _on_gas_gui_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed and _gas_touch_id == -1:
			_gas_touch_id = ev.index
			gas_btn.modulate = Color(1.18, 1.28, 1.18, 1.0)
		elif not ev.pressed and ev.index == _gas_touch_id:
			_gas_touch_id = -1
			gas_btn.modulate = Color.WHITE
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_gas_mouse = ev.pressed
		gas_btn.modulate = Color(1.18, 1.28, 1.18, 1.0) if ev.pressed else Color.WHITE

func _on_brake_gui_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed and _brake_touch_id == -1:
			_brake_touch_id = ev.index
			brake_btn.modulate = Color(1.28, 0.94, 0.94, 1.0)
		elif not ev.pressed and ev.index == _brake_touch_id:
			_brake_touch_id = -1
			brake_btn.modulate = Color.WHITE
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_brake_mouse = ev.pressed
		brake_btn.modulate = Color(1.28, 0.94, 0.94, 1.0) if ev.pressed else Color.WHITE

func _on_bus_state_updated(d: Dictionary) -> void:
	_gauge_tick = (_gauge_tick + 1) % 3 # redraw gauges at 20 Hz
	if speedo and _gauge_tick == 0:
		speedo.update_values(d["speed_kmh"], d["rpm"], d["gear"], d["damage"], d["engine_on"])
	if minimap and _gauge_tick == 1:
		minimap.update_bus(d["pos"], d["yaw"])

	if engine_btn:
		engine_btn.modulate = Color(1.0, 1.0, 1.0, 1.0) if d["engine_on"] else Color(0.85, 0.35, 0.35, 0.92)
	if light_btn:
		var hl: int = d["headlight_mode"]
		light_btn.modulate = Color(0.65, 0.68, 0.72, 0.82) if hl == 0 else (Color(1.08, 1.02, 0.86, 1.0) if hl == 1 else Color(1.32, 1.22, 0.72, 1.0))
	if door_btn:
		door_btn.modulate = Color(1.18, 1.32, 1.18, 1.0) if d["door_open"] else Color(0.84, 0.90, 0.92, 0.94)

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
