extends Control
## Game settings screen: graphics quality, audio volumes, sensitivity, steering mode, and camera.

signal closed

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = UITheme.BG_DARK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var panel := PanelContainer.new()
	UITheme.style_panel(panel, UITheme.PANEL_CHARCOAL, UITheme.ACCENT_RED, 14)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -360
	panel.offset_right = 360
	panel.offset_top = -240
	panel.offset_bottom = 240
	add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	var hdr := HBoxContainer.new()
	v.add_child(hdr)
	var title := Label.new()
	title.text = "SETTINGS"
	title.add_theme_font_size_override("font_size", 24)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	var btn_close := Button.new()
	btn_close.text = "SAVE & CLOSE"
	UITheme.style_button(btn_close, true)
	btn_close.pressed.connect(func():
		SaveManager.save_game()
		GameManager.apply_graphics_settings()
		AudioManager.apply_volumes()
		closed.emit()
		queue_free()
	)
	hdr.add_child(btn_close)

	var s: Dictionary = SaveManager.data["settings"]

	# Graphics Quality
	_add_option_row(v, "Graphics Quality", ["Low (Battery Saver)", "Medium (Balanced)", "High (Full Shadows & MSAA)"], int(s.get("graphics_quality", 1)), func(idx):
		s["graphics_quality"] = idx
	)

	# Sound Volume
	_add_slider_row(v, "Sound Volume", float(s.get("sound_volume", 0.85)), 0.0, 1.0, func(val):
		s["sound_volume"] = val
		AudioManager.apply_volumes()
	)

	# Music Volume
	_add_slider_row(v, "Music Volume", float(s.get("music_volume", 0.55)), 0.0, 1.0, func(val):
		s["music_volume"] = val
		AudioManager.apply_volumes()
	)

	# Control Sensitivity
	_add_slider_row(v, "Steering Sensitivity", float(s.get("control_sensitivity", 1.0)), 0.5, 1.6, func(val):
		s["control_sensitivity"] = val
	)

	# Steering Mode
	_add_option_row(v, "Steering Control", ["On-Screen Steering Wheel", "Left / Right Buttons"], int(s.get("steering_mode", 0)), func(idx):
		s["steering_mode"] = idx
	)

	# Default Camera
	_add_option_row(v, "Default Camera", ["First-Person Cockpit", "Third-Person Rear", "Exterior Cinematic"], int(s.get("default_camera", 1)), func(idx):
		s["default_camera"] = idx
	)

func _add_option_row(parent: VBoxContainer, label_txt: String, items: Array, current: int, on_change: Callable) -> void:
	var h := HBoxContainer.new()
	parent.add_child(h)
	var l := Label.new()
	l.text = label_txt
	l.custom_minimum_size = Vector2(220, 0)
	h.add_child(l)
	var ob := OptionButton.new()
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for it in items:
		ob.add_item(it)
	ob.selected = clampi(current, 0, items.size() - 1)
	ob.item_selected.connect(on_change)
	h.add_child(ob)

func _add_slider_row(parent: VBoxContainer, label_txt: String, val: float, min_v: float, max_v: float, on_change: Callable) -> void:
	var h := HBoxContainer.new()
	parent.add_child(h)
	var l := Label.new()
	l.text = label_txt
	l.custom_minimum_size = Vector2(220, 0)
	h.add_child(l)
	var sl := HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = 0.05
	sl.value = val
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.value_changed.connect(on_change)
	h.add_child(sl)
