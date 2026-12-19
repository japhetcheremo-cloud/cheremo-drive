extends Control
## Interactive 3D vehicle garage for unlocking, selecting, painting, and upgrading vehicles.

signal closed

var _viewport: SubViewport
var _car_mount: Node3D
var _preview_car: VehicleBody3D
var _current_id: String = "sedan"

var _lbl_money: Label
var _lbl_name: Label
var _lbl_desc: Label
var _bars: Dictionary = {}
var _btn_action: Button
var _upg_btns: Dictionary = {}

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_current_id = SaveManager.data.get("selected_vehicle", "sedan")
	_build_ui()
	_refresh_vehicle()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = UITheme.BG_DARK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root_v := VBoxContainer.new()
	root_v.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_v.offset_left = 18
	root_v.offset_right = -18
	root_v.offset_top = 14
	root_v.offset_bottom = -14
	root_v.add_theme_constant_override("separation", 10)
	add_child(root_v)

	# Header
	var hdr := HBoxContainer.new()
	root_v.add_child(hdr)

	var btn_back := Button.new()
	btn_back.text = "◀ BACK"
	UITheme.style_button(btn_back)
	btn_back.pressed.connect(func():
		closed.emit()
		queue_free()
	)
	hdr.add_child(btn_back)

	var title := Label.new()
	title.text = "  VEHICLE GARAGE"
	title.add_theme_font_size_override("font_size", 24)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	_lbl_money = Label.new()
	_lbl_money.add_theme_font_size_override("font_size", 20)
	_lbl_money.add_theme_color_override("font_color", UITheme.ACCENT_RED_GLOW)
	hdr.add_child(_lbl_money)

	# Body Split
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 16)
	root_v.add_child(split)

	# Left: 3D Preview + Vehicle List
	var left_v := VBoxContainer.new()
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.size_flags_stretch_ratio = 1.25
	left_v.add_theme_constant_override("separation", 8)
	split.add_child(left_v)

	var vp_panel := PanelContainer.new()
	UITheme.style_panel(vp_panel, Color(0.05, 0.06, 0.08), UITheme.BORDER_SUBTLE, 12)
	vp_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_v.add_child(vp_panel)

	var vpc := SubViewportContainer.new()
	vpc.stretch = true
	vp_panel.add_child(vpc)

	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vpc.add_child(_viewport)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.07, 0.08, 0.10)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.65, 0.68, 0.75)
	env.environment = e
	_viewport.add_child(env)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, 35, 0)
	light.light_energy = 1.3
	_viewport.add_child(light)

	var cam := Camera3D.new()
	cam.position = Vector3(4.2, 2.2, 4.6)
	cam.look_at_from_position(cam.position, Vector3(0, 0.7, 0), Vector3.UP)
	_viewport.add_child(cam)

	_car_mount = Node3D.new()
	_viewport.add_child(_car_mount)

	var car_tabs := HBoxContainer.new()
	car_tabs.add_theme_constant_override("separation", 6)
	left_v.add_child(car_tabs)

	for vid in ["sedan", "suv", "sports", "pickup", "truck"]:
		var spec := GameManager.get_vehicle_spec(vid)
		var tb := Button.new()
		tb.text = spec["class"].to_upper()
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.style_button(tb, false)
		tb.pressed.connect(func():
			_current_id = vid
			_refresh_vehicle()
		)
		car_tabs.add_child(tb)

	# Right: Specs, Paint, Upgrades, Action
	var right_p := PanelContainer.new()
	UITheme.style_panel(right_p, UITheme.PANEL_CHARCOAL, UITheme.BORDER_SUBTLE, 12)
	right_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(right_p)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right_p.add_child(rv)

	_lbl_name = Label.new()
	_lbl_name.add_theme_font_size_override("font_size", 22)
	rv.add_child(_lbl_name)

	_lbl_desc = Label.new()
	_lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	_lbl_desc.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	rv.add_child(_lbl_desc)

	for stat_key in [["accel_rating", "Acceleration"], ["handling_rating", "Handling"], ["braking_rating", "Braking"], ["speed_rating", "Top Speed"]]:
		var sh := HBoxContainer.new()
		rv.add_child(sh)
		var sl := Label.new()
		sl.text = stat_key[1]
		sl.custom_minimum_size = Vector2(115, 0)
		sh.add_child(sl)
		var pb := ProgressBar.new()
		pb.max_value = 100.0
		pb.show_percentage = false
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sh.add_child(pb)
		_bars[stat_key[0]] = pb

	# Paint Swatches
	var paint_lbl := Label.new()
	paint_lbl.text = "PAINT COLOR"
	paint_lbl.add_theme_font_size_override("font_size", 13)
	rv.add_child(paint_lbl)

	var swatch_row := HBoxContainer.new()
	swatch_row.add_theme_constant_override("separation", 6)
	rv.add_child(swatch_row)

	for p in GameManager.PAINT_PALETTE:
		var sb := Button.new()
		sb.custom_minimum_size = Vector2(36, 30)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(p["hex"])
		style.set_corner_radius_all(6)
		style.set_border_width_all(2)
		style.border_color = Color.WHITE
		sb.add_theme_stylebox_override("normal", style)
		var hex: String = p["hex"]
		sb.pressed.connect(func():
			SaveManager.data["vehicle_colors"][_current_id] = hex
			SaveManager.save_game()
			_refresh_vehicle()
		)
		swatch_row.add_child(sb)

	# Upgrades
	var upg_lbl := Label.new()
	upg_lbl.text = "PERFORMANCE UPGRADES (2,500 CR)"
	upg_lbl.add_theme_font_size_override("font_size", 13)
	rv.add_child(upg_lbl)

	var upg_row := HBoxContainer.new()
	upg_row.add_theme_constant_override("separation", 6)
	rv.add_child(upg_row)

	for uk in ["engine", "brakes", "handling"]:
		var ub := Button.new()
		ub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.style_button(ub, false)
		ub.pressed.connect(func(): _buy_upgrade(uk))
		upg_row.add_child(ub)
		_upg_btns[uk] = ub

	_btn_action = Button.new()
	_btn_action.custom_minimum_size = Vector2(0, 44)
	UITheme.style_button(_btn_action, true)
	_btn_action.pressed.connect(_on_action_pressed)
	rv.add_child(_btn_action)

func _process(delta: float) -> void:
	if _car_mount:
		_car_mount.rotate_y(delta * 0.45)

func _refresh_vehicle() -> void:
	_lbl_money.text = "%d CR" % int(SaveManager.data.get("money", 0))
	var spec := GameManager.get_vehicle_spec(_current_id)
	_lbl_name.text = "%s (%s)" % [spec["name"], spec["class"]]
	_lbl_desc.text = spec["description"]

	for k in _bars.keys():
		(_bars[k] as ProgressBar).value = float(spec.get(k, 0.5)) * 100.0

	var upg: Dictionary = SaveManager.data["vehicle_upgrades"].get(_current_id, {"engine": 0, "brakes": 0, "handling": 0})
	for uk in _upg_btns.keys():
		var lvl := int(upg.get(uk, 0))
		(_upg_btns[uk] as Button).text = "%s Lv.%d" % [uk.capitalize(), lvl]
		(_upg_btns[uk] as Button).disabled = (lvl >= 5)

	var unlocked: Array = SaveManager.data.get("unlocked_vehicles", [])
	var selected: String = SaveManager.data.get("selected_vehicle", "sedan")
	if _current_id == selected:
		_btn_action.text = "SELECTED"
		_btn_action.disabled = true
	elif _current_id in unlocked:
		_btn_action.text = "SELECT VEHICLE"
		_btn_action.disabled = false
	else:
		_btn_action.text = "UNLOCK (%d CR)" % int(spec["price"])
		_btn_action.disabled = false

	# Rebuild 3D preview
	for c in _car_mount.get_children():
		c.queue_free()
	var dummy := VehicleBody3D.new()
	dummy.freeze = true
	var paint_hex: String = SaveManager.data["vehicle_colors"].get(_current_id, "#DC2630")
	_car_mount.add_child(dummy)
	VehicleBuilder.build_vehicle_visuals(dummy, spec, paint_hex)

func _buy_upgrade(uk: String) -> void:
	var cost := 2500
	if int(SaveManager.data.get("money", 0)) < cost:
		return
	var upg: Dictionary = SaveManager.data["vehicle_upgrades"].get(_current_id, {"engine": 0, "brakes": 0, "handling": 0})
	var lvl := int(upg.get(uk, 0))
	if lvl >= 5:
		return
	SaveManager.data["money"] = int(SaveManager.data["money"]) - cost
	upg[uk] = lvl + 1
	SaveManager.data["vehicle_upgrades"][_current_id] = upg
	SaveManager.save_game()
	AudioManager.play_gear_shift()
	_refresh_vehicle()

func _on_action_pressed() -> void:
	var unlocked: Array = SaveManager.data.get("unlocked_vehicles", [])
	if _current_id in unlocked:
		SaveManager.data["selected_vehicle"] = _current_id
		SaveManager.save_game()
		AudioManager.play_gear_shift()
		_refresh_vehicle()
		return
	var spec := GameManager.get_vehicle_spec(_current_id)
	var price := int(spec["price"])
	if int(SaveManager.data.get("money", 0)) >= price:
		SaveManager.data["money"] = int(SaveManager.data["money"]) - price
		unlocked.append(_current_id)
		SaveManager.data["unlocked_vehicles"] = unlocked
		SaveManager.data["selected_vehicle"] = _current_id
		SaveManager.save_game()
		AudioManager.play_gear_shift()
		_refresh_vehicle()
