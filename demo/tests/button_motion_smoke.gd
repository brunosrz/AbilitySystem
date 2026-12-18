extends Node

func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var row := VBoxContainer.new()
	add_child(row)
	var scene := preload("res://scenes/ui/components/animated_menu_button.tscn")
	var first := scene.instantiate() as Button
	var second := scene.instantiate() as Button
	row.add_child(first)
	row.add_child(second)
	await get_tree().process_frame
	second.grab_focus()
	await get_tree().create_timer(0.4).timeout
	first.grab_focus()
	await get_tree().create_timer(0.12).timeout
	var material := first.material as ShaderMaterial
	assert(material != null)
	var intermediate := float(material.get_shader_parameter("emphasis"))
	print("Intermediate emphasis: ", intermediate)
	assert(intermediate > 0.0 and intermediate < 1.0)
	second.grab_focus()
	await get_tree().create_timer(0.4).timeout
	assert(is_zero_approx(float(material.get_shader_parameter("emphasis"))))
	assert(is_equal_approx(float((second.material as ShaderMaterial).get_shader_parameter("emphasis")), 1.0))
	assert(first.material != second.material)
	print("BUTTON MOTION CHECK PASSED")
	get_tree().quit()
