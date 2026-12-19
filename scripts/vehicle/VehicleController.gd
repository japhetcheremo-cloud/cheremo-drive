class_name VehicleController
extends VehicleBody3D
## Realistic 3D vehicle physics controller with ignition, P/R/N/D gearbox, lights, door, and telemetry.

enum Gear { P, R, N, D }

signal telemetry_updated(data: Dictionary)
signal collision_occurred(impact_speed: float)
signal player_exit_requested(exit_transform: Transform3D)

var vehicle_id: String = "sedan"
var spec: Dictionary = {}
var refs: Dictionary = {}

# Engine & Transmission
var engine_running: bool = false
var is_cranking: bool = false
var current_gear: Gear = Gear.P
var rpm: float = 0.0
var speed_kmh: float = 0.0
var fuel_level: float = 1.0
var odometer_km: float = 0.0

# Inputs (set by HUD or Keyboard)
var input_steer: float = 0.0
var input_throttle: float = 0.0
var input_brake: float = 0.0
var handbrake_active: bool = true
var horn_active: bool = false

# Vehicle Systems
var headlight_mode: int = 0 # 0=Off, 1=Low, 2=High
var left_indicator: bool = false
var right_indicator: bool = false
var hazard_lights: bool = false
var seatbelt_on: bool = false
var door_open: bool = false
var player_inside: bool = true

var _steer_angle: float = 0.0
var _indicator_timer: float = 0.0
var _indicator_blink_on: bool = false
var _door_angle: float = 0.0
var _last_speed: float = 0.0
var _collision_cooldown: float = 0.0
var _crank_timer: float = 0.0

func setup(v_id: String, paint_hex: String) -> void:
	vehicle_id = v_id
	spec = GameManager.get_vehicle_spec(v_id)
	mass = float(spec.get("mass", 1350.0))
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.25, 0)
	odometer_km = float(SaveManager.data["odometer_km"].get(v_id, 0.0))
	refs = VehicleBuilder.build_vehicle_visuals(self, spec, paint_hex)
	contact_monitor = true
	max_contacts_reported = 4

func start_engine() -> void:
	if engine_running or is_cranking or fuel_level <= 0.01:
		return
	is_cranking = true
	_crank_timer = 0.65
	AudioManager.play_engine_start()

func stop_engine() -> void:
	if not engine_running and not is_cranking:
		return
	engine_running = false
	is_cranking = false
	rpm = 0.0
	AudioManager.play_engine_stop()

func toggle_engine() -> void:
	if engine_running or is_cranking:
		stop_engine()
	else:
		start_engine()

func set_gear(new_gear: Gear) -> void:
	if current_gear == new_gear:
		return
	current_gear = new_gear
	AudioManager.play_gear_shift()

func cycle_headlights() -> void:
	headlight_mode = (headlight_mode + 1) % 3
	_update_headlight_visuals()

func toggle_left_indicator() -> void:
	left_indicator = not left_indicator
	if left_indicator:
		right_indicator = false
	_reset_blink()

func toggle_right_indicator() -> void:
	right_indicator = not right_indicator
	if right_indicator:
		left_indicator = false
	_reset_blink()

func toggle_hazard() -> void:
	hazard_lights = not hazard_lights
	_reset_blink()

func toggle_door() -> void:
	door_open = not door_open

func toggle_seatbelt() -> void:
	seatbelt_on = not seatbelt_on

func request_exit() -> void:
	if speed_kmh > 5.0:
		return
	door_open = true
	player_inside = false
	var exit_pos := global_transform.origin + global_transform.basis.x * -1.75
	var exit_xf := Transform3D(global_transform.basis, exit_pos)
	player_exit_requested.emit(exit_xf)

func _reset_blink() -> void:
	_indicator_timer = 0.0
	_indicator_blink_on = true

func _physics_process(delta: float) -> void:
	_collision_cooldown = maxf(0.0, _collision_cooldown - delta)

	# Combine keyboard fallback when player is inside
	var kb_steer := Input.get_axis("steer_right", "steer_left")
	var kb_throttle := Input.get_action_strength("throttle")
	var kb_brake := Input.get_action_strength("brake")
	var kb_handbrake := Input.is_action_pressed("handbrake")

	var effective_steer := clampf(input_steer + kb_steer, -1.0, 1.0) if player_inside else 0.0
	var effective_throttle := clampf(maxf(input_throttle, kb_throttle), 0.0, 1.0) if player_inside else 0.0
	var effective_brake := clampf(maxf(input_brake, kb_brake), 0.0, 1.0) if player_inside else 0.0
	var effective_hb := handbrake_active or (kb_handbrake and player_inside)

	# Cranking state
	if is_cranking:
		_crank_timer -= delta
		rpm = 450.0
		if _crank_timer <= 0.0:
			is_cranking = false
			engine_running = true
			rpm = 850.0

	# Speed & Odometer
	var forward_vel := -linear_velocity.dot(global_transform.basis.z)
	speed_kmh = absf(linear_velocity.length() * 3.6)
	if speed_kmh > 0.5:
		var dist_km := (speed_kmh / 3600.0) * delta
		odometer_km += dist_km
		SaveManager.data["odometer_km"][vehicle_id] = odometer_km
		SaveManager.data["stats"]["total_distance_km"] = float(SaveManager.data["stats"].get("total_distance_km", 0.0)) + dist_km

	# Collision detection via sudden velocity drop
	if _last_speed - speed_kmh > 18.0 and _collision_cooldown <= 0.0:
		_collision_cooldown = 0.75
		AudioManager.play_collision()
		SaveManager.data["stats"]["collisions"] = int(SaveManager.data["stats"].get("collisions", 0)) + 1
		collision_occurred.emit(_last_speed - speed_kmh)
	_last_speed = speed_kmh

	# Steering
	var sens := float(SaveManager.data["settings"].get("control_sensitivity", 1.0))
	var target_steer := effective_steer * float(spec.get("max_steer", 0.48)) * clampf(sens, 0.5, 1.6)
	# Speed-sensitive steering damping
	var speed_factor := clampf(1.0 - (speed_kmh / 220.0) * 0.45, 0.45, 1.0)
	_steer_angle = move_toward(_steer_angle, target_steer * speed_factor, delta * 3.2)
	steering = _steer_angle

	# Animate cockpit steering wheel
	var sw: Node3D = refs.get("sw_pivot")
	if sw:
		sw.rotation.z = (_steer_angle / float(spec.get("max_steer", 0.48))) * deg_to_rad(210.0)

	# Engine Force & Braking
	var max_spd := float(spec.get("max_speed_kmh", 175.0))
	var eng_force := float(spec.get("engine_force", 1950.0))
	var brk_force := float(spec.get("brake_force", 58.0))

	if not engine_running:
		# Vehicle MUST NOT move until engine is started
		engine_force = 0.0
		brake = brk_force if (effective_hb or effective_brake > 0.0 or current_gear == Gear.P) else 4.0
		rpm = move_toward(rpm, 0.0, delta * 2400.0)
	else:
		# Fuel consumption
		fuel_level = maxf(0.0, fuel_level - (0.00018 + effective_throttle * 0.00045) * delta)
		if fuel_level <= 0.0:
			stop_engine()

		if current_gear == Gear.P:
			engine_force = 0.0
			brake = brk_force * 1.3
			rpm = move_toward(rpm, 850.0 + effective_throttle * 1800.0, delta * 3000.0)
		elif current_gear == Gear.N:
			engine_force = 0.0
			brake = brk_force * effective_brake + (brk_force * 1.2 if effective_hb else 0.0)
			var target_n_rpm := 850.0 + effective_throttle * 5200.0
			rpm = move_toward(rpm, target_n_rpm, delta * 4500.0)
		elif current_gear == Gear.D:
			if speed_kmh < max_spd:
				var torque_curve := clampf(1.15 - (speed_kmh / max_spd) * 0.55, 0.45, 1.15)
				# Visual front is -Z, so negative engine_force drives forward
				engine_force = -effective_throttle * eng_force * torque_curve
			else:
				engine_force = 0.0
			brake = effective_brake * brk_force + (brk_force * 1.2 if effective_hb else 0.0)
			# Simulated 6-speed automatic RPM sweep
			var gear_ratio := fmod(speed_kmh, 36.0) / 36.0
			var target_d_rpm := 900.0 + gear_ratio * 4200.0 + effective_throttle * 1600.0
			rpm = move_toward(rpm, clampf(target_d_rpm, 850.0, 7200.0), delta * 3800.0)
		elif current_gear == Gear.R:
			if speed_kmh < 45.0:
				engine_force = effective_throttle * eng_force * 0.72
			else:
				engine_force = 0.0
			brake = effective_brake * brk_force + (brk_force * 1.2 if effective_hb else 0.0)
			var target_r_rpm := 900.0 + (speed_kmh / 45.0) * 3500.0 + effective_throttle * 1200.0
			rpm = move_toward(rpm, clampf(target_r_rpm, 850.0, 6200.0), delta * 3500.0)

		# Prevent rolling when stopped with no throttle
		if effective_throttle < 0.05 and speed_kmh < 1.2 and (current_gear == Gear.D or current_gear == Gear.R):
			brake = maxf(brake, 8.0)

	# Audio updates
	AudioManager.update_engine_sound(engine_running, rpm / 7000.0, effective_throttle)
	AudioManager.set_horn(horn_active and player_inside)
	AudioManager.set_brake_screech((effective_brake > 0.6 or effective_hb) and speed_kmh > 22.0)

	# Visual animations & lights
	_update_door_animation(delta)
	_update_lights(delta, effective_brake, effective_hb)

	# Emit telemetry for HUD
	telemetry_updated.emit({
		"speed_kmh": speed_kmh,
		"rpm": rpm,
		"fuel": fuel_level,
		"gear": ["P", "R", "N", "D"][current_gear],
		"engine_running": engine_running,
		"is_cranking": is_cranking,
		"odometer_km": odometer_km,
		"seatbelt": seatbelt_on,
		"headlight_mode": headlight_mode,
		"left_ind": left_indicator or hazard_lights,
		"right_ind": right_indicator or hazard_lights,
		"blink_on": _indicator_blink_on,
		"handbrake": effective_hb,
		"door_open": door_open,
		"forward_vel": forward_vel
	})

func _update_door_animation(delta: float) -> void:
	var door: Node3D = refs.get("door_pivot")
	if door:
		var target := deg_to_rad(-62.0) if door_open else 0.0
		_door_angle = move_toward(_door_angle, target, delta * 3.8)
		door.rotation.y = _door_angle

func _update_headlight_visuals() -> void:
	var hl_mat: StandardMaterial3D = refs.get("hl_mat")
	var spots: Array = refs.get("hl_spots", [])
	var energy := 0.0
	var spot_energy := 0.0
	var spot_range := 36.0
	match headlight_mode:
		1:
			energy = 2.2
			spot_energy = 4.5
			spot_range = 36.0
		2:
			energy = 4.5
			spot_energy = 8.5
			spot_range = 62.0
	if hl_mat:
		hl_mat.emission_energy_multiplier = energy
	for s in spots:
		if s is SpotLight3D:
			s.light_energy = spot_energy
			s.spot_range = spot_range

func _update_lights(delta: float, brk: float, hb: bool) -> void:
	var bl_mat: StandardMaterial3D = refs.get("bl_mat")
	if bl_mat:
		bl_mat.emission_energy_multiplier = 3.2 if (brk > 0.1 or hb) else (0.6 if headlight_mode > 0 else 0.15)

	var rl_mat: StandardMaterial3D = refs.get("rl_mat")
	if rl_mat:
		rl_mat.emission_energy_multiplier = 2.8 if (engine_running and current_gear == Gear.R) else 0.0

	var any_ind := left_indicator or right_indicator or hazard_lights
	if any_ind:
		_indicator_timer += delta
		if _indicator_timer >= 0.42:
			_indicator_timer = 0.0
			_indicator_blink_on = not _indicator_blink_on
			if _indicator_blink_on:
				AudioManager.play_indicator_tick()
	else:
		_indicator_blink_on = false
		_indicator_timer = 0.0

	var il_mat: StandardMaterial3D = refs.get("il_mat")
	var ir_mat: StandardMaterial3D = refs.get("ir_mat")
	if il_mat:
		il_mat.emission_energy_multiplier = 3.5 if (_indicator_blink_on and (left_indicator or hazard_lights)) else 0.0
	if ir_mat:
		ir_mat.emission_energy_multiplier = 3.5 if (_indicator_blink_on and (right_indicator or hazard_lights)) else 0.0
