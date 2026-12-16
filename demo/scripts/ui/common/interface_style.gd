extends RefCounted

# Deep slate surfaces leave the arena artwork visible around the content.
const SURFACE := Color("#26343d")
const INSET := Color("#18252e")
const BORDER := Color("#455a65")
const TEXT := Color("#f1e8d6")
const MUTED := Color("#b5c3c9")
const ACCENT := Color("#e5bd78")
const BLUE := Color("#8fc5d7")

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


static func button_style(button: Button, _primary: bool = false) -> void:
	# Godot draws the focus style over the current button state. A filled
	# focus style keeps keyboard and controller selection immediately visible.
	var normal := box(Color("#30434d"), BORDER)
	var hover := box(Color("#405660"), BLUE)
	var pressed := box(Color("#536772"), BLUE)
	var focus := box(ACCENT, Color("#ffe1a5"))
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", TEXT)
	button.add_theme_color_override("font_pressed_color", TEXT)
	button.add_theme_color_override("font_focus_color", INSET)
	button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, 44)


static func caption(label: Label) -> void:
	label.add_theme_color_override("font_color", MUTED)
	label.add_theme_font_size_override("font_size", 16)


static func heading(label: Label) -> void:
	label.add_theme_color_override("font_color", TEXT)
	label.add_theme_font_size_override("font_size", 26)
