extends VehicleBody3D
class_name BusController

## Full-featured Bus Controller for Thikana Express.
## - Real manual gear system (R, N, 1-5): Brake ONLY brakes, never reverses!
## - Engine ON/OFF with start/stop/running loop audio
## - Horn, Dipper flasher, Headlights (OFF/Low/High), Left/Right/Hazard indicators
## - Animated passenger door, visible rotating wheels, real collision damage & wear

signal state_updated(data: Dictionary)
signal impact_occurred(intensity: float)
signal horn_honked(pos: Vector3)
signal door_toggled(is_open: bool)

const GEARS: Array[String] = ["R", "N", "1", "2", "3", "4", "5"]
const GEAR_MAX_SPEED := {
	"R": 15.0,
	"N": 0.0,
	"1": 18.0,
	"2": 32.0,
	"3": 50.0,
	"4": 70.0,
	"5": 90.0,
}
const GEAR_TORQUE_MULT := {
	"R": 0.65,
	"N": 0.0,
	"1": 1.45,
	"2": 1.15,
	"3": 0.92,
	"4": 0.78,
	"5": 0.66,
}

@export_group("Engine & Physics")
@export var base_engine_force: float = 18500.0
@export var max_brake_force: float = 165.0
@export var handbrake_force: float = 420.0
@export var max_steer_angle_deg: float = 34.0
@export var steer_response: float = 0.9

@export_group("Model Alignment")
## 180 fixes GLB exported facing +Z instead of Godot's -Z forward.
@export var visual_yaw_offset_deg: float = 180.0

@onready var bus_visual: Node3D = $BusVisual
var door_pivot: Node3D
var steering_wheel: Node3D
var _shifter_pivot: Node3D
var _dash_vp: SubViewport
var _dash_widget: Control
var _dash_tick: int = 0
var _gps_vp: SubViewport
var _gps_widget: Control
var _wipers: Array[Node3D] = []
var _wiper_phase: float = 0.0
var _bd_flag_pivot: Node3D
var _flag_phase: float = 0.0
var _hands: Array[Node3D] = []
var _hand_home: Array[float] = [deg_to_rad(20.0), deg_to_rad(160.0)]
var _hand_offset: Array[float] = [0.0, 0.0]
var _regrip: Array[float] = [0.0, 0.0]
var _regrip_from: Array[float] = [0.0, 0.0]
var _wheel_angle: float = 0.0
var _arms: Array[MeshInstance3D] = []
var _driver_hands: Array[MeshInstance3D] = []
var _driver_head: MeshInstance3D
@onready var hl_left: SpotLight3D = $HeadlightLeft
@onready var hl_right: SpotLight3D = $HeadlightRight
@onready var brake_light_l: MeshInstance3D = $BrakeLightL
@onready var brake_light_r: MeshInstance3D = $BrakeLightR
@onready var ind_fl: OmniLight3D = $IndicatorFL
@onready var ind_fr: OmniLight3D = $IndicatorFR
@onready var ind_rl: OmniLight3D = $IndicatorRL
@onready var ind_rr: OmniLight3D = $IndicatorRR
@onready var damage_smoke: CPUParticles3D = $DamageSmoke

@onready var sfx_horn: AudioStreamPlayer = $Audio/HornPlayer
@onready var sfx_start: AudioStreamPlayer = $Audio/StartPlayer
@onready var sfx_off: AudioStreamPlayer = $Audio/OffPlayer
@onready var sfx_loop: AudioStreamPlayer = $Audio/LoopPlayer
@onready var sfx_gear: AudioStreamPlayer = $Audio/GearPlayer
@onready var sfx_brake: AudioStreamPlayer = $Audio/BrakePlayer
@onready var sfx_door: AudioStreamPlayer = $Audio/DoorPlayer
@onready var sfx_crash: AudioStreamPlayer = $Audio/CrashPlayer
@onready var sfx_tick: AudioStreamPlayer = $Audio/TickPlayer

var _spawn_transform: Transform3D
var _body_materials: Array[StandardMaterial3D] = []
var _orig_albedos: Array[Color] = []
var _orig_roughness: Array[float] = []

# State
var engine_on: bool = true
var gear_index: int = 2 # Start in Gear "1" so GAS drives forward immediately!
var headlight_mode: int = 0 # 0=OFF, 1=LOW, 2=HIGH
var dipper_active: bool = false
var indicator_mode: int = 0 # 0=OFF, 1=LEFT, 2=RIGHT, 3=HAZARD
var door_open: bool = false
var handbrake_on: bool = false
var wipers_on: bool = false
var fuel: float = 92.0
var damage: float = 0.0 # 0.0 to 100.0

# Inputs (from HUD touch/steering wheel)
var touch_throttle: float = 0.0
var touch_brake: float = 0.0
var touch_steer: float = 0.0

var _current_steer: float = 0.0
var _pedal: float = 0.0
var _shift_timer: float = 0.0
var _shift_anim: float = 0.0

# Drivetrain of a loaded city bus (index 0 = 1st gear)
const DRIVE_FORCE: Array[float] = [20000.0, 13500.0, 9200.0, 7000.0, 5600.0]
const GEAR_MIN_KMH: Array[float] = [0.0, 7.0, 18.0, 32.0, 48.0]
const UPSHIFT_KMH: Array[float] = [15.0, 28.0, 44.0, 62.0]
const DOWNSHIFT_KMH: Array[float] = [10.0, 22.0, 36.0, 52.0]
const ENGINE_POWER_W := 120000.0
var _speed_kmh: float = 0.0
var _rpm_ratio: float = 0.14
var _blink_timer: float = 0.0
var _blink_on: bool = false
var _door_anim: float = 0.0
var _was_braking: bool = false
var _crash_cooldown: float = 0.0
var _last_speed_ms: float = 0.0
var _brake_mat_on: StandardMaterial3D
var _brake_mat_off: StandardMaterial3D

func _ready() -> void:
	_spawn_transform = global_transform
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, 0.55, 0.0)
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)

	if bus_visual:
		bus_visual.rotation_degrees.y = visual_yaw_offset_deg
		_collect_materials(bus_visual)
		_setup_model_parts()

	_brake_mat_off = StandardMaterial3D.new()
	_brake_mat_off.albedo_color = Color(0.35, 0.05, 0.05)
	_brake_mat_on = StandardMaterial3D.new()
	_brake_mat_on.albedo_color = Color(1.0, 0.12, 0.08)
	_brake_mat_on.emission_enabled = true
	_brake_mat_on.emission = Color(1.0, 0.15, 0.08)
	_brake_mat_on.emission_energy_multiplier = 3.2

	# Set loop flag on engine audio
	if sfx_loop and sfx_loop.stream is AudioStreamWAV:
		var wav := sfx_loop.stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
	if engine_on and sfx_loop:
		sfx_loop.volume_db = -15.0
		sfx_loop.play()

	_update_lights()

## Hooks up the separate parts of the bus model.
func _setup_model_parts() -> void:
	door_pivot = bus_visual.find_child("Door", true, false) as Node3D
	if door_pivot:
		# Authentic Dhaka local bus: NO door leaf covering the open doorway!
		door_pivot.visible = false
	steering_wheel = bus_visual.find_child("SteeringWheel", true, false) as Node3D
	for n in ["Hand_R", "Hand_L"]:
		var h := bus_visual.find_child(n, true, false) as Node3D
		if h:
			_hands.append(h)
	_build_driver()
	_build_live_dash_cluster()
	_build_dash_gps()
	_build_cockpit_wipers()
	_build_gear_shifter()
	_build_hanging_bd_flag()
	# Warm cabin fill so the interior is not tinted by the sky.
	var cabin := OmniLight3D.new()
	cabin.light_color = Color(1.0, 0.80, 0.56)
	cabin.light_energy = 1.15
	cabin.omni_range = 3.2
	cabin.position = Vector3(0.32, 2.55, -3.2)
	add_child(cabin)
	# Wheel meshes follow the physics wheels, so they spin, steer and ride the suspension.
	for id in ["FL", "FR", "RL", "RR"]:
		var mesh_root := bus_visual.find_child("Wheel_" + id, true, false) as Node3D
		var wheel := get_node_or_null("Wheel" + id) as Node3D
		if mesh_root and wheel:
			mesh_root.reparent(wheel, false)
			mesh_root.transform = Transform3D.IDENTITY

## Live animated Speedometer / RPM / Gear / Tell-Tale Cluster mounted cleanly over the bus dials!
func _build_live_dash_cluster() -> void:
	_dash_vp = SubViewport.new()
	_dash_vp.size = Vector2i(384, 136)
	_dash_vp.transparent_bg = false
	_dash_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_dash_vp)

	var dash_script: Script = load("res://scripts/dash_cluster.gd") as Script
	_dash_widget = Control.new()
	_dash_widget.set_script(dash_script)
	_dash_widget.size = Vector2(384.0, 136.0)
	_dash_vp.add_child(_dash_widget)

	var panel := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.50, 0.175)
	panel.mesh = qm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_texture = _dash_vp.get_texture()
	panel.material_override = mat
	# Exact 'face' instrument cluster bounds (BusVisual Y offset -0.11 applied)
	panel.position = Vector3(0.659, 1.800, -4.042)
	panel.rotation_degrees = Vector3(-16.0, 0.0, 0.0)
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(panel)

	# Sleek curved matte trim bezel framing the live cluster
	var bezel_mat := StandardMaterial3D.new()
	bezel_mat.albedo_color = Color(0.08, 0.09, 0.11)
	bezel_mat.roughness = 0.55
	var hood := MeshInstance3D.new()
	var hbox := BoxMesh.new()
	hbox.size = Vector3(0.54, 0.024, 0.11)
	hood.mesh = hbox
	hood.material_override = bezel_mat
	hood.position = Vector3(0.659, 1.892, -4.055)
	hood.rotation_degrees = Vector3(-12.0, 0.0, 0.0)
	add_child(hood)

## Embedded In-Dash GPS Navigation Screen (matches Image 1 BUSSID center-left dashboard GPS!)
func _build_dash_gps() -> void:
	_gps_vp = SubViewport.new()
	_gps_vp.size = Vector2i(192, 128)
	_gps_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_gps_vp)

	var gps_script: Script = load("res://scripts/dash_gps.gd") as Script
	_gps_widget = Control.new()
	_gps_widget.set_script(gps_script)
	_gps_widget.size = Vector2(192.0, 128.0)
	_gps_vp.add_child(_gps_widget)

	var bezel_mat := StandardMaterial3D.new()
	bezel_mat.albedo_color = Color(0.08, 0.09, 0.11)
	bezel_mat.roughness = 0.45

	var frame := MeshInstance3D.new()
	var fm := BoxMesh.new(); fm.size = Vector3(0.28, 0.19, 0.032)
	frame.mesh = fm; frame.material_override = bezel_mat
	frame.position = Vector3(0.06, 1.77, -4.02)
	frame.rotation_degrees = Vector3(-18.0, 14.0, 0.0)
	frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(frame)

	var screen := MeshInstance3D.new()
	var qm := QuadMesh.new(); qm.size = Vector2(0.245, 0.16)
	screen.mesh = qm
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_texture = _gps_vp.get_texture()
	screen.material_override = smat
	screen.position = Vector3(0.0, 0.0, 0.018)
	frame.add_child(screen)

## Twin swept matte-black windshield wipers across bottom windshield (Image 1!)
func _build_cockpit_wipers() -> void:
	var w_mat := StandardMaterial3D.new()
	w_mat.albedo_color = Color(0.06, 0.06, 0.07)
	w_mat.roughness = 0.55; w_mat.metallic = 0.35
	for wx in [-0.46, 0.38]:
		var piv := Node3D.new()
		piv.position = Vector3(float(wx), 1.88, -4.23)
		add_child(piv)
		var arm := MeshInstance3D.new()
		var am := BoxMesh.new(); am.size = Vector3(0.018, 0.56, 0.016)
		arm.mesh = am; arm.material_override = w_mat
		arm.position = Vector3(0.0, 0.28, 0.0)
		piv.add_child(arm)
		var blade := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(0.024, 0.64, 0.022)
		blade.mesh = bm; blade.material_override = w_mat
		blade.position = Vector3(0.0, 0.34, -0.012)
		piv.add_child(blade)
		piv.rotation.z = -1.25
		_wipers.append(piv)

## Real articulated H-gate Gear Shifter Lever that moves into R / N / 1..5!
func _build_gear_shifter() -> void:
	var base := Vector3(0.32, 1.38, -3.52)
	var rubber_mat := StandardMaterial3D.new()
	rubber_mat.albedo_color = Color(0.09, 0.09, 0.11)
	rubber_mat.roughness = 0.85
	var chrome_mat := StandardMaterial3D.new()
	chrome_mat.albedo_color = Color(0.84, 0.86, 0.90)
	chrome_mat.metallic = 0.92
	chrome_mat.roughness = 0.18
	var knob_mat := StandardMaterial3D.new()
	knob_mat.albedo_color = Color(0.11, 0.12, 0.15)
	knob_mat.roughness = 0.35

	# Pleated rubber shifter boot
	var boot := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.026
	bm.bottom_radius = 0.068
	bm.height = 0.09
	bm.radial_segments = 12
	boot.mesh = bm
	boot.material_override = rubber_mat
	boot.position = base + Vector3(0.0, 0.04, 0.0)
	add_child(boot)

	_shifter_pivot = Node3D.new()
	_shifter_pivot.position = base
	add_child(_shifter_pivot)

	var shaft := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.011
	sm.bottom_radius = 0.013
	sm.height = 0.34
	sm.radial_segments = 10
	shaft.mesh = sm
	shaft.material_override = chrome_mat
	shaft.position = Vector3(0.0, 0.17, 0.0)
	_shifter_pivot.add_child(shaft)

	var knob := MeshInstance3D.new()
	var km := SphereMesh.new()
	km.radius = 0.032
	km.height = 0.062
	knob.mesh = km
	knob.material_override = knob_mat
	knob.position = Vector3(0.0, 0.35, 0.0)
	_shifter_pivot.add_child(knob)

## Solidly anchored miniature Bangladesh flag hanging from the interior windshield roof header (NOT floating!)
func _build_hanging_bd_flag() -> void:
	var header_mat := StandardMaterial3D.new()
	header_mat.albedo_color = Color(0.08, 0.09, 0.11)
	header_mat.roughness = 0.65

	# Matte-black interior windshield top sun-visor / molding bar & rubber A-pillar trims!
	var visor := MeshInstance3D.new()
	var vm := BoxMesh.new(); vm.size = Vector3(2.48, 0.18, 0.14)
	visor.mesh = vm; visor.material_override = header_mat
	visor.position = Vector3(0.0, 2.66, -4.18)
	visor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visor)

	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		var trim := MeshInstance3D.new()
		var tm := BoxMesh.new(); tm.size = Vector3(0.085, 0.92, 0.11)
		trim.mesh = tm; trim.material_override = header_mat
		trim.position = Vector3(side * 1.24, 2.22, -4.18)
		trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(trim)

	# Chrome mounting base bolted straight into the upper windshield header bar!
	var mount := MeshInstance3D.new()
	var mm := CylinderMesh.new(); mm.top_radius = 0.022; mm.bottom_radius = 0.016; mm.height = 0.05; mm.radial_segments = 8
	mount.mesh = mm; mount.material_override = header_mat
	mount.position = Vector3(0.0, 2.57, -4.16)
	add_child(mount)

	_bd_flag_pivot = Node3D.new()
	_bd_flag_pivot.position = Vector3(0.0, 2.56, -4.16)
	add_child(_bd_flag_pivot)

	var cord := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.004; cm.bottom_radius = 0.004; cm.height = 0.14
	cord.mesh = cm; cord.material_override = header_mat
	cord.position = Vector3(0.0, -0.07, 0.0)
	_bd_flag_pivot.add_child(cord)

	var green_mat := StandardMaterial3D.new()
	green_mat.albedo_color = Color(0.0, 0.42, 0.28)
	var red_mat := StandardMaterial3D.new()
	red_mat.albedo_color = Color(0.92, 0.16, 0.22)

	var flag := MeshInstance3D.new()
	var fm := BoxMesh.new(); fm.size = Vector3(0.11, 0.068, 0.006)
	flag.mesh = fm; flag.material_override = green_mat
	flag.position = Vector3(0.0, -0.17, 0.0)
	_bd_flag_pivot.add_child(flag)

	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new(); dm.top_radius = 0.020; dm.bottom_radius = 0.020; dm.height = 0.010
	disc.mesh = dm; disc.material_override = red_mat
	disc.position = Vector3(-0.008, -0.17, 0.0)
	disc.rotation_degrees.x = 90.0
	_bd_flag_pivot.add_child(disc)

## Seated driver built from the human model: body, head, two-part arms and hands.
func _build_driver() -> void:
	var src: Node3D = (load("res://assets/models/driver.glb") as PackedScene).instantiate()
	var parts := {}
	for n in ["Body", "Head", "UpperR", "ForeR", "HandR", "UpperL", "ForeL", "HandL"]:
		var node := src.find_child(n, true, false) as MeshInstance3D
		var m := MeshInstance3D.new()
		m.mesh = node.mesh
		add_child(m)
		parts[n] = m
	src.free()
	parts["Body"].position = Vector3(0.65, 1.68, -3.2)
	parts["Head"].position = Vector3(0.65, 1.68, -3.2)
	_driver_head = parts["Head"]
	_arms.assign([parts["ForeR"], parts["UpperR"], parts["ForeL"], parts["UpperL"]])
	_driver_hands.assign([parts["HandR"], parts["HandL"]])
	for h in _hands: # the old stand-in hands stay only as grip points
		for c in h.find_children("*", "MeshInstance3D", true, false):
			(c as MeshInstance3D).visible = false

## Hands turn with the wheel; past 70 degrees one hand lifts and takes a new grip.
func _update_hands(delta: float) -> void:
	_shift_anim = maxf(0.0, _shift_anim - delta / 0.9)
	if _hands.size() < 2:
		return
	var angle := _current_steer * 6.0
	var turned := angle - _wheel_angle
	_wheel_angle = angle
	for i in 2:
		var lift := 0.0
		if _regrip[i] > 0.0:
			_regrip[i] = maxf(0.0, _regrip[i] - delta / 0.22)
			_hand_offset[i] = _regrip_from[i] * _regrip[i]
			lift = sin(_regrip[i] * PI) * 0.06
		else:
			_hand_offset[i] += turned
			if absf(_hand_offset[i]) > deg_to_rad(70.0):
				_hand_offset[i] = clampf(_hand_offset[i], -deg_to_rad(70.0), deg_to_rad(70.0))
				if _regrip[1 - i] <= 0.0:
					_regrip[i] = 1.0
					_regrip_from[i] = _hand_offset[i]
		var a := _hand_home[i] + _hand_offset[i]
		var hand := _hands[i]
		hand.position = Vector3(cos(a) * 0.25, lift, -sin(a) * 0.25)
		hand.rotation = Vector3(0.0, a, 0.0)
		if i == 1 and _shift_anim > 0.0:
			var w := smoothstep(0.0, 1.0, minf(1.0, sin(_shift_anim * PI) * 1.8))
			var knob := to_global(Vector3(0.33, 1.72, -3.5))
			hand.global_position = hand.global_position.lerp(knob, w)
		# Arm from shoulder to wrist, hand wrapped round the rim
		var side := 1.0 if i == 0 else -1.0
		var rim := to_local(hand.global_position)
		var shoulder := Vector3(0.65 + side * 0.2, 2.17, -3.18)
		var wrist := rim + (shoulder - rim).normalized() * 0.11
		var elbow := shoulder.lerp(wrist, 0.5) + Vector3(side * 0.11, -0.15, 0.0)
		_place_limb(_arms[i * 2], elbow, wrist)
		_place_limb(_arms[i * 2 + 1], shoulder, elbow)
		var fingers := (rim - wrist).normalized()
		var back := Vector3(side, 0.35, 0.25)
		back = (back - fingers * back.dot(fingers)).normalized()
		var thumb := back.cross(fingers) * side
		var rest := Basis(Vector3(side, 0, 0), Vector3.DOWN, Vector3.FORWARD)
		_driver_hands[i].transform = Transform3D(Basis(back, fingers, thumb) * rest.inverse(), wrist)

func _place_limb(limb: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var d := to - from
	var b := Basis(Quaternion(Vector3.UP, d.normalized()))
	b.y *= d.length()
	limb.transform = Transform3D(b, from) # limb meshes start at their joint

func _collect_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh:
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(s)
				if mat is StandardMaterial3D:
					var dup := mat.duplicate() as StandardMaterial3D
					if "glass" in dup.resource_name.to_lower():
						# Crisp reflective bus window & windshield glass visible from both sides!
						dup.albedo_color = Color(0.18, 0.42, 0.56, 0.44)
						dup.metallic = 0.35
						dup.roughness = 0.08
						dup.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
						dup.cull_mode = BaseMaterial3D.CULL_DISABLED
						mi.set_surface_override_material(s, dup)
					else:
						mi.set_surface_override_material(s, dup)
						_body_materials.append(dup)
						_orig_albedos.append(dup.albedo_color)
						_orig_roughness.append(dup.roughness)
	for child in node.get_children():
		_collect_materials(child)

func _physics_process(delta: float) -> void:
	_crash_cooldown = maxf(0.0, _crash_cooldown - delta)

	# Keyboard fallbacks
	var kb_accel: float = Input.get_action_strength("accelerate")
	var kb_brake: float = Input.get_action_strength("brake")
	var kb_steer: float = Input.get_action_strength("steer_left") - Input.get_action_strength("steer_right")
	var kb_hb: bool = Input.is_action_pressed("handbrake")

	var throttle: float = clampf(maxf(kb_accel, touch_throttle), 0.0, 1.0)
	var brake_in: float = clampf(maxf(kb_brake, touch_brake), 0.0, 1.0)
	var steer_in: float = clampf(kb_steer + touch_steer, -1.0, 1.0)
	var is_hb: bool = kb_hb or handbrake_on

	# Forward speed along bus forward (-Z)
	var forward_dir: Vector3 = -global_transform.basis.z
	var forward_speed_ms: float = linear_velocity.dot(forward_dir)
	_speed_kmh = absf(forward_speed_ms) * 3.6
	_last_speed_ms = linear_velocity.length()

	# Steering (speed sensitive)
	var speed_factor: float = clampf(1.0 - (_speed_kmh / 160.0), 0.38, 1.0)
	var target_steer: float = deg_to_rad(max_steer_angle_deg) * steer_in * speed_factor
	_current_steer = move_toward(_current_steer, target_steer, steer_response * delta)
	steering = _current_steer
	if steering_wheel:
		steering_wheel.rotation.y = _current_steer * 6.0
	_update_hands(delta)
	if _driver_head: # the camera sits where the head is
		var cam := get_viewport().get_camera_3d()
		_driver_head.visible = not cam or cam.global_position.distance_to(_driver_head.to_global(Vector3(0.0, 0.75, 0.0))) > 0.45

	# Current gear & damage speed cap (safety limit while door is open)
	var gear: String = GEARS[gear_index]
	var health_ratio: float = clampf(1.0 - (damage / 100.0) * 0.7, 0.3, 1.0)
	_auto_shift(delta, throttle)
	gear = GEARS[gear_index]
	var max_gear_spd: float = GEAR_MAX_SPEED[gear] * health_ratio
	if door_open:
		max_gear_spd = minf(max_gear_spd, 24.0)
	# The accelerator takes time to build up and releases quickly
	_pedal = move_toward(_pedal, throttle, delta * (0.8 if throttle > _pedal else 3.0))
	# Rolling resistance and air drag
	if linear_velocity.length() > 0.3:
		apply_central_force(-linear_velocity.normalized() * (1100.0 + 2.9 * linear_velocity.length_squared()))

	# Engine & braking (BRAKE NEVER REVERSES!)
	engine_force = 0.0
	brake = 0.0

	if is_hb:
		brake = handbrake_force
	elif brake_in > 0.01:
		# Pure braking only! Stops bus cleanly, never goes backwards.
		brake = max_brake_force * brake_in
		if not _was_braking and _speed_kmh > 6.0 and sfx_brake:
			sfx_brake.play()
	elif engine_on and _pedal > 0.01 and gear != "N" and _shift_timer <= 0.0:
		var g: int = maxi(gear_index - 2, 0)
		var v: float = maxf(absf(forward_speed_ms), 1.0)
		var force: float = minf(DRIVE_FORCE[g], ENGINE_POWER_W / v)
		# A high gear at low speed has almost no pull
		if GEAR_MIN_KMH[g] > 0.0:
			force *= clampf(_speed_kmh / GEAR_MIN_KMH[g], 0.12, 1.0)
		force *= _pedal * health_ratio * clampf((max_gear_spd - _speed_kmh) / 4.0, 0.0, 1.0)
		# engine_force is applied by each of the two driven wheels
		engine_force = force * 0.5 * (1.0 if gear == "R" else -1.0)

	_was_braking = brake_in > 0.05

	# Update brake lights
	var brk_on: bool = brake_in > 0.05 or is_hb
	if brake_light_l:
		brake_light_l.material_override = _brake_mat_on if brk_on else _brake_mat_off
	if brake_light_r:
		brake_light_r.material_override = _brake_mat_on if brk_on else _brake_mat_off

	# Update RPM & engine audio pitch
	if not engine_on:
		_rpm_ratio = move_toward(_rpm_ratio, 0.0, delta * 1.8)
		if sfx_loop and sfx_loop.playing:
			sfx_loop.stop()
	else:
		var target_rpm: float = 0.14
		if gear == "N":
			target_rpm = 0.14 + throttle * 0.72
		elif max_gear_spd > 1.0:
			target_rpm = clampf(0.15 + (_speed_kmh / max_gear_spd) * 0.78 + throttle * 0.12, 0.15, 1.0)
		_rpm_ratio = move_toward(_rpm_ratio, target_rpm, delta * 3.5)
		if sfx_loop:
			if not sfx_loop.playing and (not sfx_start or not sfx_start.playing):
				sfx_loop.play()
			sfx_loop.pitch_scale = 0.78 + _rpm_ratio * 0.92
			sfx_loop.volume_db = -18.0 + _rpm_ratio * 9.0

	# Blinking indicators
	if indicator_mode != 0:
		_blink_timer += delta
		if _blink_timer >= 0.42:
			_blink_timer = 0.0
			_blink_on = not _blink_on
			if _blink_on and sfx_tick:
				sfx_tick.play()
	else:
		_blink_on = false
		_blink_timer = 0.0
	_update_indicator_lights()

	# Keep door leaf permanently hidden (open Dhaka local bus doorway!)
	if door_pivot:
		door_pivot.visible = false

	# Animate articulated H-gate Gear Shifter Lever smoothly into real gear gate!
	if _shifter_pivot:
		var gate_targets := {
			"R": Vector3(-0.26, 0.0, -0.24),
			"N": Vector3(0.0, 0.0, 0.0),
			"1": Vector3(0.26, 0.0, 0.22),
			"2": Vector3(-0.26, 0.0, 0.22),
			"3": Vector3(0.26, 0.0, 0.0),
			"4": Vector3(-0.26, 0.0, 0.0),
			"5": Vector3(0.26, 0.0, -0.24),
		}
		var tgt_rot: Vector3 = gate_targets.get(gear, Vector3.ZERO)
		_shifter_pivot.rotation = _shifter_pivot.rotation.lerp(tgt_rot, minf(1.0, delta * 9.0))

	# Sway hanging miniature Bangladesh flag with steering & speed
	if _bd_flag_pivot:
		_flag_phase += delta * (2.6 + _speed_kmh * 0.04)
		var sway_z: float = sin(_flag_phase) * 0.14 - _current_steer * 0.85
		var sway_x: float = cos(_flag_phase * 0.7) * 0.06
		_bd_flag_pivot.rotation = Vector3(sway_x, 0.0, sway_z)

	# Damage smoke when heavily damaged
	if damage_smoke:
		damage_smoke.emitting = damage >= 50.0 and engine_on

	if Input.is_action_just_pressed("reset_bus"):
		reset_and_repair()

	# Animate twin windshield wipers smoothly when wipers_on!
	if not _wipers.is_empty():
		if wipers_on:
			_wiper_phase += delta * 4.2
			var ang: float = -1.25 + (sin(_wiper_phase) * 0.5 + 0.5) * 1.15
			for w in _wipers:
				w.rotation.z = lerpf(w.rotation.z, ang, minf(1.0, delta * 14.0))
		else:
			for w in _wipers:
				w.rotation.z = lerpf(w.rotation.z, -1.28, minf(1.0, delta * 5.0))

	if engine_on and _speed_kmh > 1.0:
		fuel = maxf(0.0, fuel - delta * (0.018 + _speed_kmh * 0.00055))

	var state_dict := {
		"speed_kmh": _speed_kmh,
		"gear": gear,
		"gear_index": gear_index,
		"rpm": _rpm_ratio,
		"engine_on": engine_on,
		"headlight_mode": headlight_mode,
		"dipper": dipper_active,
		"indicator_mode": indicator_mode,
		"blink_on": _blink_on,
		"door_open": door_open,
		"handbrake": handbrake_on,
		"wipers_on": wipers_on,
		"fuel": fuel,
		"damage": damage,
		"max_speed": max_gear_spd,
		"pos": global_position,
		"yaw": rotation.y,
	}
	# Update live dashboard instrument cluster + embedded GPS (~10 Hz, minimal GPU cost!)
	_dash_tick = (_dash_tick + 1) % 6
	if _dash_tick == 0:
		if _dash_widget and _dash_widget.has_method("update_state"):
			_dash_widget.call("update_state", state_dict)
			if _dash_vp:
				_dash_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		if _gps_widget and _gps_widget.has_method("update_nav"):
			_gps_widget.call("update_nav", global_position, rotation.y)
			if _gps_vp:
				_gps_vp.render_target_update_mode = SubViewport.UPDATE_ONCE

	state_updated.emit(state_dict)

func _on_body_entered(body: Node) -> void:
	if _crash_cooldown > 0.0:
		return
	if body.name == "Ground":
		return
	# Gentle realistic damage scale:
	# - Tiny bump (< 4.2 m/s): 0% damage!
	# - Small bump (4.2 - 9.0 m/s): 1-2% damage
	# - Big crash (> 9.0 m/s): max 5% damage!
	var impact_spd: float = _last_speed_ms
	if impact_spd < 4.2:
		return
	_crash_cooldown = 1.25
	var dmg_add: float = 1.0 if impact_spd < 6.5 else (2.0 if impact_spd < 9.0 else clampf(3.0 + (impact_spd - 9.0) * 0.2, 3.0, 5.0))
	damage = clampf(damage + dmg_add, 0.0, 100.0)
	_apply_damage_visuals()
	if sfx_crash:
		sfx_crash.volume_db = clampf(-16.0 + impact_spd * 0.4, -16.0, -4.0)
		sfx_crash.play()
	impact_occurred.emit(clampf(dmg_add / 5.0, 0.2, 0.8))

func _apply_damage_visuals() -> void:
	var t: float = damage / 100.0
	for i in range(_body_materials.size()):
		var mat := _body_materials[i]
		var orig_c := _orig_albedos[i]
		# Realistic scratch scuffs & dulling as damage accumulates (never turns pitch black!)
		mat.albedo_color = orig_c.lerp(Color(0.56, 0.50, 0.44, orig_c.a), t * 0.42)
		mat.roughness = clampf(_orig_roughness[i] + t * 0.62, 0.0, 1.0)
	# Subtle cracked/scuffed damage decal streaks on bus side & front bumper when damaged!
	_update_scratch_decals()

var _scratch_nodes: Array[Node3D] = []
var _crack_nodes: Array[Node3D] = []

func _update_scratch_decals() -> void:
	if _scratch_nodes.is_empty() and damage >= 10.0:
		var sc_mat := StandardMaterial3D.new()
		sc_mat.albedo_color = Color(0.84, 0.80, 0.74, 0.88)
		sc_mat.roughness = 0.90
		var specs: Array = [
			[Vector3(-1.32, 1.35, -1.8), Vector3(0.025, 0.045, 1.65), 0.14],
			[Vector3( 1.32, 1.28, -0.8), Vector3(0.025, 0.055, 1.95), -0.10],
			[Vector3(-1.32, 1.15,  1.2), Vector3(0.025, 0.045, 1.40), 0.18],
			[Vector3( 0.55, 0.92, -4.74), Vector3(0.78, 0.045, 0.025), 0.08],
			[Vector3(-0.62, 0.88, -4.74), Vector3(0.72, 0.055, 0.025), -0.12],
		]
		for sp in specs:
			var m := MeshInstance3D.new()
			var bx := BoxMesh.new()
			bx.size = sp[1]
			m.mesh = bx
			m.material_override = sc_mat
			m.position = sp[0]
			m.rotation.x = float(sp[2])
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			_scratch_nodes.append(m)

	if _crack_nodes.is_empty() and damage >= 25.0:
		var cr_mat := StandardMaterial3D.new()
		cr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cr_mat.albedo_color = Color(0.92, 0.96, 1.0, 0.78)
		cr_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var cr_specs: Array = [
			[Vector3(-0.55, 2.24, -4.22), Vector3(0.46, 0.012, 0.008), 0.58],
			[Vector3(-0.42, 2.18, -4.22), Vector3(0.32, 0.010, 0.008), -0.72],
			[Vector3( 0.42, 2.26, -4.22), Vector3(0.52, 0.012, 0.008), -0.45],
			[Vector3( 0.56, 2.15, -4.22), Vector3(0.36, 0.010, 0.008), 0.86],
			[Vector3( 0.05, 2.34, -4.22), Vector3(0.62, 0.011, 0.008), 0.24],
		]
		for cs in cr_specs:
			var cm := MeshInstance3D.new()
			var cbx := BoxMesh.new()
			cbx.size = cs[1]
			cm.mesh = cbx
			cm.material_override = cr_mat
			cm.position = cs[0]
			cm.rotation.z = float(cs[2])
			cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(cm)
			_crack_nodes.append(cm)

	var show_n: int = int(clampf(damage / 16.0, 0.0, float(_scratch_nodes.size())))
	for i in range(_scratch_nodes.size()):
		_scratch_nodes[i].visible = (i < show_n)
	var show_c: int = 0 if damage < 25.0 else int(clampf((damage - 15.0) / 15.0, 0.0, float(_crack_nodes.size())))
	for i in range(_crack_nodes.size()):
		_crack_nodes[i].visible = (i < show_c)

func _update_lights() -> void:
	var beam_energy: float = 0.0
	var beam_range: float = 35.0
	var beam_angle: float = 30.0
	if dipper_active:
		beam_energy = 7.5
		beam_range = 70.0
		beam_angle = 40.0
	elif headlight_mode == 1:
		beam_energy = 3.2
		beam_range = 38.0
		beam_angle = 30.0
	elif headlight_mode == 2:
		beam_energy = 5.8
		beam_range = 62.0
		beam_angle = 36.0
	for hl in [hl_left, hl_right]:
		if hl:
			hl.light_energy = beam_energy
			hl.visible = beam_energy > 0.0
			hl.spot_range = beam_range
			hl.spot_angle = beam_angle

func _update_indicator_lights() -> void:
	var left_on: bool = _blink_on and (indicator_mode == 1 or indicator_mode == 3)
	var right_on: bool = _blink_on and (indicator_mode == 2 or indicator_mode == 3)
	if ind_fl: ind_fl.visible = left_on
	if ind_rl: ind_rl.visible = left_on
	if ind_fr: ind_fr.visible = right_on
	if ind_rr: ind_rr.visible = right_on

# --- Public API called by HUD ---

func toggle_engine() -> void:
	engine_on = not engine_on
	if engine_on:
		if sfx_off: sfx_off.stop()
		if sfx_start: sfx_start.play()
	else:
		if sfx_loop: sfx_loop.stop()
		if sfx_start: sfx_start.stop()
		if sfx_off: sfx_off.play()

## Moves through 1-5 by itself; R and N stay manual.
func _auto_shift(delta: float, throttle: float) -> void:
	_shift_timer = maxf(0.0, _shift_timer - delta)
	if gear_index < 2 or not engine_on or _shift_timer > 0.0 or _shift_anim > 0.0:
		return
	var g: int = gear_index - 2
	if g < 4 and throttle > 0.05 and _speed_kmh > UPSHIFT_KMH[g] * clampf(1.0 - damage / 160.0, 0.4, 1.0):
		shift_gear_to(gear_index + 1)
	elif g > 0 and _speed_kmh < DOWNSHIFT_KMH[g - 1] * clampf(1.0 - damage / 160.0, 0.4, 1.0):
		shift_gear_to(gear_index - 1)

func shift_gear_to(idx: int) -> void:
	var clamped: int = clampi(idx, 0, GEARS.size() - 1)
	if clamped == gear_index:
		return
	gear_index = clamped
	_shift_timer = 0.7
	_shift_anim = 1.0
	if sfx_gear:
		sfx_gear.play()

func shift_up() -> void:
	shift_gear_to(gear_index + 1)

func shift_down() -> void:
	shift_gear_to(gear_index - 1)

func play_horn() -> void:
	if sfx_horn and not sfx_horn.playing:
		sfx_horn.play()
		horn_honked.emit(global_position)

func stop_horn() -> void:
	if sfx_horn and sfx_horn.playing:
		sfx_horn.stop()

func cycle_headlights() -> void:
	headlight_mode = (headlight_mode + 1) % 3
	_update_lights()

func set_auto_headlights(on: bool) -> void:
	headlight_mode = 1 if on else 0
	_update_lights()

func set_dipper(active: bool) -> void:
	dipper_active = active
	_update_lights()

func set_indicator(mode: int) -> void:
	indicator_mode = 0 if indicator_mode == mode else mode

func toggle_door() -> void:
	door_open = not door_open
	if sfx_door:
		sfx_door.play()
	door_toggled.emit(door_open)

func toggle_handbrake() -> void:
	handbrake_on = not handbrake_on
	if sfx_brake:
		sfx_brake.play()

func toggle_wipers() -> void:
	wipers_on = not wipers_on

func set_touch_controls(throttle: float, brake_val: float, steer: float) -> void:
	touch_throttle = clampf(throttle, 0.0, 1.0)
	touch_brake = clampf(brake_val, 0.0, 1.0)
	touch_steer = clampf(steer, -1.0, 1.0)

func reset_and_repair() -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	damage = 0.0
	_apply_damage_visuals()
	global_transform = Transform3D(_spawn_transform.basis, Vector3(global_position.x, _spawn_transform.origin.y + 0.65, global_position.z))
	rotation.x = 0.0
	rotation.z = 0.0

func reset_to_start() -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	damage = 0.0
	door_open = false
	handbrake_on = false
	wipers_on = false
	fuel = 95.0
	indicator_mode = 0
	gear_index = 2
	_current_steer = 0.0
	_pedal = 0.0
	_apply_damage_visuals()
	global_transform = Transform3D(_spawn_transform.basis, _spawn_transform.origin + Vector3(0.0, 0.35, 0.0))
	rotation = Vector3.ZERO
