extends ColorRect

const LANDSCAPE := preload("res://assets/arenas/forest_ruins/sky.png")
const BACKGROUND_SHADER := preload("res://resources/interface_background.gdshader")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader_material := ShaderMaterial.new()
	shader_material.shader = BACKGROUND_SHADER
	shader_material.set_shader_parameter("landscape", LANDSCAPE)
	material = shader_material
