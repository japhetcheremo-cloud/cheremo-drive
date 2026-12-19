extends Control
## Premium Main Menu with live 3D vehicle showcase, 6 game modes, and hidden 5-tap admin access.

var _car_mount: Node3D
var _lbl_profile: Label
var _lbl_announcement: Label
var _mode_modal: PanelContainer
var _mode_list: VBoxContainer
var _about_modal: PanelContainer

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	GameManager.apply_graphics_settings()
	AudioManager.apply_volumes()
	AudioManager.play_menu_music()
	AdminManager.admin_login_requested.connect(_on_admin_login_requested)
	_build_ui()
	_refresh_showcase()

func _exit_tree() -> void:
	if AdminManager.admin_login_requested.is_connected(_on_admin_login_requested):
		AdminManager.admin_login_requested.disconnect(_on_admin_login_requested)

func _build_ui() -> void:
	# 3D Background Showcase
	var vpc := SubViewportContainer.new()
	vpc.set_anchors_preset(Control.PRESET_FULL_RECT)
	vpc.stretch = true
	add_child(vpc)

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vpc.add_child(vp)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.055, 0.07)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.58, 0.65)
	env.environment = e
	vp.add_child(env)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-38, 42, 0)
	light.light_energy = 1.4
	vp.add_child(light)

	var floor_mi := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 4.2
	fm.bottom_radius = 4.4
	fm.height = 0.16
	floor_mi.mesh = fm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.10, 0.11, 0.14)
	fmat.roughness = 0.35
	floor_mi.material_override = fmat
	floor_mi.position = Vector3(0, -0.08, 0)
	vp.add_child(floor_mi)

	var cam := Camera3D.new()
	cam.position = Vector3(4.6, 1.9, 5.2)
	cam.look_at_from_position(cam.position, Vector3(-1.2, 0.7, 0), Vector3.UP)
	vp.add_child(cam)

	_car_mount = Node3D.new()
	vp.add_child(_car_mount)

	# Dark gradient scrim on left for menu readability
	var scrim := ColorRect.new()
	scrim.color = Color(0.04, 0.05, 0.06, 0.76)
	scrim.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	scrim.offset_right = 370
	add_child(scrim)

	# Top Bar: Tappable "cheremo drive" title + Profile
	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 24
	top_bar.offset_right = -24
	top_bar.offset_top = 14
	top_bar.offset_bottom = 68
	add_child(top_bar)

	var btn_brand := Button.new()
	btn_brand.text = "cheremo drive"
	btn_brand.flat = true
	btn_brand.add_theme_font_size_override("font_size", 32)
	btn_brand.add_theme_color_override("font_color", Color.WHITE)
	btn_brand.add_theme_color_override("font_hover_color", UITheme.ACCENT_RED_GLOW)
	btn_brand.add_theme_color_override("font_pressed_color", UITheme.ACCENT_RED)
	btn_brand.pressed.connect(func(): AdminManager.register_title_tap())
	top_bar.add_child(btn_brand)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(spacer)

	var prof_panel := PanelContainer.new()
	UITheme.style_panel(prof_panel, UITheme.PANEL_CHARCOAL, UITheme.BORDER_SUBTLE, 8)
	top_bar.add_child(prof_panel)

	_lbl_profile = Label.new()
	prof_panel.add_child(_lbl_profile)

	# Left Menu Column
	var menu_v := VBoxContainer.new()
	menu_v.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	menu_v.offset_left = 24
	menu_v.offset_right = 330
	menu_v.offset_top = 90
	menu_v.offset_bottom = -64
	menu_v.add_theme_constant_override("separation", 10)
	add_child(menu_v)

	var menu_items := [
		["PLAY", true, func(): _open_mode_selector(-1)],
		["GARAGE", false, func(): _open_garage()],
		["FREE DRIVE", false, func(): GameManager.start_game(GameManager.GameMode.FREE_DRIVE)],
		["MISSIONS", false, func(): _open_mode_selector(GameManager.GameMode.MISSIONS)],
		["DRIVING SCHOOL", false, func(): _open_mode_selector(GameManager.GameMode.DRIVING_SCHOOL)],
		["SETTINGS", false, func(): _open_settings()],
		["ABOUT", false, func(): _about_modal.visible = true]
	]

	for mi in menu_items:
		var b := Button.new()
		b.text = mi[0]
		b.custom_minimum_size = Vector2(0, 44)
		UITheme.style_button(b, mi[1])
		b.pressed.connect(mi[2])
		menu_v.add_child(b)

	# Bottom Announcement Bar
	var ann_panel := PanelContainer.new()
	UITheme.style_panel(ann_panel, UITheme.BG_DARK, UITheme.ACCENT_RED, 8)
	ann_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	ann_panel.offset_left = 24
	ann_panel.offset_right = -24
	ann_panel.offset_top = -48
	ann_panel.offset_bottom = -10
	add_child(ann_panel)

	_lbl_announcement = Label.new()
	_lbl_announcement.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	ann_panel.add_child(_lbl_announcement)

	_build_mode_modal()
	_build_about_modal()

func _build_mode_modal() -> void:
	_mode_modal = PanelContainer.new()
	UITheme.style_panel(_mode_modal, UITheme.BG_DARK, UITheme.ACCENT_RED, 14)
	_mode_modal.set_anchors_preset(Control.PRESET_CENTER)
	_mode_modal.offset_left = -330
	_mode_modal.offset_right = 330
	_mode_modal.offset_top = -220
	_mode_modal.offset_bottom = 220
	_mode_modal.visible = false
	add_child(_mode_modal)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_mode_modal.add_child(v)

	var hdr := HBoxContainer.new()
	v.add_child(hdr)
	var t := Label.new()
	t.text = "SELECT GAME MODE / CHALLENGE"
	t.add_theme_font_size_override("font_size", 20)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(t)

	var close_b := Button.new()
	close_b.text = "X"
	UITheme.style_button(close_b, false)
	close_b.pressed.connect(func(): _mode_modal.visible = false)
	hdr.add_child(close_b)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)

	_mode_list = VBoxContainer.new()
	_mode_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_list.add_theme_constant_override("separation", 8)
	sc.add_child(_mode_list)

func _open_mode_selector(filter_mode: int) -> void:
	for c in _mode_list.get_children():
		c.queue_free()

	if filter_mode == -1:
		# Show all 6 modes directly + missions
		var quick_modes := [
			[GameManager.GameMode.FREE_DRIVE, "FREE DRIVE", "Explore the open world freely with day/night & weather."],
			[GameManager.GameMode.TRAFFIC, "TRAFFIC MODE", "Navigate dense city traffic and earn clean driving streaks."]
		]
		for qm in quick_modes:
			_add_mode_entry(qm[1], qm[2], func(): GameManager.start_game(qm[0]))

	for m in GameManager.get_all_missions():
		if filter_mode != -1 and int(m["mode"]) != filter_mode:
			continue
		var mode_tag: String = GameManager.MODE_NAMES.get(int(m["mode"]), "MISSION")
		var title := "[%s] %s (+%d CR)" % [mode_tag, m["title"], int(m["reward_money"])]
		var desc: String = m["description"]
		var m_mode: GameManager.GameMode = int(m["mode"]) as GameManager.GameMode
		var m_id: String = m["id"]
		_add_mode_entry(title, desc, func(): GameManager.start_game(m_mode, m_id))

	_mode_modal.visible = true

func _add_mode_entry(title: String, desc: String, cb: Callable) -> void:
	var card := PanelContainer.new()
	UITheme.style_panel(card, UITheme.PANEL_CARD, UITheme.BORDER_SUBTLE, 8)
	_mode_list.add_child(card)
	var h := HBoxContainer.new()
	card.add_child(h)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(tv)
	var l1 := Label.new()
	l1.text = title
	tv.add_child(l1)
	var l2 := Label.new()
	l2.text = desc
	l2.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	l2.autowrap_mode = TextServer.AUTOWRAP_WORD
	tv.add_child(l2)
	var go_b := Button.new()
	go_b.text = "DRIVE"
	UITheme.style_button(go_b, true)
	go_b.pressed.connect(cb)
	h.add_child(go_b)

func _build_about_modal() -> void:
	_about_modal = PanelContainer.new()
	UITheme.style_panel(_about_modal, UITheme.BG_DARK, UITheme.ACCENT_RED, 14)
	_about_modal.set_anchors_preset(Control.PRESET_CENTER)
	_about_modal.offset_left = -250
	_about_modal.offset_right = 250
	_about_modal.offset_top = -150
	_about_modal.offset_bottom = 150
	_about_modal.visible = false
	add_child(_about_modal)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_about_modal.add_child(v)

	var t := Label.new()
	t.text = "cheremo drive"
	t.add_theme_font_size_override("font_size", 24)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)

	var body := Label.new()
	body.text = "Realistic 3D Open-World Driving Simulator\nDeveloped by Cheremo\nBuilt with Godot 4.3 & GDScript for Android.\n\nFeatures: 4 vehicle classes, cockpit/chase/cinematic cameras, automatic P/R/N/D gearbox, day/night & rain, 6 game modes."
	body.autowrap_mode = TextServer.AUTOWRAP_WORD
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(body)

	var ok := Button.new()
	ok.text = "CLOSE"
	UITheme.style_button(ok, true)
	ok.pressed.connect(func(): _about_modal.visible = false)
	v.add_child(ok)

func _process(delta: float) -> void:
	if _car_mount:
		_car_mount.rotate_y(delta * 0.35)

func _refresh_showcase() -> void:
	var vid: String = SaveManager.data.get("selected_vehicle", "sedan")
	var spec := GameManager.get_vehicle_spec(vid)
	_lbl_profile.text = "Lv.%d  |  %d CR  |  %s" % [
		int(SaveManager.data.get("level", 1)),
		int(SaveManager.data.get("money", 0)),
		spec["name"]
	]
	_lbl_announcement.text = "NOTICE: %s" % str(SaveManager.data["admin"].get("announcement", ""))

	for c in _car_mount.get_children():
		c.queue_free()
	var dummy := VehicleBody3D.new()
	dummy.freeze = true
	_car_mount.add_child(dummy)
	var paint_hex: String = SaveManager.data["vehicle_colors"].get(vid, "#DC2630")
	VehicleBuilder.build_vehicle_visuals(dummy, spec, paint_hex)

func _open_garage() -> void:
	var g = (load("res://scenes/ui/GarageScreen.tscn") as PackedScene).instantiate()
	g.closed.connect(_refresh_showcase)
	add_child(g)

func _open_settings() -> void:
	var s = (load("res://scenes/ui/SettingsScreen.tscn") as PackedScene).instantiate()
	s.closed.connect(_refresh_showcase)
	add_child(s)

func _on_admin_login_requested() -> void:
	var dlg = (load("res://scenes/admin/AdminLoginDialog.tscn") as PackedScene).instantiate()
	dlg.authenticated.connect(func():
		var dash = (load("res://scenes/admin/AdminDashboard.tscn") as PackedScene).instantiate()
		dash.closed.connect(_refresh_showcase)
		add_child(dash)
	)
	add_child(dlg)
