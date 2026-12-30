extends Node3D
class_name BusCameraRig

## 3 Camera Modes for Thikana Express:
## 1. CHASE  - Smooth rear follow cam
## 2. DRIVER - Cockpit view with sleek interior dashboard frame
## 3. ORBIT  - 360-degree touch/mouse drag around the entire bus

enum Mode { CHASE, DRIVER, ORBIT }

const MODE_NAMES := {
	Mode.CHASE: "REAR",
	Mode.DRIVER: "DRIVER",
	Mode.ORBIT: "360 VIEW",
}

@export var target_path: NodePath
@export var follow_speed: float = 8.0
@export var look_speed: float = 10.0

@onready var camera: Camera3D = $Camera3D

var _target: Node3D
var _mode: Mode = Mode.CHASE
var _title_mode: bool = false
var _title_time: float = 0.0
var _current_look_at: Vector3 = Vector3.ZERO
var _shake: float = 0.0
var _rng := RandomNumberGenerator.new()

# Orbit state (touch / mouse drag)
var _orbit_yaw: float = 0.45
var _orbit_pitch: float = 0.24
var _orbit_dist: float = 11.5
var _dragging: bool = false
var _head_yaw: float = 0.0
var _head_pitch: float = 0.0
var _looking: bool = false
var _mirrors: Array[SubViewport] = []
var _mirror_cams: Array[Camera3D] = []
var _mirror_tick: int = 0

func _ready() -> void:
	_rng.randomize()
	if target_path != NodePath(""):
		_target = get_node_or_null(target_path) as Node3D
		if _target and _target.has_signal("impact_occurred"):
			_target.connect("impact_occurred", _on_impact)

	if _target:
		global_position = _target.to_global(Vector3(0.0, 4.4, 11.5))
		_current_look_at = _target.to_global(Vector3(0.0, 2.0, -3.5))
		look_at(_current_look_at, Vector3.UP)

func _unhandled_input(event: InputEvent) -> void:
	if _mode == Mode.DRIVER:
		var rel := Vector2.ZERO
		if event is InputEventScreenTouch:
			_looking = event.pressed
		elif event is InputEventScreenDrag:
			rel = event.relative
		elif event is InputEventMouseButton and not DisplayServer.is_touchscreen_available():
			_looking = event.pressed
		elif event is InputEventMouseMotion and _looking and not DisplayServer.is_touchscreen_available():
			rel = event.relative
		_head_yaw = clampf(_head_yaw - rel.x * 0.005, -1.9, 1.9)
		_head_pitch = clampf(_head_pitch - rel.y * 0.003, -0.5, 0.3)
		return
	if _mode != Mode.ORBIT:
		return
	if event is InputEventScreenTouch:
		_dragging = event.pressed
	elif event is InputEventScreenDrag:
		_orbit_yaw -= event.relative.x * 0.0085
		_orbit_pitch = clampf(_orbit_pitch + event.relative.y * 0.0065, -0.10, 1.15)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		_orbit_yaw -= event.relative.x * 0.0075
		_orbit_pitch = clampf(_orbit_pitch + event.relative.y * 0.006, -0.10, 1.15)

func _physics_process(delta: float) -> void:
	if _target == null:
		return

	if _title_mode:
		_title_time += delta
		var sway: float = sin(_title_time * 0.25) * 3.8
		var bob: float = sin(_title_time * 0.35) * 0.45
		var t_pos: Vector3 = _target.to_global(Vector3(-6.2 + sway, 4.4 + bob, -15.5))
		var t_look: Vector3 = _target.to_global(Vector3(1.6, 2.7, 1.5))
		global_position = global_position.lerp(t_pos, clampf(4.0 * delta, 0.0, 1.0))
		_current_look_at = _current_look_at.lerp(t_look, clampf(5.0 * delta, 0.0, 1.0))
		if global_position.distance_squared_to(_current_look_at) > 0.001:
			look_at(_current_look_at, Vector3.UP)
		return

	if Input.is_action_just_pressed("toggle_camera"):
		cycle_camera()

	var desired_pos: Vector3
	var desired_look: Vector3

	match _mode:
		Mode.CHASE:
			desired_pos = _target.to_global(Vector3(0.0, 4.4, 11.4))
			desired_look = _target.to_global(Vector3(0.0, 2.0, -3.5))
			global_position = global_position.lerp(desired_pos, clampf(follow_speed * delta, 0.0, 1.0))
			_current_look_at = _current_look_at.lerp(desired_look, clampf(look_speed * delta, 0.0, 1.0))
		Mode.DRIVER:
			desired_pos = _target.to_global(Vector3(0.62, 2.55, -2.95))
			desired_look = _target.to_global(Vector3(0.38, 1.35, -6.0))
			if not _looking:
				_head_yaw = lerpf(_head_yaw, 0.0, clampf(3.0 * delta, 0.0, 1.0))
				_head_pitch = lerpf(_head_pitch, 0.0, clampf(3.0 * delta, 0.0, 1.0))
			var pitch := -0.3 + _head_pitch
			var dir := Vector3(-sin(_head_yaw) * cos(pitch), sin(pitch), -cos(_head_yaw) * cos(pitch))
			desired_pos = _target.to_global(Vector3(0.65, 2.56, -3.17))
			global_position = desired_pos
			_current_look_at = desired_pos + _target.global_transform.basis * dir * 5.0
		Mode.ORBIT:
			var center: Vector3 = _target.to_global(Vector3(0.0, 2.0, 0.0))
			var offset := Vector3(
				sin(_orbit_yaw) * cos(_orbit_pitch) * _orbit_dist,
				sin(_orbit_pitch) * _orbit_dist,
				cos(_orbit_yaw) * cos(_orbit_pitch) * _orbit_dist
			)
			desired_pos = center + offset
			global_position = global_position.lerp(desired_pos, clampf(10.0 * delta, 0.0, 1.0))
			_current_look_at = center

	_update_mirrors()

	if global_position.distance_squared_to(_current_look_at) > 0.001:
		look_at(_current_look_at, Vector3.UP)

	# Apply collision impact shake
	if _shake > 0.005:
		_shake = move_toward(_shake, 0.0, delta * 2.8)
		camera.h_offset = _rng.randf_range(-_shake, _shake) * 0.25
		camera.v_offset = _rng.randf_range(-_shake, _shake) * 0.25
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0

func _on_impact(intensity: float) -> void:
	_shake = maxf(_shake, intensity)

## Sleek BUSSID-style exterior side mirrors bolted cleanly behind the housing (NO rods sticking through!)
func _build_mirrors() -> void:
	var housing_mat := StandardMaterial3D.new()
	housing_mat.albedo_color = Color(0.07, 0.08, 0.10)
	housing_mat.roughness = 0.38
	housing_mat.metallic = 0.30
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.16, 0.18, 0.21)
	trim_mat.roughness = 0.52
	trim_mat.metallic = 0.45

	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		var vp := SubViewport.new()
		vp.size = Vector2i(144, 240)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(vp)
		var cam := Camera3D.new()
		cam.fov = 46.0
		cam.far = 160.0
		vp.add_child(cam)
		_mirrors.append(vp)
		_mirror_cams.append(cam)

		# Solid bracket plate bolted onto the outside of the A-pillar (x = +-1.27, z = -4.25)
		var pillar_plate := MeshInstance3D.new()
		var pm := BoxMesh.new(); pm.size = Vector3(0.06, 0.22, 0.12)
		pillar_plate.mesh = pm; pillar_plate.material_override = housing_mat
		pillar_plate.position = Vector3(side * 1.28, 2.34, -4.26)
		_target.add_child(pillar_plate)

		# Swept exterior gooseneck arm curving OUTWARD & FORWARD cleanly BEHIND the mirror head!
		var arm_out := MeshInstance3D.new()
		var ao_m := CylinderMesh.new()
		ao_m.top_radius = 0.018; ao_m.bottom_radius = 0.022; ao_m.height = 0.32; ao_m.radial_segments = 10
		arm_out.mesh = ao_m; arm_out.material_override = housing_mat
		arm_out.position = Vector3(side * 1.44, 2.34, -4.34)
		arm_out.rotation_degrees = Vector3(0.0, side * 28.0, 90.0)
		_target.add_child(arm_out)

		var arm_dn := MeshInstance3D.new()
		var ad_m := CylinderMesh.new()
		ad_m.top_radius = 0.017; ad_m.bottom_radius = 0.019; ad_m.height = 0.18; ad_m.radial_segments = 10
		arm_dn.mesh = ad_m; arm_dn.material_override = housing_mat
		arm_dn.position = Vector3(side * 1.56, 2.26, -4.41)
		_target.add_child(arm_dn)

		# Aerodynamic rounded mirror head floating smoothly off the rear arm!
		var casing := Node3D.new()
		casing.position = Vector3(side * 1.58, 2.18, -4.38)
		_target.add_child(casing)

		var back_box := MeshInstance3D.new()
		var bb := BoxMesh.new(); bb.size = Vector3(0.22, 0.38, 0.055)
		back_box.mesh = bb; back_box.material_override = housing_mat
		casing.add_child(back_box)

		# Raised bezel rim framing the glass cleanly
		var rim_top := MeshInstance3D.new()
		var rt_m := BoxMesh.new(); rt_m.size = Vector3(0.226, 0.018, 0.068)
		rim_top.mesh = rt_m; rim_top.material_override = trim_mat
		rim_top.position = Vector3(0.0, 0.185, 0.008)
		casing.add_child(rim_top)
		var rim_bot := MeshInstance3D.new()
		rim_bot.mesh = rt_m; rim_bot.material_override = trim_mat
		rim_bot.position = Vector3(0.0, -0.185, 0.008)
		casing.add_child(rim_bot)

		# Crisp live mirror glass tucked cleanly INSIDE the black housing facing driver!
		var quad := MeshInstance3D.new()
		var mesh := QuadMesh.new(); mesh.size = Vector2(0.185, 0.335)
		quad.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture = vp.get_texture()
		mat.uv1_scale = Vector3(-1.0, 1.0, 1.0)
		mat.uv1_offset = Vector3(1.0, 0.0, 0.0)
		quad.material_override = mat
		quad.position = Vector3(0.0, 0.0, 0.030)
		casing.add_child(quad)

		casing.look_at(_target.to_global(Vector3(0.65, 2.46, -3.17)), Vector3.UP, true)

func _update_mirrors() -> void:
	if _mirrors.is_empty():
		_build_mirrors()
	# Throttled 10 Hz live reflection only in DRIVER view (big mobile FPS boost!)
	_mirror_tick = (_mirror_tick + 1) % 6
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_mirror_cams[i].global_transform = Transform3D(_target.global_transform.basis * Basis(Vector3.UP, PI + side * 0.16), _target.to_global(Vector3(side * 1.56, 2.26, -4.34)))
		if _mode == Mode.DRIVER and _mirror_tick == i * 3:
			_mirrors[i].render_target_update_mode = SubViewport.UPDATE_ONCE

func cycle_camera() -> String:
	_mode = ((_mode + 1) % 3) as Mode
	if camera:
		camera.near = 0.05
		camera.fov = 72.0 if _mode == Mode.DRIVER else 62.0
	return MODE_NAMES[_mode]

func set_title_mode(active: bool) -> void:
	_title_mode = active
	if camera:
		camera.near = 0.1
		camera.fov = 58.0 if active else (72.0 if _mode == Mode.DRIVER else 62.0)

func get_mode_name() -> String:
	return MODE_NAMES[_mode]
