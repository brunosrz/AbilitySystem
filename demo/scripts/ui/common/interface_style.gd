extends RefCounted

# Deep slate surfaces leave the arena artwork visible around the content.
const SURFACE := Color("#302b34")
const INSET := Color("#242229")
const BORDER := Color("#5d525f")
const TEXT := Color("#f3ece4")
const MUTED := Color("#c0b7c1")
const ACCENT := Color("#e5b975")
const FOCUS := Color("#bda7d2")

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


static func illuminated_surface() -> StyleBoxTexture:
	var surface := StyleBoxTexture.new()
	surface.texture = preload("res://resources/interface_surface.svg")
	# Preserve the corners while stretching the broad light across the panel.
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		surface.set_texture_margin(side, 16)
		surface.set_content_margin(side, 0)
	return surface


static func control_surface() -> StyleBoxTexture:
	var surface := StyleBoxTexture.new()
	surface.texture = preload("res://resources/interface_control.svg")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		surface.set_texture_margin(side, 12)
		surface.set_content_margin(side, 12 if side in [SIDE_LEFT, SIDE_RIGHT] else 8)
	return surface


static func button_style(button: Button, _primary: bool = false) -> void:
	# A contrasting outline and a restrained fill identify keyboard and controller focus.
	var normal := control_surface()
	var hover := box(Color("#514652"), FOCUS)
	var pressed := box(Color("#615265"), FOCUS)
	var focus := box(Color("#514652"), Color("#eee4ee"))
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", TEXT)
	button.add_theme_color_override("font_pressed_color", TEXT)
	button.add_theme_color_override("font_focus_color", TEXT)
	button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, 44)


static func caption(label: Label) -> void:
	label.add_theme_color_override("font_color", MUTED)
	label.add_theme_font_size_override("font_size", 16)


static func heading(label: Label) -> void:
	label.add_theme_color_override("font_color", TEXT)
	label.add_theme_font_size_override("font_size", 26)
