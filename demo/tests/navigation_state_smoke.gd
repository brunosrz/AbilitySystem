extends Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	GameManager.set_game_state({"new_state": "PAUSED"})
	assert(GameManager.current_game_state == GameManager.GameState.MENU)
	GameManager.navigate_flow("auth", true)
	GameManager.set_game_state({"new_state": "FLOW"})
	GlobalEvents.scene_push_requested.emit("res://scenes/ui/online_flow.tscn")
	await get_tree().process_frame
	assert(not get_tree().paused)
	GameManager.navigate_flow("profile")
	GameManager.back_from_flow()
	assert(GameManager.flow_history.back() == "auth")
	GameManager.set_game_state({"new_state": "SETTINGS"})
	assert(not get_tree().paused)
	GameManager._on_return_to_previous_state_requested()
	assert(GameManager.current_game_state == GameManager.GameState.FLOW)
	GameManager.set_game_state({"new_state": "PLAYING"})
	GameManager.set_game_state({"new_state": "PAUSED"})
	assert(get_tree().paused)
	GameManager.set_game_state({"new_state": "SETTINGS"})
	assert(get_tree().paused)
	GameManager._on_return_to_previous_state_requested()
	assert(GameManager.current_game_state == GameManager.GameState.PAUSED)
	GameManager.set_game_state({"new_state": "FLOW"})
	GameManager.back_from_flow()
	assert(GameManager.current_game_state == GameManager.GameState.MENU)
	print("NAVIGATION CHECK PASSED")
	get_tree().quit()
