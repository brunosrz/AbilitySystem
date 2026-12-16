extends ColorRect

const BACKGROUND_SHADER := preload("res://resources/interface_background.gdshader")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader_material := ShaderMaterial.new()
	shader_material.shader = BACKGROUND_SHADER
	material = shader_material
