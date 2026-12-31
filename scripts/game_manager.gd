extends Node
class_name GameManager

## Coordinates the full Dhaka bus simulator gameplay loop from bus.html:
## - Title -> Playing -> Trip Complete / Breakdown
## - 6 Dhaka stops (Uttara -> Motijheel) with door boarding & Taka (Tk) fare income
## - 5 Traffic signals with live warnings & red-light fines (-Tk 100)
## - Horn yielding for nearby CNGs/rickshaws/cars
## - Environment cycling (Day / Sunset / Night / Rain) + audio mute
## - Procedural crisp WAV chimes for fare ding & red-light fine

signal toast_requested(msg: String, kind: String, duration: float)
signal trip_state_changed(state_name: String)
signal hud_metrics_updated(metrics: Dictionary)

@export var bus_path: NodePath
@export var highway_path: NodePath
@export var camera_rig_path: NodePath

var mode: String = "title" # "title" | "playing" | "finished"
var cash: int = 0
var pax: int = 0
var pax_total: int = 0
var violations: int = 0
var bumps: int = 0
var trip_time: float = 0.0
var sim_time: float = 0.0
var muted: bool = false

var boarding: bool = false
var board_timer: float = 0.0
var active_stop_idx: int = -1
var _stop_boarded: Array[bool] = []
var _sig_fined: Array[bool] = []
var _last_stop_hint_time: float = -10.0
var _last_auto_lamps: bool = false
var _hud_tick: float = 0.0

var _bus: BusController
var _highway: HighwayBuilder
var _cam_rig: BusCameraRig
var _sfx_ding: AudioStreamPlayer
var _sfx_fine: AudioStreamPlayer
var _route_events: RouteEventsSystem

func _ready() -> void:
	_bus = get_node_or_null(bus_path) as BusController
	_highway = get_node_or_null(highway_path) as HighwayBuilder
	_cam_rig = get_node_or_null(camera_rig_path) as BusCameraRig

	_sfx_ding = _make_tone_player([587.3, 880.0], 0.14, 0.25)
	_sfx_fine = _make_tone_player([220.0, 175.0], 0.14, 0.22)

	_route_events = RouteEventsSystem.new()
	_route_events.name = "RouteEventsSystem"
	_route_events.event_triggered.connect(_on_route_event)
	add_child(_route_events)

	if _bus:
		_bus.impact_occurred.connect(_on_bus_impact)
		if _bus.has_signal("horn_honked"):
			_bus.connect("horn_honked", _on_bus_horn)
		if _bus.has_signal("door_toggled"):
			_bus.connect("door_toggled", _on_bus_door_toggled)

	_reset_route_flags()
	if _cam_rig and _cam_rig.has_method("set_title_mode"):
		_cam_rig.call("set_title_mode", true)

func _make_tone_player(freqs: Array, step_dur: float, vol: float) -> AudioStreamPlayer:
	var mix_rate := 22050
	var step_samples := int(step_dur * float(mix_rate))
	var total := step_samples * freqs.size()
	var data := PackedByteArray()
	data.resize(total * 2)
	for i in range(total):
		var seg := mini(int(floor(float(i) / float(step_samples))), freqs.size() - 1)
		var local_t := float(i - seg * step_samples) / float(step_samples)
		var env := (1.0 - local_t) * minf(1.0, local_t * 16.0)
		var f: float = float(freqs[seg])
		var t := float(i) / float(mix_rate)
		var sample := sin(TAU * f * t) * env * vol
		var s16 := clampi(int(sample * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, s16)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = data
	var pl := AudioStreamPlayer.new()
	pl.stream = wav
	add_child(pl)
	return pl

func _reset_route_flags() -> void:
	_stop_boarded.clear()
	for i in range(DhakaRoute.STOPS.size()):
		_stop_boarded.append(i == 0)
	_sig_fined.clear()
	for i in range(DhakaRoute.SIGNALS.size()):
		_sig_fined.append(false)

func start_trip() -> void:
	cash = 0
	pax = 0
	pax_total = 0
	violations = 0
	bumps = 0
	trip_time = 0.0
	boarding = false
	board_timer = 0.0
	active_stop_idx = -1
	_reset_route_flags()
	if _route_events:
		_route_events.reset_events()
	if _highway:
		_highway.reset_stops()
		if _highway.npc_node and _highway.npc_node.has_method("reset_all"):
			_highway.npc_node.call("reset_all")
	if _bus:
		if _bus.has_method("reset_to_start"):
			_bus.call("reset_to_start")
		else:
			_bus.reset_and_repair()
	if _cam_rig and _cam_rig.has_method("set_title_mode"):
		_cam_rig.call("set_title_mode", false)
	mode = "playing"
	trip_state_changed.emit(mode)
	toast_requested.emit("Trip started! Cox's Bazar P1 -> P7", "stop", 2.8)

func return_to_menu() -> void:
	mode = "title"
	boarding = false
	if _cam_rig and _cam_rig.has_method("set_title_mode"):
		_cam_rig.call("set_title_mode", true)
	trip_state_changed.emit(mode)

func set_env_preset(preset_key: String) -> void:
	if _highway:
		_highway.set_environment_preset(preset_key)
		var lamps: bool = _highway.are_lamps_on()
		_last_auto_lamps = lamps
		if _bus and _bus.has_method("set_auto_headlights"):
			_bus.call("set_auto_headlights", lamps)

func cycle_env() -> String:
	var cur: String = _highway.get_current_env() if _highway else "day"
	var idx: int = DhakaRoute.ENV_ORDER.find(cur)
	var nxt: String = DhakaRoute.ENV_ORDER[(idx + 1) % DhakaRoute.ENV_ORDER.size()]
	set_env_preset(nxt)
	return nxt

func toggle_mute() -> bool:
	muted = not muted
	var bus_idx := AudioServer.get_bus_index("Master")
	if bus_idx >= 0:
		AudioServer.set_bus_mute(bus_idx, muted)
	return muted

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: Key = event.keycode
		if k == KEY_T:
			var env_key := cycle_env()
			toast_requested.emit("Weather: %s" % String(DhakaRoute.ENV_PRESETS[env_key]["label"]), "info", 1.5)
		elif k == KEY_M:
			var m := toggle_mute()
			toast_requested.emit("Sound OFF" if m else "Sound ON", "info", 1.2)
		elif mode == "playing" and _bus:
			if k == KEY_H:
				_bus.play_horn()
			elif k == KEY_F:
				_bus.toggle_door()
			elif k == KEY_L:
				_bus.cycle_headlights()
			elif k == KEY_Q:
				_bus.set_indicator(1)
			elif k == KEY_E:
				_bus.set_indicator(2)
	elif event is InputEventKey and not event.pressed and mode == "playing" and _bus:
		if event.keycode == KEY_H:
			_bus.stop_horn()

func _on_bus_impact(_intensity: float) -> void:
	if mode != "playing":
		return
	bumps += 1
	toast_requested.emit("Collision! Drive carefully", "warn", 1.6)
	if _bus and _bus.damage >= 100.0:
		_finish_trip(true)

func _on_bus_horn(pos: Vector3) -> void:
	if _highway and _highway.traffic_node and _highway.traffic_node.has_method("yield_to_horn"):
		var yielded: int = int(_highway.traffic_node.call("yield_to_horn", pos))
		if yielded > 0 and mode == "playing":
			toast_requested.emit("Horn: Traffic giving way...", "info", 1.3)

func _on_bus_door_toggled(is_open: bool) -> void:
	if mode != "playing" or _bus == null:
		return
	var speed_kmh: float = _bus.linear_velocity.length() * 3.6
	if is_open and speed_kmh > 10.0:
		toast_requested.emit("Stop the bus before opening the door!", "warn", 1.8)
		return
	if is_open and not boarding:
		var near_idx := _find_near_unboarded_stop()
		if near_idx != -1:
			boarding = true
			board_timer = 0.0
			active_stop_idx = near_idx
			if _highway and _highway.npc_node and _highway.npc_node.has_method("start_boarding"):
				_highway.npc_node.call("start_boarding", near_idx)
			var st: Dictionary = DhakaRoute.STOPS[near_idx]
			toast_requested.emit("%s - Helper calling passengers..." % String(st["name"]), "stop", 2.8)

func _find_near_unboarded_stop() -> int:
	if _bus == null: return -1
	var sp: Dictionary = DhakaRoute.world_to_spline(_bus.global_position)
	var bs: float = float(sp["s"])
	var bl: float = float(sp["lat"])
	for i in range(1, DhakaRoute.STOPS.size()):
		if _stop_boarded[i]: continue
		var ss: float = float(DhakaRoute.STOPS[i]["s"])
		if absf(ss - bs) < 32.0 and bl < -4.5:
			return i
	return -1

func _find_next_stop_idx() -> int:
	for i in range(1, DhakaRoute.STOPS.size()):
		if not _stop_boarded[i]:
			return i
	return DhakaRoute.STOPS.size() - 1

func _on_route_event(msg: String, kind: String, cash_delta: int, xp_delta: int, repair_bus: bool, refuel_bus: bool) -> void:
	cash = maxi(0, cash + cash_delta)
	if _route_events:
		_route_events.add_xp(xp_delta)
	if _bus:
		if repair_bus:
			_bus.damage = 0.0
			if _bus.has_method("_apply_damage_visuals"):
				_bus.call("_apply_damage_visuals")
		if refuel_bus:
			_bus.fuel = 100.0
	if kind == "warn" and _sfx_fine:
		_sfx_fine.play()
	elif kind == "stop" and _sfx_ding:
		_sfx_ding.play()
	toast_requested.emit(msg, kind, 2.6)

func _finish_trip(crashed: bool) -> void:
	if mode == "finished":
		return
	mode = "finished"
	boarding = false
	trip_state_changed.emit(mode)
	var safety := maxi(0, 100 - bumps * 7 - violations * 12)
	if not crashed and _route_events:
		_route_events.add_xp(120 + safety)
	hud_metrics_updated.emit({
		"mode": mode,
		"crashed": crashed,
		"cash": cash,
		"pax": pax,
		"pax_total": pax_total,
		"safety": safety,
		"xp": _route_events.xp if _route_events else 0,
		"rank": _route_events.get_rank_title() if _route_events else "Rookie",
		"trip_time": trip_time,
		"violations": violations,
		"bumps": bumps,
		"sim_time": sim_time,
		"stop_boarded": _stop_boarded.duplicate(),
	})

func _process(delta: float) -> void:
	sim_time += delta
	if _highway:
		_highway.sim_time = sim_time
		var cur_lamps: bool = _highway.are_lamps_on()
		if cur_lamps != _last_auto_lamps:
			_last_auto_lamps = cur_lamps
			if _bus and _bus.has_method("set_auto_headlights"):
				_bus.call("set_auto_headlights", cur_lamps)

	if mode != "playing" or _bus == null:
		return

	trip_time += delta
	var sp: Dictionary = DhakaRoute.world_to_spline(_bus.global_position)
	var bs: float = float(sp["s"])
	var speed_kmh: float = _bus.linear_velocity.length() * 3.6

	# Passenger boarding progress (6.8s so male helper steps down -> waves -> pax climb stairs & sit -> helper grabs pole!)
	if boarding and active_stop_idx > 0:
		board_timer += delta
		if board_timer >= 6.8:
			var st: Dictionary = DhakaRoute.STOPS[active_stop_idx]
			_stop_boarded[active_stop_idx] = true
			var boarded_count: int = int(st["pax_wait"])
			var fare: int = boarded_count * 35
			pax = clampi(pax - 3 + boarded_count, 4, 40)
			pax_total += boarded_count
			cash += fare
			if _route_events:
				_route_events.add_xp(boarded_count * 10)
			boarding = false
			if _highway:
				_highway.mark_stop_boarded(active_stop_idx, true)
			if _bus.door_open:
				_bus.toggle_door()
			if _sfx_ding:
				_sfx_ding.play()
			toast_requested.emit("+%d pax | +Tk %d fare!" % [boarded_count, fare], "stop", 2.8)
			if active_stop_idx == DhakaRoute.STOPS.size() - 1:
				_finish_trip(false)
			active_stop_idx = -1

	# AUTO passenger boarding at bus stops — NO manual DOOR button press needed!
	var near_idx := _find_near_unboarded_stop()
	if near_idx != -1 and not boarding:
		if speed_kmh < 12.0:
			boarding = true
			board_timer = 0.0
			active_stop_idx = near_idx
			if _highway and _highway.npc_node and _highway.npc_node.has_method("start_boarding"):
				_highway.npc_node.call("start_boarding", near_idx)
			var st_auto: Dictionary = DhakaRoute.STOPS[near_idx]
			toast_requested.emit("%s - Auto boarding passengers..." % String(st_auto["name"]), "stop", 2.8)
		elif sim_time - _last_stop_hint_time > 3.5:
			_last_stop_hint_time = sim_time
			toast_requested.emit("%s stop! Slow down to auto-board" % String(DhakaRoute.STOPS[near_idx]["name"]), "stop", 2.2)

	var sig_banner := {"show": false, "state": "green", "text": ""}
	for i in range(DhakaRoute.SIGNALS.size()):
		var sg: Dictionary = DhakaRoute.SIGNALS[i]
		var d_ahead: float = float(sg["s"]) - bs
		var s_state := DhakaRoute.get_signal_state(i, sim_time)
		if d_ahead > -2.0 and d_ahead < 52.0:
			sig_banner["show"] = true
			sig_banner["state"] = s_state
			if s_state == "red": sig_banner["text"] = "RED LIGHT - STOP! (%dm)" % maxi(0, int(d_ahead))
			elif s_state == "yellow": sig_banner["text"] = "YELLOW - GET READY"
			else: sig_banner["text"] = "GREEN - GO!"
		if not _sig_fined[i] and d_ahead < 1.0 and d_ahead > -6.0 and s_state == "red" and speed_kmh > 15.0:
			_sig_fined[i] = true
			violations += 1
			cash = maxi(0, cash - 100)
			if _sfx_fine: _sfx_fine.play()
			toast_requested.emit("RED LIGHT VIOLATION! Fine -Tk 100", "warn", 2.8)

	if bs >= DhakaRoute.ROUTE_END_S - 18.0 and not _stop_boarded[DhakaRoute.STOPS.size() - 1]:
		_finish_trip(false)

	if _route_events:
		_route_events.update_route_events(bs, speed_kmh, _bus.damage, _bus.fuel)

	# Throttle HUD & Minimap broadcasts to 10 Hz for silky 60 FPS on Android!
	_hud_tick += delta
	if _hud_tick < 0.10:
		return
	_hud_tick = 0.0

	var next_idx := _find_next_stop_idx()
	var next_st: Dictionary = DhakaRoute.STOPS[next_idx]
	var next_dist := maxi(0, int(float(next_st["s"]) - bs))
	var progress := clampf(bs / maxf(1.0, DhakaRoute.ROUTE_END_S), 0.0, 1.0)
	var board_pct := clampf(board_timer / 6.8, 0.0, 1.0) if boarding else 0.0
	var traffic_snap: Array = []
	if _highway and _highway.traffic_node and _highway.traffic_node.has_method("get_traffic_snapshot"):
		traffic_snap = _highway.traffic_node.call("get_traffic_snapshot")
	var jam_now: Dictionary = DhakaRoute.get_jam_at_s(bs)

	hud_metrics_updated.emit({
		"mode": mode,
		"crashed": false,
		"cash": cash,
		"pax": pax,
		"pax_total": pax_total,
		"next_stop_name": String(next_st["name"]),
		"next_stop_dist": next_dist,
		"next_stop_idx": next_idx,
		"progress": progress,
		"boarding": boarding,
		"board_pct": board_pct,
		"board_stop_name": String(DhakaRoute.STOPS[active_stop_idx]["name"]) if active_stop_idx > 0 else "",
		"signal_banner": sig_banner,
		"jam_label": String(jam_now["label"]),
		"jam_color": jam_now["color"],
		"env_label": _highway.get_env_label() if _highway else "AUTO",
		"traffic_snap": traffic_snap,
		"bus_s": bs,
		"bus_lat": float(sp["lat"]),
		"sim_time": sim_time,
		"stop_boarded": _stop_boarded.duplicate(),
		"safety": maxi(0, 100 - bumps * 7 - violations * 12),
		"xp": _route_events.xp if _route_events else 0,
		"rank": _route_events.get_rank_title() if _route_events else "Rookie",
		"trip_time": trip_time,
		"violations": violations,
		"bumps": bumps,
	})
