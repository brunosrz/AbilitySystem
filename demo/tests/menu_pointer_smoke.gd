extends Node


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var manager := preload("res://singletons/scenes/scene_manager.tscn").instantiate()
	add_child(manager)
	await get_tree().process_frame
	await get_tree().process_frame
	var button: Button = manager.get_node(
		"MenuViewportContainer/GameViewport/Control/MainMenu/CenterContainer/MenuColumn/MainButtons/OptionsButton"
	)
	var clicks := [false]
	button.pressed.connect(func() -> void: clicks[0] = true)
	var point := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	get_viewport().notify_mouse_entered()
	get_viewport().push_input(motion, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		get_viewport().push_input(event, true)
	await get_tree().process_frame
	assert(clicks[0])
	assert(GameManager.current_game_state == GameManager.GameState.SETTINGS)
	manager.queue_free()
	await get_tree().process_frame
	print("MENU POINTER CHECK PASSED")
	get_tree().quit()
