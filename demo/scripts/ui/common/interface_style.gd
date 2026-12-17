extends RefCounted

# Neutral glass surfaces keep the arena artwork visible.
const SURFACE := Color("#485359")
const INSET := Color("#354047")
const BORDER := Color("#78858a")
const TEXT := Color("#f4eee2")
const MUTED := Color("#c8cbc6")
const ACCENT := Color("#e5b975")
const FOCUS := Color("#e4e5d9")

static func box(fill: Color, border: Color, radius: int = 10, padding: int = 12) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


static func apply_panel(panel: PanelContainer) -> void:
	panel.add_theme_stylebox_override("panel", preload("res://resources/pixel_panel.tres"))


static func control_surface() -> StyleBoxTexture:
	return preload("res://resources/pixel_button.tres")


static func button_style(button: Button, _primary: bool = false) -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var resource: StyleBox
		match state:
			"normal": resource = preload("res://resources/pixel_button.tres")
			"hover": resource = preload("res://resources/pixel_hover.tres")
			"focus": resource = preload("res://resources/pixel_focus.tres")
			_: resource = preload("res://resources/pixel_pressed.tres")
		button.add_theme_stylebox_override(state, resource)
	button.add_theme_color_override("font_color", TEXT)
	button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, 44)


static func caption(label: Label) -> void:
	label.add_theme_color_override("font_color", MUTED)
	label.add_theme_font_size_override("font_size", 16)


static func heading(label: Label) -> void:
	label.add_theme_color_override("font_color", TEXT)
	label.add_theme_font_size_override("font_size", 26)
