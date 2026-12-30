extends CanvasLayer
class_name GameHUD

## Custom Thikana Express GREEN Hexagonal Touch Controller UI (exact match to Image 2!)
## - NO radio button!
## - Top-left: Pause II + clock pill, 3x3 hexagonal utility grid, <- / -> indicators, bottom-left steering wheel
## - Top-right: Emerald-framed GPS Minimap w/ +/- zoom, 3x3 hexagonal bus controls, D / R toggle, metallic pedals
## - Bottom-center: Sleek dark-green digital dashboard bar (D1 | 000 KM/H | Tk | PAX | Health | Fuel)
## - Clean named signal handlers (ZERO inline lambdas!)

@export var bus_path: NodePath
@export var camera_rig_path: NodePath
@export var game_manager_path: NodePath

@onready var minimap: MinimapWidget = $Minimap
@onready var speedo: SpeedometerWidget = $Speedometer
@onready var wheel: SteeringWheelWidget = $SteeringWheel
@onready var top_right: Control = $TopRight
@onready var quick_bar: Control = $QuickBar
@onready var gear_panel: PanelContainer = $GearPanel
@onready var horn_btn: TextureButton = $HornBtn
@onready var pedals: Control = $Pedals
@onready var brake_btn: TextureButton = $Pedals/BrakeBtn
@onready var gas_btn: TextureButton = $Pedals/GasBtn

var _bus: BusController
var _cam_rig: BusCameraRig
var _gm: GameManager

var _hex_script: Script
var _ui_group: Array[Control] = []
var _hud_hidden: bool = false

# Dynamic Thikana Express green controller widgets
var _clock_lbl: Label
var _btn_tow: HexButton
var _btn_hide: HexButton
var _btn_pin: HexButton
var _btn_light: HexButton
var _btn_hazard: HexButton
var _btn_dipper: HexButton
var _btn_horn1: HexButton
var _btn_horn2: HexButton
var _btn_horn3: HexButton
var _btn_left: HexButton
var _btn_right: HexButton

var _btn_pax: HexButton
var _btn_engine: HexButton
var _btn_cam: HexButton
var _btn_hb: HexButton
var _btn_wiper: HexButton
var _btn_view: HexButton
var _btn_env: HexButton
var _btn_sfx: HexButton
var _btn_drive: HexButton
var _btn_rev: HexButton
var _btn_zoom_p: Button
var _btn_zoom_m: Button

var _dash_bar: PanelContainer
var _lbl_gear: Label
var _lbl_speed: Label
var _lbl_cash: Label
var _lbl_pax: Label
var _lbl_hp: Label
var _lbl_fuel: Label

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

var _gas_touch_id: int = -1
var _brake_touch_id: int = -1
var _gas_mouse: bool = false
var _brake_mouse: bool = false
var _wheel_steer: float = 0.0
var _gauge_tick: int = 0
var _is_reverse: bool = false
var _active_style: StyleBoxFlat
var _idle_style: StyleBoxFlat
var _style_modal: StyleBoxFlat
var _style_toast_stop: StyleBoxFlat
var _style_toast_warn: StyleBoxFlat
var _style_toast_info: StyleBoxFlat

func _make_style(bg: Color, border: Color, rad: int = 10, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg; sb.border_color = border
	sb.set_border_width_all(bw); sb.set_corner_radius_all(rad)
	return sb

func _apply_all(btn: Button, sb: StyleBoxFlat) -> void:
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_stylebox_override("focus", sb)

func _make_hex(icon: String, sz: Vector2, c_mode: String = "hex", lbl: String = "") -> HexButton:
	var b := Control.new()
	b.set_script(_hex_script)
	b.custom_minimum_size = sz
	b.size = sz
	b.set("icon_name", icon)
	b.set("corner_mode", c_mode)
	b.set("label_text", lbl)
	return b as HexButton

func _ready() -> void:
	_hex_script = load("res://scripts/hex_button.gd") as Script
	_active_style = _make_style(Color(0.06, 0.42, 0.22, 0.96), Color(0.18, 0.94, 0.48, 1.0), 10)
	_idle_style = _make_style(Color(0.04, 0.08, 0.06, 0.88), Color(0.18, 0.56, 0.34, 0.72), 10)
	_style_modal = _make_style(Color(0.04, 0.08, 0.06, 0.92), Color(0.18, 0.86, 0.46, 0.90), 18)
	_style_toast_stop = _make_style(Color(0.05, 0.48, 0.26, 0.94), Color(0.26, 0.96, 0.56, 1.0), 14)
	_style_toast_warn = _make_style(Color(0.68, 0.14, 0.12, 0.94), Color(1.0, 0.46, 0.42, 1.0), 14)
	_style_toast_info = _make_style(Color(0.56, 0.38, 0.06, 0.94), Color(1.0, 0.82, 0.24, 1.0), 14)

	if bus_path != NodePath(""): _bus = get_node_or_null(bus_path) as BusController
	if camera_rig_path != NodePath(""): _cam_rig = get_node_or_null(camera_rig_path) as BusCameraRig
	if game_manager_path != NodePath(""): _gm = get_node_or_null(game_manager_path) as GameManager

	# Hide legacy scene HUD chrome replaced by our custom Thikana Express green layout!
	for old_n in [speedo, top_right, quick_bar, gear_panel, horn_btn]:
		if old_n: old_n.visible = false

	# Reposition Minimap to TOP-RIGHT matching Image 2!
	if minimap:
		minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		minimap.offset_left = -214.0
		minimap.offset_right = -14.0
		minimap.offset_top = 12.0
		minimap.offset_bottom = 136.0
		_ui_group.append(minimap)

	if wheel:
		wheel.steer_changed.connect(_on_steer_changed)
		wheel.horn_pressed.connect(_on_horn_pressed)
		wheel.horn_released.connect(_on_horn_released)
		_ui_group.append(wheel)

	if gas_btn: gas_btn.gui_input.connect(_on_gas_gui_input)
	if brake_btn: brake_btn.gui_input.connect(_on_brake_gui_input)
	if pedals:
		pedals.offset_left = -226.0
		pedals.offset_right = -14.0
		pedals.offset_top = -182.0
		pedals.offset_bottom = -12.0
		_ui_group.append(pedals)

	if _bus: _bus.state_updated.connect(_on_bus_state_updated)
	if _gm:
		_gm.toast_requested.connect(_on_toast_requested)
		_gm.trip_state_changed.connect(_on_trip_state_changed)
		_gm.hud_metrics_updated.connect(_on_metrics_updated)

	_build_left_cluster()
	_build_right_cluster()
	_build_bottom_dash_bar()
	_build_banners_and_boarding()
	_build_title_modal()
	_build_finish_modal()
	_set_gameplay_hud_visible(false)

func _build_left_cluster() -> void:
	var col := VBoxContainer.new()
	col.position = Vector2(14.0, 12.0)
	col.add_theme_constant_override("separation", 6)

	# Row 0: Green Pause Circle + Clock pill
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	var btn_pause := _make_hex("pause", Vector2(44, 44), "circle")
	btn_pause.active = true
	btn_pause.btn_pressed.connect(_on_menu_pressed)
	top.add_child(btn_pause)

	var clk_panel := PanelContainer.new()
	clk_panel.add_theme_stylebox_override("panel", _idle_style)
	clk_panel.custom_minimum_size = Vector2(72, 34)
	clk_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_clock_lbl = Label.new()
	_clock_lbl.text = "09:07"
	_clock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock_lbl.add_theme_font_size_override("font_size", 14)
	_clock_lbl.add_theme_color_override("font_color", Color(0.90, 1.0, 0.94))
	clk_panel.add_child(_clock_lbl)
	top.add_child(clk_panel)
	col.add_child(top)

	# 3x3 Hexagonal utility grid (exact match to Image 2!)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	var hsz := Vector2(46, 46)
	_btn_tow = _make_hex("tow", hsz); _btn_tow.btn_pressed.connect(_on_repair_pressed); g.add_child(_btn_tow)
	_btn_hide = _make_hex("hide", hsz); _btn_hide.btn_pressed.connect(_on_hide_hud_pressed); g.add_child(_btn_hide)
	_btn_pin = _make_hex("pin", hsz); _btn_pin.btn_pressed.connect(_on_pin_pressed); g.add_child(_btn_pin)
	_btn_light = _make_hex("light", hsz); _btn_light.btn_pressed.connect(_on_light_pressed); g.add_child(_btn_light)
	_btn_hazard = _make_hex("hazard", hsz); _btn_hazard.btn_pressed.connect(_on_hazard_pressed); g.add_child(_btn_hazard)
	_btn_dipper = _make_hex("dipper", hsz); _btn_dipper.btn_down.connect(_on_dipper_down); _btn_dipper.btn_up.connect(_on_dipper_up); g.add_child(_btn_dipper)
	_btn_horn1 = _make_hex("horn1", hsz); _btn_horn1.btn_down.connect(_on_horn_pressed); _btn_horn1.btn_up.connect(_on_horn_released); g.add_child(_btn_horn1)
	_btn_horn2 = _make_hex("horn2", hsz); _btn_horn2.btn_down.connect(_on_horn_pressed); _btn_horn2.btn_up.connect(_on_horn_released); g.add_child(_btn_horn2)
	_btn_horn3 = _make_hex("horn3", hsz); _btn_horn3.btn_down.connect(_on_horn_pressed); _btn_horn3.btn_up.connect(_on_horn_released); g.add_child(_btn_horn3)
	col.add_child(g)

	# Left / Right turn indicator rectangular green-border buttons!
	var ind_row := HBoxContainer.new()
	ind_row.add_theme_constant_override("separation", 8)
	_btn_left = _make_hex("left", Vector2(70, 42), "rect"); _btn_left.btn_pressed.connect(_on_ind_left_pressed); ind_row.add_child(_btn_left)
	_btn_right = _make_hex("right", Vector2(70, 42), "rect"); _btn_right.btn_pressed.connect(_on_ind_right_pressed); ind_row.add_child(_btn_right)
	col.add_child(ind_row)

	add_child(col)
	_ui_group.append(col)

func _build_right_cluster() -> void:
	# Compact + / - zoom pills pinned beside top-right Minimap!
	var zbox := VBoxContainer.new()
	zbox.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	zbox.offset_left = -246.0; zbox.offset_right = -218.0
	zbox.offset_top = 18.0; zbox.offset_bottom = 92.0
	zbox.add_theme_constant_override("separation", 6)
	_btn_zoom_p = Button.new(); _btn_zoom_p.text = "+"; _btn_zoom_p.focus_mode = Control.FOCUS_NONE; _btn_zoom_p.custom_minimum_size = Vector2(28, 28); _apply_all(_btn_zoom_p, _idle_style); _btn_zoom_p.pressed.connect(_on_zoom_in); zbox.add_child(_btn_zoom_p)
	_btn_zoom_m = Button.new(); _btn_zoom_m.text = "-"; _btn_zoom_m.focus_mode = Control.FOCUS_NONE; _btn_zoom_m.custom_minimum_size = Vector2(28, 28); _apply_all(_btn_zoom_m, _idle_style); _btn_zoom_m.pressed.connect(_on_zoom_out); zbox.add_child(_btn_zoom_m)
	add_child(zbox)
	_ui_group.append(zbox)

	# Right 3x3 Hexagonal bus controls + D / R toggle (exact match to Image 2, NO radio!)
	var rcol := VBoxContainer.new()
	rcol.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	rcol.offset_left = -170.0; rcol.offset_right = -14.0
	rcol.offset_top = 144.0; rcol.offset_bottom = 360.0
	rcol.add_theme_constant_override("separation", 6)

	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	var hsz := Vector2(46, 46)
	_btn_pax = _make_hex("pax", hsz); _btn_pax.btn_pressed.connect(_on_door_pressed); g.add_child(_btn_pax)
	_btn_engine = _make_hex("", hsz, "hex", "ON"); _btn_engine.active = true; _btn_engine.btn_pressed.connect(_on_engine_pressed); g.add_child(_btn_engine)
	_btn_cam = _make_hex("cam", hsz); _btn_cam.btn_pressed.connect(_on_cam_pressed); g.add_child(_btn_cam)
	_btn_hb = _make_hex("hb", hsz); _btn_hb.btn_pressed.connect(_on_handbrake_pressed); g.add_child(_btn_hb)
	_btn_wiper = _make_hex("wiper", hsz); _btn_wiper.btn_pressed.connect(_on_wiper_pressed); g.add_child(_btn_wiper)
	_btn_view = _make_hex("view", hsz); _btn_view.btn_pressed.connect(_on_cam_pressed); g.add_child(_btn_view)
	_btn_env = _make_hex("daynight", hsz); _btn_env.btn_pressed.connect(_on_weather_cycle_pressed); g.add_child(_btn_env)
	_btn_sfx = _make_hex("sfx", hsz); _btn_sfx.active = true; _btn_sfx.btn_pressed.connect(_on_mute_pressed); g.add_child(_btn_sfx)
	var spacer := Control.new(); spacer.custom_minimum_size = hsz; g.add_child(spacer)
	rcol.add_child(g)

	# Sleek D / R automatic gear toggle hex buttons!
	var dr := HBoxContainer.new()
	dr.alignment = BoxContainer.ALIGNMENT_END
	dr.add_theme_constant_override("separation", 8)
	_btn_drive = _make_hex("", Vector2(54, 48), "hex", "D"); _btn_drive.active = true; _btn_drive.btn_pressed.connect(_on_drive_pressed); dr.add_child(_btn_drive)
	_btn_rev = _make_hex("", Vector2(54, 48), "hex", "R"); _btn_rev.btn_pressed.connect(_on_rev_pressed); dr.add_child(_btn_rev)
	rcol.add_child(dr)

	add_child(rcol)
	_ui_group.append(rcol)

func _build_bottom_dash_bar() -> void:
	# Sleek green-bordered bottom-center telemetry strip (Image 2: D1 | 000 KM/H | Tk | PAX | Health | Fuel!)
	_dash_bar = PanelContainer.new()
	_dash_bar.add_theme_stylebox_override("panel", _make_style(Color(0.03, 0.07, 0.05, 0.90), Color(0.16, 0.80, 0.42, 0.78), 14, 2))
	_dash_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dash_bar.offset_left = -210.0; _dash_bar.offset_right = 210.0
	_dash_bar.offset_top = -66.0; _dash_bar.offset_bottom = -12.0
	_dash_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 6)
	m.add_theme_constant_override("margin_bottom", 6)
	_dash_bar.add_child(m)

	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	m.add_child(h)

	var gpill := PanelContainer.new()
	gpill.add_theme_stylebox_override("panel", _active_style)
	gpill.custom_minimum_size = Vector2(44, 34)
	_lbl_gear = Label.new(); _lbl_gear.text = "D1"; _lbl_gear.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _lbl_gear.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_gear.add_theme_font_size_override("font_size", 16); _lbl_gear.add_theme_color_override("font_color", Color.WHITE)
	gpill.add_child(_lbl_gear)
	h.add_child(gpill)

	_lbl_speed = Label.new(); _lbl_speed.text = "000 KM/H"
	_lbl_speed.add_theme_font_size_override("font_size", 22)
	_lbl_speed.add_theme_color_override("font_color", Color(0.95, 1.0, 0.96))
	h.add_child(_lbl_speed)

	var v2 := VBoxContainer.new()
	v2.add_theme_constant_override("separation", 1)
	_lbl_cash = Label.new(); _lbl_cash.text = "Tk 0"; _lbl_cash.add_theme_font_size_override("font_size", 12); _lbl_cash.add_theme_color_override("font_color", Color(0.28, 0.96, 0.56))
	_lbl_pax = Label.new(); _lbl_pax.text = "PAX 00"; _lbl_pax.add_theme_font_size_override("font_size", 11); _lbl_pax.add_theme_color_override("font_color", Color(0.94, 0.98, 0.95))
	v2.add_child(_lbl_cash); v2.add_child(_lbl_pax)
	h.add_child(v2)

	var v3 := VBoxContainer.new()
	v3.add_theme_constant_override("separation", 1)
	_lbl_hp = Label.new(); _lbl_hp.text = "HP 100%"; _lbl_hp.add_theme_font_size_override("font_size", 12); _lbl_hp.add_theme_color_override("font_color", Color(0.32, 0.96, 0.58))
	_lbl_fuel = Label.new(); _lbl_fuel.text = "92 L"; _lbl_fuel.add_theme_font_size_override("font_size", 11); _lbl_fuel.add_theme_color_override("font_color", Color(0.96, 0.84, 0.36))
	v3.add_child(_lbl_hp); v3.add_child(_lbl_fuel)
	h.add_child(v3)

	add_child(_dash_bar)
	_ui_group.append(_dash_bar)

func _build_banners_and_boarding() -> void:
	_sig_panel = PanelContainer.new()
	_sig_panel.add_theme_stylebox_override("panel", _idle_style)
	_sig_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_sig_panel.offset_left = -150.0; _sig_panel.offset_right = 150.0
	_sig_panel.offset_top = 18.0; _sig_panel.offset_bottom = 52.0
	_sig_panel.visible = false; _sig_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := HBoxContainer.new(); sh.alignment = BoxContainer.ALIGNMENT_CENTER; sh.add_theme_constant_override("separation", 10)
	_sig_panel.add_child(sh)
	_sig_dot = ColorRect.new(); _sig_dot.custom_minimum_size = Vector2(14, 14); sh.add_child(_sig_dot)
	_sig_lbl = Label.new(); _sig_lbl.add_theme_font_size_override("font_size", 13); _sig_lbl.add_theme_color_override("font_color", Color.WHITE); sh.add_child(_sig_lbl)
	add_child(_sig_panel)

	_toast_panel = PanelContainer.new()
	_toast_panel.add_theme_stylebox_override("panel", _style_toast_info)
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_left = -180.0; _toast_panel.offset_right = 180.0
	_toast_panel.offset_top = 58.0; _toast_panel.offset_bottom = 92.0
	_toast_panel.visible = false; _toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_lbl = Label.new(); _toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 13); _toast_lbl.add_theme_color_override("font_color", Color.WHITE)
	_toast_panel.add_child(_toast_lbl); add_child(_toast_panel)

	_board_panel = PanelContainer.new()
	_board_panel.add_theme_stylebox_override("panel", _idle_style)
	_board_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_board_panel.offset_left = -140.0; _board_panel.offset_right = 140.0
	_board_panel.offset_top = -124.0; _board_panel.offset_bottom = -74.0
	_board_panel.visible = false; _board_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bv := VBoxContainer.new(); bv.alignment = BoxContainer.ALIGNMENT_CENTER; bv.add_theme_constant_override("separation", 4)
	_board_panel.add_child(bv)
	_board_lbl = Label.new(); _board_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_board_lbl.add_theme_font_size_override("font_size", 12); _board_lbl.add_theme_color_override("font_color", Color(0.42, 0.98, 0.64)); bv.add_child(_board_lbl)
	_board_bar = ProgressBar.new(); _board_bar.custom_minimum_size = Vector2(240, 10); _board_bar.show_percentage = false; bv.add_child(_board_bar)
	add_child(_board_panel)

func _build_title_modal() -> void:
	_title_modal = Control.new()
	_title_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new(); bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.color = Color(0.01, 0.04, 0.03, 0.34); _title_modal.add_child(bg)
	var center := CenterContainer.new(); center.set_anchors_preset(Control.PRESET_FULL_RECT); _title_modal.add_child(center)
	var card := PanelContainer.new(); card.add_theme_stylebox_override("panel", _style_modal); card.custom_minimum_size = Vector2(440, 0); center.add_child(card)
	var m := MarginContainer.new()
	for k in ["margin_left", "margin_right"]: m.add_theme_constant_override(k, 24)
	for k in ["margin_top", "margin_bottom"]: m.add_theme_constant_override(k, 20)
	card.add_child(m)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); m.add_child(v)

	var badge := Label.new(); badge.text = "AZIMPUR TERMINAL  •  MRT LINE-6 EDITION"; badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 11); badge.add_theme_color_override("font_color", Color(0.28, 0.96, 0.56)); v.add_child(badge)
	var title := Label.new(); title.text = "THIKANA EXPRESS"; title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30); title.add_theme_color_override("font_color", Color.WHITE); v.add_child(title)
	var sub := Label.new(); sub.text = "Azimpur Terminal -> New Market -> Farmgate -> Agargaon -> Mirpur 10"; sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 11); sub.add_theme_color_override("font_color", Color(0.76, 0.88, 0.82)); v.add_child(sub)

	var env_row := HBoxContainer.new(); env_row.alignment = BoxContainer.ALIGNMENT_CENTER; env_row.add_theme_constant_override("separation", 8); v.add_child(env_row)
	for env_key in DhakaRoute.ENV_ORDER:
		var eb := Button.new(); eb.text = String(DhakaRoute.ENV_PRESETS[env_key]["label"]); eb.focus_mode = Control.FOCUS_NONE; eb.custom_minimum_size = Vector2(72, 34)
		_apply_all(eb, _active_style if env_key == "auto" else _idle_style)
		eb.pressed.connect(_on_env_chip_pressed.bind(env_key))
		env_row.add_child(eb); _env_chips[env_key] = eb

	var start_btn := Button.new(); start_btn.text = "START TRIP"; start_btn.focus_mode = Control.FOCUS_NONE
	start_btn.custom_minimum_size = Vector2(0, 48); start_btn.add_theme_font_size_override("font_size", 17)
	_apply_all(start_btn, _active_style); start_btn.pressed.connect(_on_start_pressed); v.add_child(start_btn)
	add_child(_title_modal)

func _build_finish_modal() -> void:
	_finish_modal = Control.new(); _finish_modal.set_anchors_preset(Control.PRESET_FULL_RECT); _finish_modal.visible = false
	var bg := ColorRect.new(); bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.color = Color(0.01, 0.04, 0.03, 0.56); _finish_modal.add_child(bg)
	var center := CenterContainer.new(); center.set_anchors_preset(Control.PRESET_FULL_RECT); _finish_modal.add_child(center)
	var card := PanelContainer.new(); card.add_theme_stylebox_override("panel", _style_modal); card.custom_minimum_size = Vector2(400, 0); center.add_child(card)
	var m := MarginContainer.new()
	for k in ["margin_left", "margin_right", "margin_top", "margin_bottom"]: m.add_theme_constant_override(k, 22)
	card.add_child(m)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); m.add_child(v)
	_fin_badge = Label.new(); _fin_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _fin_badge.add_theme_font_size_override("font_size", 12); _fin_badge.add_theme_color_override("font_color", Color(0.28, 0.96, 0.56)); v.add_child(_fin_badge)
	_fin_title = Label.new(); _fin_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _fin_title.add_theme_font_size_override("font_size", 24); _fin_title.add_theme_color_override("font_color", Color.WHITE); v.add_child(_fin_title)
	_fin_stats = Label.new(); _fin_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _fin_stats.add_theme_font_size_override("font_size", 15); _fin_stats.add_theme_color_override("font_color", Color.WHITE); v.add_child(_fin_stats)
	var replay := Button.new(); replay.text = "PLAY AGAIN"; replay.focus_mode = Control.FOCUS_NONE; replay.custom_minimum_size = Vector2(0, 44); replay.add_theme_font_size_override("font_size", 16)
	_apply_all(replay, _active_style); replay.pressed.connect(_on_start_pressed); v.add_child(replay)
	add_child(_finish_modal)

func _set_gameplay_hud_visible(vis: bool) -> void:
	for n in _ui_group:
		if n: n.visible = vis
	if not vis:
		if _sig_panel: _sig_panel.visible = false
		if _board_panel: _board_panel.visible = false
		if _toast_panel: _toast_panel.visible = false

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel:
			_toast_panel.visible = false
	if _bus == null: return
	var gas_on: bool = (_gas_touch_id != -1) or _gas_mouse
	var brk_on: bool = (_brake_touch_id != -1) or _brake_mouse
	_bus.set_touch_controls(1.0 if gas_on else 0.0, 1.0 if brk_on else 0.0, _wheel_steer)

func _on_start_pressed() -> void:
	if _gm: _gm.start_trip()

func _on_menu_pressed() -> void:
	if _gm: _gm.return_to_menu()

func _on_hide_hud_pressed() -> void:
	_hud_hidden = not _hud_hidden
	for n in [minimap, _dash_bar]:
		if n: n.visible = not _hud_hidden

func _on_pin_pressed() -> void:
	if _gm: _gm.toast_requested.emit("Route: Azimpur Terminal -> Mirpur 10", "info", 1.8)

func _on_zoom_in() -> void:
	if minimap: minimap.zoom_by(1.35)

func _on_zoom_out() -> void:
	if minimap: minimap.zoom_by(0.74)

func _on_env_chip_pressed(env_key: String) -> void:
	if _gm: _gm.set_env_preset(env_key)
	for k in _env_chips.keys():
		_apply_all(_env_chips[k] as Button, _active_style if k == env_key else _idle_style)

func _on_weather_cycle_pressed() -> void:
	if _gm:
		var k := _gm.cycle_env()
		_gm.toast_requested.emit("Sky: %s" % String(DhakaRoute.ENV_PRESETS[k]["label"]), "info", 1.4)

func _on_mute_pressed() -> void:
	if _gm and _btn_sfx:
		var m := _gm.toggle_mute()
		_btn_sfx.active = not m

func _on_wiper_pressed() -> void:
	if _bus and _bus.has_method("toggle_wipers"):
		_bus.call("toggle_wipers")

func _on_drive_pressed() -> void:
	_is_reverse = false
	if _bus: _bus.shift_gear_to(2)

func _on_rev_pressed() -> void:
	_is_reverse = true
	if _bus: _bus.shift_gear_to(0)

func _on_trip_state_changed(state_name: String) -> void:
	_title_modal.visible = (state_name == "title")
	_finish_modal.visible = (state_name == "finished")
	_set_gameplay_hud_visible(state_name == "playing")

func _on_toast_requested(msg: String, kind: String, duration: float) -> void:
	if _toast_panel == null or _toast_lbl == null: return
	_toast_lbl.text = msg
	_toast_panel.add_theme_stylebox_override("panel", _style_toast_stop if kind == "stop" else (_style_toast_warn if kind == "warn" else _style_toast_info))
	_toast_panel.visible = true
	_toast_timer = duration

func _on_metrics_updated(m: Dictionary) -> void:
	var mode_str: String = String(m.get("mode", "playing"))
	if mode_str == "finished":
		var crashed: bool = bool(m.get("crashed", false))
		_fin_badge.text = "BREAKDOWN" if crashed else "MIRPUR 10 REACHED"
		_fin_title.text = "Trip Ended" if crashed else "Trip Complete!"
		var secs: int = int(m.get("trip_time", 0))
		_fin_stats.text = "Earnings: Tk %d\nPassengers: %d\nSafety: %d%%\nTime: %d:%02d\nViolations: %d | Bumps: %d" % [
			int(m.get("cash", 0)), int(m.get("pax_total", 0)), int(m.get("safety", 100)),
			secs / 60, secs % 60, int(m.get("violations", 0)), int(m.get("bumps", 0))]
		return

	if _lbl_cash: _lbl_cash.text = "Tk %d" % int(m.get("cash", 0))
	if _lbl_pax: _lbl_pax.text = "PAX %02d" % int(m.get("pax", 0))
	if _clock_lbl:
		var env_l := String(m.get("env_label", "09:07"))
		_clock_lbl.text = env_l.replace("AUTO ", "")

	var sig: Dictionary = m.get("signal_banner", {"show": false})
	if _sig_panel:
		_sig_panel.visible = bool(sig.get("show", false))
		if _sig_panel.visible:
			var st := String(sig.get("state", "green"))
			_sig_dot.color = Color(0.96, 0.22, 0.22) if st == "red" else (Color(0.98, 0.80, 0.16) if st == "yellow" else Color(0.16, 0.94, 0.48))
			_sig_lbl.text = String(sig.get("text", ""))

	var is_boarding: bool = bool(m.get("boarding", false))
	if _board_panel:
		_board_panel.visible = is_boarding
		if is_boarding:
			_board_lbl.text = "%s - Boarding..." % String(m.get("board_stop_name", ""))
			_board_bar.value = float(m.get("board_pct", 0.0)) * 100.0

	if minimap:
		var boarded_arr: Array[bool] = []
		for b_val in m.get("stop_boarded", []):
			boarded_arr.append(bool(b_val))
		minimap.update_route_state(
			float(m.get("sim_time", 0.0)), boarded_arr, int(m.get("next_stop_idx", 1)),
			String(m.get("next_stop_name", "")), int(m.get("next_stop_dist", 0)),
			m.get("traffic_snap", []), float(m.get("bus_s", 0.0)), float(m.get("bus_lat", -7.0)))

func _on_steer_changed(v: float) -> void: _wheel_steer = v
func _on_horn_pressed() -> void:
	if _bus: _bus.play_horn()
func _on_horn_released() -> void:
	if _bus: _bus.stop_horn()
func _on_engine_pressed() -> void:
	if _bus: _bus.toggle_engine()
func _on_cam_pressed() -> void:
	if _cam_rig:
		var nm := _cam_rig.cycle_camera()
		if _gm: _gm.toast_requested.emit("Camera: %s" % nm, "info", 1.1)
func _on_light_pressed() -> void:
	if _bus: _bus.cycle_headlights()
func _on_door_pressed() -> void:
	if _bus: _bus.toggle_door()
func _on_repair_pressed() -> void:
	if _bus:
		_bus.fuel = 100.0
		_bus.reset_and_repair()
func _on_ind_left_pressed() -> void:
	if _bus: _bus.set_indicator(1)
func _on_ind_right_pressed() -> void:
	if _bus: _bus.set_indicator(2)
func _on_hazard_pressed() -> void:
	if _bus: _bus.set_indicator(3)
func _on_handbrake_pressed() -> void:
	if _bus: _bus.toggle_handbrake()
func _on_dipper_down() -> void:
	if _bus: _bus.set_dipper(true)
func _on_dipper_up() -> void:
	if _bus: _bus.set_dipper(false)

func _on_gas_gui_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed and _gas_touch_id == -1:
			_gas_touch_id = ev.index; gas_btn.modulate = Color(1.05, 1.32, 1.10, 1.0)
		elif not ev.pressed and ev.index == _gas_touch_id:
			_gas_touch_id = -1; gas_btn.modulate = Color.WHITE
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_gas_mouse = ev.pressed; gas_btn.modulate = Color(1.05, 1.32, 1.10, 1.0) if ev.pressed else Color.WHITE

func _on_brake_gui_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed and _brake_touch_id == -1:
			_brake_touch_id = ev.index; brake_btn.modulate = Color(1.30, 0.90, 0.90, 1.0)
		elif not ev.pressed and ev.index == _brake_touch_id:
			_brake_touch_id = -1; brake_btn.modulate = Color.WHITE
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_brake_mouse = ev.pressed; brake_btn.modulate = Color(1.30, 0.90, 0.90, 1.0) if ev.pressed else Color.WHITE

func _on_bus_state_updated(d: Dictionary) -> void:
	_gauge_tick = (_gauge_tick + 1) % 3
	if minimap and _gauge_tick == 1:
		minimap.update_bus(d["pos"], d["yaw"])
	if _gauge_tick == 0:
		var spd: int = int(round(float(d["speed_kmh"])))
		var gr: String = String(d["gear"])
		if _lbl_speed: _lbl_speed.text = "%03d KM/H" % spd
		if _lbl_gear: _lbl_gear.text = ("R" if gr == "R" else ("N" if gr == "N" else "D" + gr))
		if _lbl_hp: _lbl_hp.text = "HP %d%%" % maxi(0, 100 - int(round(float(d["damage"]))))
		if _lbl_fuel: _lbl_fuel.text = "%02d L" % int(round(float(d.get("fuel", 92.0))))

	if _btn_engine:
		_btn_engine.active = bool(d["engine_on"])
		_btn_engine.warn_active = not bool(d["engine_on"])
	if _btn_light: _btn_light.active = int(d["headlight_mode"]) > 0
	if _btn_dipper: _btn_dipper.active = bool(d["dipper"])
	if _btn_hb: _btn_hb.warn_active = bool(d["handbrake"])
	if _btn_wiper: _btn_wiper.active = bool(d.get("wipers_on", false))
	if _btn_hazard: _btn_hazard.warn_active = int(d["indicator_mode"]) == 3
	if _btn_left: _btn_left.active = (int(d["indicator_mode"]) == 1 or int(d["indicator_mode"]) == 3) and bool(d["blink_on"])
	if _btn_right: _btn_right.active = (int(d["indicator_mode"]) == 2 or int(d["indicator_mode"]) == 3) and bool(d["blink_on"])
	if _btn_drive: _btn_drive.active = String(d["gear"]) != "R"
	if _btn_rev: _btn_rev.active = String(d["gear"]) == "R"
