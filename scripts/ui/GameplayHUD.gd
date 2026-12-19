extends Control
## Full landscape driving HUD with touch controls, digital dashboard, ignition, gearbox, and overlays.

var _vehicle: VehicleController
var _player: PlayerController
var _camera: CameraRig
var _weather: DayNightWeather
var _mode_mgr: ModeManager

# Controls state
var _steer_left_held: bool = false
var _steer_right_held: bool = false
var _throttle_held: bool = false
var _brake_held: bool = false
var _horn_held: bool = false

# UI References
var _wheel_ctrl: SteeringWheelControl
var _steer_btns_box: HBoxContainer
var _lbl_speed: Label
var _lbl_rpm: Label
var _rpm_bar: ProgressBar
var _fuel_bar: ProgressBar
var _lbl_gear: Label
var _lbl_odo: Label
var _lbl_warnings: Label
var _lbl_objective: Label
var _lbl_timer: Label
var _btn_start: Button
var _btn_hb: Button
var _btn_lights: Button
var _btn_seatbelt: Button
var _btn_ind_l: Button
var _btn_ind_r: Button
var _btn_hazard: Button
var _gear_btns: Dictionary = {}

var _driving_layer: Control
var _onfoot_layer: Control
var _btn_enter_car: Button
var _walk_fwd: bool = false
var _walk_back: bool = false
var _walk_left: bool = false
var _walk_right: bool = false

var _result_panel: PanelContainer
var _result_title: Label
var _result_desc: Label
var _pause_panel: PanelContainer

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build_ui()

func bind(v: VehicleController, p: PlayerController, cam: CameraRig, w: DayNightWeather, m: ModeManager) -> void:
	_vehicle = v
	_player = p
	_camera = cam
	_weather = w
	_mode_mgr = m
	_vehicle.telemetry_updated.connect(_on_telemetry)
	_mode_mgr.objective_updated.connect(_on_objective)
	_mode_mgr.mode_completed.connect(_on_mode_completed)
	_mode_mgr.mode_failed.connect(_on_mode_failed)
	_refresh_steering_mode()

func _refresh_steering_mode() -> void:
	var sm := int(SaveManager.data["settings"].get("steering_mode", 0))
	if _wheel_ctrl:
		_wheel_ctrl.visible = (sm == 0)
	if _steer_btns_box:
		_steer_btns_box.visible = (sm == 1)

func _build_ui() -> void:
	# TOP BAR
	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 12
	top_bar.offset_right = -12
	top_bar.offset_top = 8
	top_bar.offset_bottom = 56
	top_bar.add_theme_constant_override("separation", 8)
	add_child(top_bar)

	var obj_panel := PanelContainer.new()
	UITheme.style_panel(obj_panel, UITheme.BG_DARK, UITheme.ACCENT_RED, 8)
	obj_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(obj_panel)

	var obj_hbox := HBoxContainer.new()
	obj_panel.add_child(obj_hbox)
	_lbl_objective = Label.new()
	_lbl_objective.text = "FREE DRIVE"
	_lbl_objective.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	obj_hbox.add_child(_lbl_objective)

	_lbl_timer = Label.new()
	_lbl_timer.text = ""
	_lbl_timer.add_theme_color_override("font_color", UITheme.ACCENT_RED_GLOW)
	obj_hbox.add_child(_lbl_timer)

	var btn_cam := _make_top_btn("CAM", func():
		if _camera:
			var m := _camera.cycle_mode()
			btn_cam_label_update(m)
	)
	btn_cam.name = "BtnCam"
	top_bar.add_child(btn_cam)

	var btn_time := _make_top_btn("DAY/NIGHT", func():
		if _weather:
			_weather.toggle_day_night()
	)
	top_bar.add_child(btn_time)

	var btn_weather := _make_top_btn("WEATHER", func():
		if _weather:
			_weather.cycle_weather()
	)
	top_bar.add_child(btn_weather)

	var btn_pause := _make_top_btn("MENU", func():
		_pause_panel.visible = not _pause_panel.visible
		get_tree().paused = _pause_panel.visible
	)
	top_bar.add_child(btn_pause)

	# DRIVING LAYER
	_driving_layer = Control.new()
	_driving_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_driving_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_driving_layer)

	# Bottom-left: Steering + Vehicle Systems
	var left_vbox := VBoxContainer.new()
	left_vbox.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	left_vbox.offset_left = 14
	left_vbox.offset_bottom = -12
	left_vbox.offset_top = -255
	left_vbox.offset_right = 330
	left_vbox.add_theme_constant_override("separation", 8)
	_driving_layer.add_child(left_vbox)

	var sys_row := HBoxContainer.new()
	sys_row.add_theme_constant_override("separation", 4)
	left_vbox.add_child(sys_row)

	_btn_ind_l = _make_sys_btn("◀", func(): if _vehicle: _vehicle.toggle_left_indicator())
	_btn_hazard = _make_sys_btn("⚠", func(): if _vehicle: _vehicle.toggle_hazard())
	_btn_ind_r = _make_sys_btn("▶", func(): if _vehicle: _vehicle.toggle_right_indicator())
	_btn_lights = _make_sys_btn("LIGHTS", func(): if _vehicle: _vehicle.cycle_headlights())
	_btn_seatbelt = _make_sys_btn("BELT", func(): if _vehicle: _vehicle.toggle_seatbelt())
	var btn_door := _make_sys_btn("EXIT", func(): if _vehicle: _vehicle.request_exit())
	var btn_horn := _make_sys_btn("HORN", func(): pass)
	btn_horn.button_down.connect(func(): _horn_held = true)
	btn_horn.button_up.connect(func(): _horn_held = false)

	for b in [_btn_ind_l, _btn_hazard, _btn_ind_r, _btn_lights, _btn_seatbelt, btn_horn, btn_door]:
		sys_row.add_child(b)

	var steer_area := CenterContainer.new()
	steer_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vbox.add_child(steer_area)

	_wheel_ctrl = SteeringWheelControl.new()
	_wheel_ctrl.custom_minimum_size = Vector2(165, 165)
	steer_area.add_child(_wheel_ctrl)

	_steer_btns_box = HBoxContainer.new()
	_steer_btns_box.add_theme_constant_override("separation", 18)
	steer_area.add_child(_steer_btns_box)

	var b_left := Button.new()
	b_left.text = "◀ LEFT"
	b_left.custom_minimum_size = Vector2(115, 90)
	UITheme.style_button(b_left)
	b_left.button_down.connect(func(): _steer_left_held = true)
	b_left.button_up.connect(func(): _steer_left_held = false)
	_steer_btns_box.add_child(b_left)

	var b_right := Button.new()
	b_right.text = "RIGHT ▶"
	b_right.custom_minimum_size = Vector2(115, 90)
	UITheme.style_button(b_right)
	b_right.button_down.connect(func(): _steer_right_held = true)
	b_right.button_up.connect(func(): _steer_right_held = false)
	_steer_btns_box.add_child(b_right)

	# Bottom-center: Digital Dashboard Cluster
	var dash_panel := PanelContainer.new()
	UITheme.style_panel(dash_panel, UITheme.BG_DARK, UITheme.BORDER_SUBTLE, 12)
	dash_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dash_panel.offset_left = -185
	dash_panel.offset_right = 185
	dash_panel.offset_top = -128
	dash_panel.offset_bottom = -10
	_driving_layer.add_child(dash_panel)

	var dash_v := VBoxContainer.new()
	dash_v.add_theme_constant_override("separation", 4)
	dash_panel.add_child(dash_v)

	var dash_top := HBoxContainer.new()
	dash_top.add_theme_constant_override("separation", 14)
	dash_v.add_child(dash_top)

	_lbl_speed = Label.new()
	_lbl_speed.text = "0 km/h"
	_lbl_speed.add_theme_font_size_override("font_size", 26)
	_lbl_speed.add_theme_color_override("font_color", Color.WHITE)
	dash_top.add_child(_lbl_speed)

	_lbl_gear = Label.new()
	_lbl_gear.text = "P"
	_lbl_gear.add_theme_font_size_override("font_size", 26)
	_lbl_gear.add_theme_color_override("font_color", UITheme.ACCENT_RED_GLOW)
	dash_top.add_child(_lbl_gear)

	_lbl_rpm = Label.new()
	_lbl_rpm.text = "0 RPM"
	_lbl_rpm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_rpm.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dash_top.add_child(_lbl_rpm)

	_rpm_bar = ProgressBar.new()
	_rpm_bar.max_value = 7500
	_rpm_bar.show_percentage = false
	_rpm_bar.custom_minimum_size = Vector2(0, 10)
	dash_v.add_child(_rpm_bar)

	var dash_bot := HBoxContainer.new()
	dash_bot.add_theme_constant_override("separation", 10)
	dash_v.add_child(dash_bot)

	var fuel_lbl := Label.new()
	fuel_lbl.text = "FUEL"
	fuel_lbl.add_theme_font_size_override("font_size", 11)
	dash_bot.add_child(fuel_lbl)

	_fuel_bar = ProgressBar.new()
	_fuel_bar.max_value = 100
	_fuel_bar.value = 100
	_fuel_bar.show_percentage = false
	_fuel_bar.custom_minimum_size = Vector2(95, 10)
	dash_bot.add_child(_fuel_bar)

	_lbl_odo = Label.new()
	_lbl_odo.text = "0.0 km"
	_lbl_odo.add_theme_font_size_override("font_size", 12)
	dash_bot.add_child(_lbl_odo)

	_lbl_warnings = Label.new()
	_lbl_warnings.text = "ENG OFF | HB"
	_lbl_warnings.add_theme_font_size_override("font_size", 11)
	_lbl_warnings.add_theme_color_override("font_color", Color(1.0, 0.72, 0.15))
	_lbl_warnings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_warnings.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dash_bot.add_child(_lbl_warnings)

	# Bottom-right: Ignition, Gear Selector, Handbrake, Brake & Gas Pedals
	var right_vbox := VBoxContainer.new()
	right_vbox.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	right_vbox.offset_right = -14
	right_vbox.offset_bottom = -12
	right_vbox.offset_left = -335
	right_vbox.offset_top = -255
	right_vbox.add_theme_constant_override("separation", 8)
	_driving_layer.add_child(right_vbox)

	var ign_row := HBoxContainer.new()
	ign_row.add_theme_constant_override("separation", 6)
	right_vbox.add_child(ign_row)

	_btn_start = Button.new()
	_btn_start.text = "START ENGINE"
	_btn_start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(_btn_start, true)
	_btn_start.pressed.connect(func(): if _vehicle: _vehicle.toggle_engine())
	ign_row.add_child(_btn_start)

	_btn_hb = Button.new()
	_btn_hb.text = "HB ON"
	UITheme.style_button(_btn_hb, false)
	_btn_hb.pressed.connect(func():
		if _vehicle:
			_vehicle.handbrake_active = not _vehicle.handbrake_active
	)
	ign_row.add_child(_btn_hb)

	var gear_row := HBoxContainer.new()
	gear_row.add_theme_constant_override("separation", 6)
	right_vbox.add_child(gear_row)

	for g_idx in range(4):
		var g_name: String = ["P", "R", "N", "D"][g_idx]
		var gb := Button.new()
		gb.text = g_name
		gb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.style_button(gb, g_idx == 0)
		gb.pressed.connect(func():
			if _vehicle:
				_vehicle.set_gear(g_idx as VehicleController.Gear)
		)
		gear_row.add_child(gb)
		_gear_btns[g_name] = gb

	var pedal_row := HBoxContainer.new()
	pedal_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pedal_row.add_theme_constant_override("separation", 12)
	right_vbox.add_child(pedal_row)

	var btn_brake := Button.new()
	btn_brake.text = "BRAKE"
	btn_brake.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(btn_brake, false)
	btn_brake.button_down.connect(func():
		_brake_held = true
		if _vehicle: _vehicle.input_brake = 1.0
	)
	btn_brake.button_up.connect(func():
		_brake_held = false
		if _vehicle: _vehicle.input_brake = 0.0
	)
	pedal_row.add_child(btn_brake)

	var btn_gas := Button.new()
	btn_gas.text = "GAS"
	btn_gas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(btn_gas, true)
	btn_gas.button_down.connect(func():
		_throttle_held = true
		if _vehicle: _vehicle.input_throttle = 1.0
	)
	btn_gas.button_up.connect(func():
		_throttle_held = false
		if _vehicle: _vehicle.input_throttle = 0.0
	)
	pedal_row.add_child(btn_gas)

	# ON-FOOT LAYER
	_onfoot_layer = Control.new()
	_onfoot_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_onfoot_layer.visible = false
	_onfoot_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_onfoot_layer)

	var walk_box := HBoxContainer.new()
	walk_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	walk_box.offset_left = 20
	walk_box.offset_bottom = -20
	walk_box.offset_top = -100
	walk_box.offset_right = 340
	walk_box.add_theme_constant_override("separation", 8)
	_onfoot_layer.add_child(walk_box)

	for dir_def in [["◀", "L"], ["▲", "F"], ["▼", "B"], ["▶", "R"]]:
		var wb := Button.new()
		wb.text = dir_def[0]
		wb.custom_minimum_size = Vector2(68, 68)
		UITheme.style_button(wb)
		var tag: String = dir_def[1]
		wb.button_down.connect(func(): _set_walk(tag, true))
		wb.button_up.connect(func(): _set_walk(tag, false))
		walk_box.add_child(wb)

	_btn_enter_car = Button.new()
	_btn_enter_car.text = "ENTER VEHICLE"
	_btn_enter_car.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_btn_enter_car.offset_right = -24
	_btn_enter_car.offset_bottom = -24
	_btn_enter_car.offset_left = -220
	_btn_enter_car.offset_top = -90
	UITheme.style_button(_btn_enter_car, true)
	_btn_enter_car.pressed.connect(_on_enter_vehicle_pressed)
	_onfoot_layer.add_child(_btn_enter_car)

	# RESULT OVERLAY & PAUSE OVERLAY
	_build_overlays()

func _build_overlays() -> void:
	_result_panel = PanelContainer.new()
	UITheme.style_panel(_result_panel, UITheme.BG_DARK, UITheme.ACCENT_RED, 14)
	_result_panel.set_anchors_preset(Control.PRESET_CENTER)
	_result_panel.offset_left = -220
	_result_panel.offset_right = 220
	_result_panel.offset_top = -130
	_result_panel.offset_bottom = 130
	_result_panel.visible = false
	add_child(_result_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 12)
	_result_panel.add_child(rv)

	_result_title = Label.new()
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_title.add_theme_font_size_override("font_size", 24)
	rv.add_child(_result_title)

	_result_desc = Label.new()
	_result_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	rv.add_child(_result_desc)

	var r_btns := HBoxContainer.new()
	r_btns.add_theme_constant_override("separation", 10)
	rv.add_child(r_btns)

	var btn_retry := Button.new()
	btn_retry.text = "RETRY"
	btn_retry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(btn_retry, true)
	btn_retry.pressed.connect(func():
		get_tree().paused = false
		GameManager.start_game(GameManager.current_mode, GameManager.selected_mission_id)
	)
	r_btns.add_child(btn_retry)

	var btn_menu := Button.new()
	btn_menu.text = "MAIN MENU"
	btn_menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(btn_menu, false)
	btn_menu.pressed.connect(func(): GameManager.return_to_menu())
	r_btns.add_child(btn_menu)

	_pause_panel = PanelContainer.new()
	UITheme.style_panel(_pause_panel, UITheme.BG_DARK, UITheme.ACCENT_RED, 14)
	_pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	_pause_panel.offset_left = -180
	_pause_panel.offset_right = 180
	_pause_panel.offset_top = -120
	_pause_panel.offset_bottom = 120
	_pause_panel.visible = false
	_pause_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_pause_panel)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 10)
	_pause_panel.add_child(pv)

	var pt := Label.new()
	pt.text = "PAUSED"
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pt.add_theme_font_size_override("font_size", 22)
	pv.add_child(pt)

	var btn_res := Button.new()
	btn_res.text = "RESUME"
	UITheme.style_button(btn_res, true)
	btn_res.pressed.connect(func():
		_pause_panel.visible = false
		get_tree().paused = false
	)
	pv.add_child(btn_res)

	var btn_sw := Button.new()
	btn_sw.text = "TOGGLE WHEEL / BUTTONS"
	UITheme.style_button(btn_sw, false)
	btn_sw.pressed.connect(func():
		var cur := int(SaveManager.data["settings"].get("steering_mode", 0))
		SaveManager.data["settings"]["steering_mode"] = 1 - cur
		SaveManager.save_game()
		_refresh_steering_mode()
	)
	pv.add_child(btn_sw)

	var btn_exit_menu := Button.new()
	btn_exit_menu.text = "EXIT TO MAIN MENU"
	UITheme.style_button(btn_exit_menu, false)
	btn_exit_menu.pressed.connect(func(): GameManager.return_to_menu())
	pv.add_child(btn_exit_menu)

func _set_walk(tag: String, active: bool) -> void:
	match tag:
		"L": _walk_left = active
		"R": _walk_right = active
		"F": _walk_fwd = active
		"B": _walk_back = active

func _on_enter_vehicle_pressed() -> void:
	if _vehicle and _player:
		if _player.global_position.distance_to(_vehicle.global_position) < 5.5:
			_player.visible = false
			_vehicle.player_inside = true
			_vehicle.door_open = false
			_camera.follow_player = false

func _process(_delta: float) -> void:
	if not _vehicle:
		return
	var in_car := _vehicle.player_inside
	_driving_layer.visible = in_car
	_onfoot_layer.visible = not in_car

	if in_car:
		var sm := int(SaveManager.data["settings"].get("steering_mode", 0))
		if sm == 0 and _wheel_ctrl:
			_vehicle.input_steer = _wheel_ctrl.steer_value
		else:
			_vehicle.input_steer = (1.0 if _steer_left_held else 0.0) - (1.0 if _steer_right_held else 0.0)
		if _throttle_held:
			_vehicle.input_throttle = 1.0
		if _brake_held:
			_vehicle.input_brake = 1.0
		_vehicle.horn_active = _horn_held
	elif _player:
		var mx := (1.0 if _walk_right else 0.0) - (1.0 if _walk_left else 0.0)
		var my := (-1.0 if _walk_fwd else 0.0) + (1.0 if _walk_back else 0.0)
		_player.input_move = Vector2(mx, my)
		_btn_enter_car.disabled = _player.global_position.distance_to(_vehicle.global_position) > 5.5

func _on_telemetry(t: Dictionary) -> void:
	_lbl_speed.text = "%d km/h" % int(round(float(t["speed_kmh"])))
	_lbl_rpm.text = "%d RPM" % int(round(float(t["rpm"])))
	_rpm_bar.value = float(t["rpm"])
	_fuel_bar.value = float(t["fuel"]) * 100.0
	_lbl_gear.text = str(t["gear"])
	_lbl_odo.text = "%.1f km" % float(t["odometer_km"])

	var warns: Array[String] = []
	if not t["engine_running"]:
		warns.append("IGN OFF")
	if not t["seatbelt"]:
		warns.append("BELT")
	if t["handbrake"]:
		warns.append("HB")
	if float(t["fuel"]) < 0.2:
		warns.append("LOW FUEL")
	_lbl_warnings.text = " | ".join(warns) if not warns.is_empty() else "ALL OK"

	_btn_start.text = "STOP ENGINE" if t["engine_running"] else ("STARTING..." if t["is_cranking"] else "START ENGINE")
	_btn_hb.text = "HB ON" if t["handbrake"] else "HB OFF"
	_btn_lights.text = ["LIGHTS OFF", "LOW BEAM", "HIGH BEAM"][int(t["headlight_mode"])]
	_btn_seatbelt.text = "BELT ON" if t["seatbelt"] else "BELT OFF"

	for g_name in _gear_btns.keys():
		UITheme.style_button(_gear_btns[g_name], g_name == str(t["gear"]))

func _on_objective(text: String, timer_sec: float, dist_m: float) -> void:
	if dist_m > 0.5:
		_lbl_objective.text = "%s  [%.0fm]" % [text, dist_m]
	else:
		_lbl_objective.text = text
	if timer_sec >= 0.0:
		_lbl_timer.text = "%.1fs" % maxf(0.0, timer_sec)
	else:
		_lbl_timer.text = ""

func _on_mode_completed(title: String, reward_money: int, reward_xp: int) -> void:
	_result_title.text = "COMPLETED: %s" % title
	_result_desc.text = "Earned +%d CR and +%d XP!" % [reward_money, reward_xp]
	_result_panel.visible = true

func _on_mode_failed(reason: String) -> void:
	_result_title.text = "CHALLENGE FAILED"
	_result_desc.text = reason
	_result_panel.visible = true

func btn_cam_label_update(mode_idx: int) -> void:
	var names := ["COCKPIT", "CHASE", "CINEMA"]
	var btn := find_child("BtnCam", true, false) as Button
	if btn:
		btn.text = names[mode_idx % 3]

func _make_top_btn(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	UITheme.style_button(b, false, 6)
	b.pressed.connect(cb)
	return b

func _make_sys_btn(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.add_theme_font_size_override("font_size", 11)
	UITheme.style_button(b, false, 6)
	b.pressed.connect(cb)
	return b
