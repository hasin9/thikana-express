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
	steering_wheel = bus_visual.find_child("SteeringWheel", true, false) as Node3D
	for n in ["Hand_R", "Hand_L"]:
		var h := bus_visual.find_child(n, true, false) as Node3D
		if h:
			_hands.append(h)
	_build_driver()
	# Warm cabin fill so the interior is not tinted by the sky.
	var cabin := OmniLight3D.new()
	cabin.light_color = Color(1.0, 0.76, 0.52)
	cabin.light_energy = 0.9
	cabin.omni_range = 2.4
	cabin.position = Vector3(0.35, 2.7, -3.0)
	add_child(cabin)
	# Wheel meshes follow the physics wheels, so they spin, steer and ride the suspension.
	for id in ["FL", "FR", "RL", "RR"]:
		var mesh_root := bus_visual.find_child("Wheel_" + id, true, false) as Node3D
		var wheel := get_node_or_null("Wheel" + id) as Node3D
		if mesh_root and wheel:
			mesh_root.reparent(wheel, false)
			mesh_root.transform = Transform3D.IDENTITY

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

	# Smooth door open/close animation
	var door_target: float = 1.0 if door_open else 0.0
	_door_anim = move_toward(_door_anim, door_target, delta * 2.2)
	if door_pivot:
		door_pivot.rotation_degrees.y = _door_anim * -78.0

	# Damage smoke when heavily damaged
	if damage_smoke:
		damage_smoke.emitting = damage >= 50.0 and engine_on

	if Input.is_action_just_pressed("reset_bus"):
		reset_and_repair()

	state_updated.emit({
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
		"damage": damage,
		"max_speed": max_gear_spd,
		"pos": global_position,
		"yaw": rotation.y,
	})

func _on_body_entered(body: Node) -> void:
	if _crash_cooldown > 0.0:
		return
	if body.name == "Ground":
		return
	var impact_spd: float = _last_speed_ms
	if impact_spd < 2.2:
		return
	_crash_cooldown = 0.45
	var dmg_add: float = clampf((impact_spd - 1.5) * 3.8, 3.0, 28.0)
	damage = clampf(damage + dmg_add, 0.0, 100.0)
	_apply_damage_visuals()
	if sfx_crash:
		sfx_crash.volume_db = clampf(-12.0 + impact_spd * 0.7, -12.0, 2.0)
		sfx_crash.play()
	impact_occurred.emit(clampf(impact_spd / 18.0, 0.2, 1.0))

func _apply_damage_visuals() -> void:
	var t: float = damage / 100.0
	for i in range(_body_materials.size()):
		var mat := _body_materials[i]
		var orig_c := _orig_albedos[i]
		# Darken and scuff bus body surface as damage increases
		mat.albedo_color = orig_c.lerp(Color(0.28, 0.24, 0.20, orig_c.a), t * 0.48)
		mat.roughness = clampf(_orig_roughness[i] + t * 0.55, 0.0, 1.0)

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
	indicator_mode = 0
	gear_index = 2
	_current_steer = 0.0
	_pedal = 0.0
	_apply_damage_visuals()
	global_transform = Transform3D(_spawn_transform.basis, _spawn_transform.origin + Vector3(0.0, 0.35, 0.0))
	rotation = Vector3.ZERO
