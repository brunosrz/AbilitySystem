extends Panel

const CLICK_SOUND = "click1"
const HOVER_SOUND = "high_down"

@onready var new_game_button: Button = $MainButtons/NewGameButton
@onready var options_button: Button = $MainButtons/OptionsButton
@onready var exit_button: Button = $MainButtons/ExitButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for button: Button in [new_game_button, options_button, exit_button]:
		preload("res://scripts/ui/common/interface_style.gd").button_style(button, button == new_game_button)

	hide()

	new_game_button.mouse_entered.connect(_on_button_mouse_entered)
	options_button.mouse_entered.connect(_on_button_mouse_entered)
	exit_button.mouse_entered.connect(_on_button_mouse_entered)

	GlobalEvents.game_state_updated.connect(_on_game_state_updated)


func _exit_tree():
	GlobalEvents.game_state_updated.disconnect(_on_game_state_updated)


func _on_resume_button_pressed() -> void:
	SoundSys.play_sfx_requested.emit("ui_click")

	GlobalEvents.request_game_state_change.emit(
		{
			"new_state": GameManager.GameState.keys()[GameManager.GameState.PLAYING],
			"reason": "resume_game"
		}
	)


func _on_options_button_pressed() -> void:
	SoundSys.play_sfx_requested.emit("ui_click")

	GlobalEvents.request_game_state_change.emit(
		{
			"new_state": GameManager.GameState.keys()[GameManager.GameState.SETTINGS],
			"reason": "open_options_from_pause"
		}
	)


func _on_exit_button_pressed() -> void:
	SoundSys.play_sfx_requested.emit("ui_click")
	GlobalEvents.request_game_state_change.emit(
		{
			"new_state": GameManager.GameState.keys()[GameManager.GameState.QUIT_CONFIRMATION],
			"reason": "exit_game_from_pause"
		}
	)


func _on_button_mouse_entered():
	SoundSys.play_sfx_requested.emit("ui_rollover", "SFX")


func _on_game_state_updated(state_data: Dictionary) -> void:
	var new_state_key = state_data.get("new_state", "")
	visible = (new_state_key == GameManager.GameState.keys()[GameManager.GameState.PAUSED])
