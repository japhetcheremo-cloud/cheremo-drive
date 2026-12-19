extends Control
## Administrator authentication dialog revealed by 5 consecutive taps on "cheremo drive".

signal authenticated
signal cancelled

var _user_edit: LineEdit
var _pass_edit: LineEdit
var _lbl_error: Label

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := PanelContainer.new()
	UITheme.style_panel(panel, UITheme.BG_DARK, UITheme.ACCENT_RED, 12)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -210
	panel.offset_right = 210
	panel.offset_top = -155
	panel.offset_bottom = 155
	add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)

	var title := Label.new()
	title.text = "ADMINISTRATOR ACCESS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", UITheme.ACCENT_RED_GLOW)
	v.add_child(title)

	var sub := Label.new()
	sub.text = "Authorized Cheremo personnel only."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	v.add_child(sub)

	_user_edit = LineEdit.new()
	_user_edit.placeholder_text = "Administrator username"
	v.add_child(_user_edit)

	_pass_edit = LineEdit.new()
	_pass_edit.placeholder_text = "Passcode"
	_pass_edit.secret = true
	v.add_child(_pass_edit)

	_lbl_error = Label.new()
	_lbl_error.text = ""
	_lbl_error.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_error.add_theme_color_override("font_color", UITheme.ACCENT_RED_GLOW)
	v.add_child(_lbl_error)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)

	var btn_cancel := Button.new()
	btn_cancel.text = "CANCEL"
	btn_cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(btn_cancel, false)
	btn_cancel.pressed.connect(func():
		cancelled.emit()
		queue_free()
	)
	row.add_child(btn_cancel)

	var btn_login := Button.new()
	btn_login.text = "AUTHENTICATE"
	btn_login.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(btn_login, true)
	btn_login.pressed.connect(_try_login)
	row.add_child(btn_login)

func _try_login() -> void:
	if AdminManager.authenticate(_user_edit.text, _pass_edit.text):
		authenticated.emit()
		queue_free()
	else:
		_lbl_error.text = "Invalid administrator credentials."
		_pass_edit.text = ""
