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


static func apply_glass(panel: PanelContainer) -> void:
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var glass := ColorRect.new()
	glass.name = "Glass"
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader_material := ShaderMaterial.new()
	shader_material.shader = preload("res://resources/interface_glass.gdshader")
	glass.material = shader_material
	panel.add_child(glass)
	panel.move_child(glass, 0)
	var update_size := func() -> void:
		shader_material.set_shader_parameter("panel_size", glass.size)
	glass.resized.connect(update_size)
	update_size.call()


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
	var hover := box(Color("#596870"), FOCUS)
	var pressed := box(Color("#39434a"), FOCUS)
	var focus := box(Color("#596870"), Color("#f0eee5"))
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
