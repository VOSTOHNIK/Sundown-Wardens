extends RefCounted

const PANEL := Color(0.055, 0.066, 0.058, 0.97)
const PANEL_INNER := Color(0.085, 0.091, 0.073, 0.98)
const BRONZE := Color(0.62, 0.48, 0.27, 0.98)
const BRONZE_BRIGHT := Color(0.91, 0.71, 0.37, 1.0)
const PARCHMENT := Color(0.91, 0.87, 0.74, 1.0)
const MUTED := Color(0.66, 0.70, 0.62, 1.0)

static func apply(root: Control) -> void:
	var theme := Theme.new()
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = PANEL
	panel_style.border_color = BRONZE
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(5)
	panel_style.content_margin_left = 12.0
	panel_style.content_margin_right = 12.0
	panel_style.content_margin_top = 9.0
	panel_style.content_margin_bottom = 9.0

	var button_normal := StyleBoxFlat.new()
	button_normal.bg_color = Color(0.13, 0.145, 0.12, 1.0)
	button_normal.border_color = Color(0.53, 0.43, 0.27, 1.0)
	button_normal.set_border_width_all(1)
	button_normal.set_corner_radius_all(4)
	button_normal.content_margin_left = 10.0
	button_normal.content_margin_right = 10.0
	button_normal.content_margin_top = 7.0
	button_normal.content_margin_bottom = 7.0
	var button_hover := button_normal.duplicate() as StyleBoxFlat
	button_hover.bg_color = Color(0.27, 0.25, 0.16, 1.0)
	button_hover.border_color = BRONZE_BRIGHT
	var button_pressed := button_normal.duplicate() as StyleBoxFlat
	button_pressed.bg_color = Color(0.36, 0.28, 0.15, 1.0)
	button_pressed.border_color = Color(1.0, 0.79, 0.43, 1.0)


	var progress_background := StyleBoxFlat.new()
	progress_background.bg_color = Color(0.10, 0.12, 0.10, 1.0)
	progress_background.border_color = Color(0.34, 0.31, 0.24, 1.0)
	progress_background.set_border_width_all(1)
	progress_background.set_corner_radius_all(3)
	var progress_fill := StyleBoxFlat.new()
	progress_fill.bg_color = Color(0.55, 0.68, 0.38, 1.0)
	progress_fill.set_corner_radius_all(3)
	var tab_normal := button_normal.duplicate() as StyleBoxFlat
	tab_normal.bg_color = Color(0.09, 0.105, 0.09, 1.0)
	var tab_selected := button_pressed.duplicate() as StyleBoxFlat
	tab_selected.bg_color = Color(0.25, 0.21, 0.13, 1.0)

	theme.set_stylebox("panel", "Panel", panel_style)
	theme.set_stylebox("normal", "Button", button_normal)
	theme.set_stylebox("hover", "Button", button_hover)
	theme.set_stylebox("pressed", "Button", button_pressed)
	theme.set_stylebox("focus", "Button", button_hover)
	theme.set_stylebox("normal", "OptionButton", button_normal)
	theme.set_stylebox("hover", "OptionButton", button_hover)
	theme.set_stylebox("pressed", "OptionButton", button_pressed)
	theme.set_stylebox("background", "ProgressBar", progress_background)
	theme.set_stylebox("fill", "ProgressBar", progress_fill)
	theme.set_stylebox("tab_unselected", "TabBar", tab_normal)
	theme.set_stylebox("tab_hovered", "TabBar", button_hover)
	theme.set_stylebox("tab_selected", "TabBar", tab_selected)
	theme.set_stylebox("tab_focus", "TabBar", tab_selected)
	theme.set_font_size("font_size", "TabBar", 11)
	theme.set_color("font_color", "Label", PARCHMENT)
	theme.set_color("font_color", "Button", PARCHMENT)
	theme.set_color("font_hover_color", "Button", Color(1.0, 0.91, 0.67, 1.0))
	theme.set_color("font_pressed_color", "Button", Color(1.0, 0.96, 0.82, 1.0))
	theme.set_color("font_color", "OptionButton", PARCHMENT)
	theme.set_font_size("font_size", "Button", 13)
	theme.set_font_size("font_size", "OptionButton", 13)
	root.theme = theme
