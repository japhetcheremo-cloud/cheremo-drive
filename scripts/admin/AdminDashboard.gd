extends Control
## Full administrator dashboard for stats, players, vehicles, missions, announcements, and diagnostics.

signal closed

var _tab_container: TabContainer
var _ann_edit: LineEdit

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if not AdminManager.is_admin_authenticated:
		queue_free()
		return
	_build_ui()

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

	var hdr := HBoxContainer.new()
	root_v.add_child(hdr)

	var title := Label.new()
	title.text = "CHEREMO DRIVE — ADMINISTRATOR DASHBOARD"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", UITheme.ACCENT_RED_GLOW)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	var btn_logout := Button.new()
	btn_logout.text = "LOGOUT & EXIT"
	UITheme.style_button(btn_logout, true)
	btn_logout.pressed.connect(func():
		AdminManager.logout()
		closed.emit()
		queue_free()
	)
	hdr.add_child(btn_logout)

	_tab_container = TabContainer.new()
	_tab_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(_tab_container)

	_build_stats_tab()
	_build_players_tab()
	_build_vehicles_tab()
	_build_missions_tab()
	_build_announcements_settings_tab()
	_build_diagnostics_tab()

func _make_tab_scroll(tab_name: String) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = tab_name
	_tab_container.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	sc.add_child(v)
	return v

func _build_stats_tab() -> void:
	var v := _make_tab_scroll("Statistics")
	var st: Dictionary = SaveManager.data["stats"]
	var lines := [
		"Total Sessions: %d" % int(st.get("sessions", 0)),
		"Total Distance Driven: %.2f km" % float(st.get("total_distance_km", 0.0)),
		"Total Play Time: %.1f min" % (float(st.get("total_play_time_sec", 0.0)) / 60.0),
		"Missions Completed: %d" % int(st.get("missions_completed", 0)),
		"Parking Challenges Completed: %d" % int(st.get("parking_completed", 0)),
		"Driving School Passed: %d" % int(st.get("school_passed", 0)),
		"Time Trials Won: %d" % int(st.get("time_trials_won", 0)),
		"Recorded Collisions: %d" % int(st.get("collisions", 0))
	]
	for ln in lines:
		var l := Label.new()
		l.text = ln
		v.add_child(l)

func _build_players_tab() -> void:
	var v := _make_tab_scroll("Players")
	var reg: Array = SaveManager.data["admin"].get("players_registry", [])
	for p in reg:
		var l := Label.new()
		l.text = "Player: %s | Level %d | XP: %d | Credits: %d CR | Distance: %.1f km" % [
			p.get("name", "Driver"), int(p.get("level", 1)), int(p.get("xp", 0)), int(p.get("money", 0)), float(p.get("distance_km", 0.0))
		]
		v.add_child(l)

	var btn_grant := Button.new()
	btn_grant.text = "GRANT +10,000 CR TO ACTIVE PLAYER"
	UITheme.style_button(btn_grant, false)
	btn_grant.pressed.connect(func():
		SaveManager.add_reward(10000, 100)
	)
	v.add_child(btn_grant)

func _build_vehicles_tab() -> void:
	var v := _make_tab_scroll("Vehicles")
	for vid in GameManager.base_vehicles.keys():
		var spec := GameManager.get_vehicle_spec(vid)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		v.add_child(row)

		var lbl := Label.new()
		lbl.text = "%s (%s) — Top Speed: %.0f km/h | Force: %.0f" % [spec["name"], spec["class"], float(spec["max_speed_kmh"]), float(spec["engine_force"])]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)

		var btn_boost := Button.new()
		btn_boost.text = "+10% SPEED"
		UITheme.style_button(btn_boost, false)
		btn_boost.pressed.connect(func():
			var ov: Dictionary = SaveManager.data["admin"].get("vehicle_overrides", {})
			var cur: Dictionary = ov.get(vid, {})
			cur["max_speed_kmh"] = float(spec["max_speed_kmh"]) * 1.1
			ov[vid] = cur
			SaveManager.data["admin"]["vehicle_overrides"] = ov
			SaveManager.save_game()
			lbl.text = "%s (%s) — Top Speed: %.0f km/h (Updated)" % [spec["name"], spec["class"], cur["max_speed_kmh"]]
		)
		row.add_child(btn_boost)

		var btn_unlock := Button.new()
		btn_unlock.text = "UNLOCK"
		UITheme.style_button(btn_unlock, true)
		btn_unlock.pressed.connect(func():
			var unl: Array = SaveManager.data.get("unlocked_vehicles", [])
			if not (vid in unl):
				unl.append(vid)
				SaveManager.data["unlocked_vehicles"] = unl
				SaveManager.save_game()
		)
		row.add_child(btn_unlock)

func _build_missions_tab() -> void:
	var v := _make_tab_scroll("Missions")
	var disabled: Array = SaveManager.data["admin"].get("disabled_missions", [])
	for m in GameManager.default_missions:
		var mid: String = m["id"]
		var row := HBoxContainer.new()
		v.add_child(row)
		var lbl := Label.new()
		lbl.text = "[%s] %s (%d CR)" % [mid, m["title"], int(m["reward_money"])]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)

		var cb := CheckButton.new()
		cb.text = "Enabled"
		cb.button_pressed = not (mid in disabled)
		cb.toggled.connect(func(on: bool):
			var dis: Array = SaveManager.data["admin"].get("disabled_missions", [])
			if on:
				dis.erase(mid)
			elif not (mid in dis):
				dis.append(mid)
			SaveManager.data["admin"]["disabled_missions"] = dis
			SaveManager.save_game()
		)
		row.add_child(cb)

func _build_announcements_settings_tab() -> void:
	var v := _make_tab_scroll("Announcements & Settings")
	var l := Label.new()
	l.text = "Main Menu Live Announcement:"
	v.add_child(l)

	_ann_edit = LineEdit.new()
	_ann_edit.text = str(SaveManager.data["admin"].get("announcement", ""))
	v.add_child(_ann_edit)

	var btn_save_ann := Button.new()
	btn_save_ann.text = "PUBLISH ANNOUNCEMENT"
	UITheme.style_button(btn_save_ann, true)
	btn_save_ann.pressed.connect(func():
		SaveManager.data["admin"]["announcement"] = _ann_edit.text
		SaveManager.save_game()
	)
	v.add_child(btn_save_ann)

	var btn_reset := Button.new()
	btn_reset.text = "RESET PLAYER PROGRESSION"
	UITheme.style_button(btn_reset, false)
	btn_reset.pressed.connect(func():
		SaveManager.reset_progress()
	)
	v.add_child(btn_reset)

func _build_diagnostics_tab() -> void:
	var v := _make_tab_scroll("Diagnostics")
	var diag := AdminManager.get_diagnostics()
	for k in diag.keys():
		var l := Label.new()
		l.text = "%s: %s" % [k.capitalize(), str(diag[k])]
		v.add_child(l)
