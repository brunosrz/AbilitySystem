extends Node

func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var options := preload("res://scenes/ui/options_menu.tscn").instantiate()
	add_child(options)
	await get_tree().process_frame
	assert(options._account_button != null)
	options._show_account()
	assert(options._account_panel.visible)
	options._on_video_button_pressed()
	assert(not options._account_panel.visible)
	GameManager.flow_return_to_settings = true
	GameManager.navigate_flow("auth", true)
	GameManager.set_game_state({"new_state": "FLOW"})
	GameManager.back_from_flow()
	assert(GameManager.current_game_state == GameManager.GameState.SETTINGS)
	print("ACCOUNT SETTINGS CHECK PASSED")
	get_tree().quit()
