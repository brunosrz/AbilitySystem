extends RefCounted

const TEXT := Color("#302016")
const MUTED := Color("#61432d")
const ACCENT := Color("#e5b975")

static func apply_panel(panel: PanelContainer) -> void:
	panel.add_theme_stylebox_override("panel", preload("res://resources/pixel_panel.tres"))


static func control_surface() -> StyleBoxTexture:
	return preload("res://resources/pixel_button.tres")


static func button_style(button: Button, primary: bool = false) -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var resource: StyleBox
		match state:
			"normal": resource = preload("res://resources/pixel_button.tres")
			"hover": resource = preload("res://resources/pixel_hover.tres")
			"focus": resource = preload("res://resources/pixel_focus.tres")
			_: resource = preload("res://resources/pixel_pressed.tres")
		if primary and state == "normal":
			resource = preload("res://resources/royal_action.tres")
		button.add_theme_stylebox_override(state, resource)
	for color in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(color, Color("#1f140d"))
	button.add_theme_stylebox_override("disabled", preload("res://resources/royal_secondary.tres"))
	button.add_theme_color_override("font_disabled_color", Color("775b43"))
	button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, 44)


static func caption(label: Label) -> void:
	label.add_theme_color_override("font_color", MUTED)
	label.add_theme_font_size_override("font_size", 16)


static func heading(label: Label) -> void:
	label.add_theme_color_override("font_color", TEXT)
	label.add_theme_font_size_override("font_size", 26)
