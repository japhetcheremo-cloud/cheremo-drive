class_name UITheme
extends RefCounted
## Shared dark charcoal, black, and crimson red automotive UI styling helpers.

const BG_DARK := Color(0.06, 0.07, 0.09, 0.94)
const PANEL_CHARCOAL := Color(0.11, 0.12, 0.15, 0.92)
const PANEL_CARD := Color(0.14, 0.16, 0.20, 0.95)
const ACCENT_RED := Color(0.86, 0.15, 0.19, 1.0)
const ACCENT_RED_GLOW := Color(0.96, 0.24, 0.28, 1.0)
const TEXT_PRIMARY := Color(0.94, 0.95, 0.97, 1.0)
const TEXT_MUTED := Color(0.62, 0.66, 0.72, 1.0)
const BORDER_SUBTLE := Color(0.24, 0.26, 0.31, 1.0)

static func style_panel(ctrl: Control, bg: Color = PANEL_CHARCOAL, border: Color = BORDER_SUBTLE, radius: int = 10) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	ctrl.add_theme_stylebox_override("panel", sb)

static func style_button(btn: Button, primary: bool = false, radius: int = 8) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = ACCENT_RED if primary else PANEL_CARD
	normal.border_color = ACCENT_RED_GLOW if primary else BORDER_SUBTLE
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(radius)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8

	var hover := normal.duplicate()
	hover.bg_color = ACCENT_RED_GLOW if primary else Color(0.20, 0.22, 0.27, 0.98)
	hover.border_color = ACCENT_RED_GLOW

	var pressed := normal.duplicate()
	pressed.bg_color = Color(0.65, 0.10, 0.14, 1.0) if primary else ACCENT_RED

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
