extends Node

func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var panel := preload("res://scenes/ui/settings/input_map_settings.tscn").instantiate()
	add_child(panel)
	await get_tree().process_frame
	var rows := panel.get_node("ScrollContainer/InputActionsContainer").get_children()
	assert(rows.size() > 3)
	assert(SettingsManager._build_input_map_data()["general"].has("attack"))
	var motion := InputEventJoypadMotion.new()
	motion.axis = JOY_AXIS_LEFT_X
	motion.axis_value = -1.0
	var restored: InputEvent = SettingsManager._deserialize_input_event(SettingsManager._serialize_input_event(motion))
	assert(restored is InputEventJoypadMotion and restored.axis_value < 0)
	print("INPUT MAPPING CHECK PASSED")
	get_tree().quit()
