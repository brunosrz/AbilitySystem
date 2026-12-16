extends RefCounted

const SURFACE := Color("#233447")
const INSET := Color("#142231")
const BORDER := Color("#48627a")
const TEXT := Color("#f5ead2")
const MUTED := Color("#b7cce0")
const ACCENT := Color("#83c7ff")
const BLUE := Color("#b0ddff")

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


static func button_style(button: Button, primary: bool = false) -> void:
	var normal := box(ACCENT if primary else Color("#30485e"), ACCENT if primary else BORDER)
	var hover := box(Color("#b6e0ff") if primary else Color("#344d65"), ACCENT if primary else BLUE)
	var pressed := box(Color("#62a9e5") if primary else INSET, ACCENT)
	var focus := box(Color.TRANSPARENT, BLUE)
	focus.draw_center = false
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", focus)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, INSET if primary else TEXT)
	button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, 44)


static func caption(label: Label) -> void:
	label.add_theme_color_override("font_color", MUTED)
	label.add_theme_font_size_override("font_size", 16)


static func heading(label: Label) -> void:
	label.add_theme_color_override("font_color", TEXT)
	label.add_theme_font_size_override("font_size", 26)
