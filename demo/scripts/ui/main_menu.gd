extends Panel

const UIStyle = preload("res://scripts/ui/common/interface_style.gd")

const BUTTON_SIZE := Vector2(300, 48)
const FOCUSED_SIZE := Vector2(318, 56)
const BUTTON_FONT_SIZE := 18
const FOCUSED_FONT_SIZE := 20
const FOCUS_DURATION := 0.24

const ONLINE_FLOW_SCENE := "res://scenes/ui/online_flow.tscn"

@onready var singleplayer_button: Button = $CenterContainer/MenuColumn/MainButtons/SingleplayerButton
@onready var multiplayer_button: Button = $CenterContainer/MenuColumn/MainButtons/MultiplayerButton
@onready var account_button: Button = $CenterContainer/MenuColumn/MainButtons/AccountButton
@onready var options_button: Button = $CenterContainer/MenuColumn/MainButtons/OptionsButton
@onready var exit_button: Button = $CenterContainer/MenuColumn/MainButtons/ExitButton


func _ready() -> void:
	for button: Button in [singleplayer_button, multiplayer_button, account_button, options_button, exit_button]:
		UIStyle.button_style(button)
	for button in [singleplayer_button, multiplayer_button, account_button, options_button, exit_button]:
		button.mouse_entered.connect(_on_button_mouse_entered)
		button.mouse_entered.connect(button.grab_focus)
		button.focus_entered.connect(_animate_menu_focus.bind(button, true))
		button.focus_exited.connect(_animate_menu_focus.bind(button, false))
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.custom_minimum_size = BUTTON_SIZE
		button.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
		button.focus_neighbor_top = button.get_path_to(_menu_neighbor(button, -1))
		button.focus_neighbor_bottom = button.get_path_to(_menu_neighbor(button, 1))
	GlobalEvents.game_state_updated.connect(_on_game_state_updated)
	GameManager.connection_changed.connect(_on_connection_changed)
	_refresh_account_button()
	singleplayer_button.call_deferred("grab_focus")


func _animate_menu_focus(button: Button, focused: bool) -> void:
	if button.has_meta("focus_tween"):
		var previous: Tween = button.get_meta("focus_tween")
		if previous != null:
			previous.kill()
	var target_size := FOCUSED_SIZE if focused else BUTTON_SIZE
	var target_font := FOCUSED_FONT_SIZE if focused else BUTTON_FONT_SIZE
	var current_font := button.get_theme_font_size("font_size")
	var tween := button.create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	# Animate the minimum size so VBoxContainer moves the neighboring buttons.
	tween.tween_property(button, "custom_minimum_size", target_size, FOCUS_DURATION)
	tween.tween_method(_set_button_font_size.bind(button), float(current_font), float(target_font), FOCUS_DURATION)
	button.set_meta("focus_tween", tween)


func _set_button_font_size(font_size: float, button: Button) -> void:
	button.add_theme_font_size_override("font_size", roundi(font_size))


func _menu_neighbor(button: Button, direction: int) -> Button:
	var buttons: Array[Button] = [singleplayer_button, multiplayer_button, account_button, options_button, exit_button]
	return buttons[posmod(buttons.find(button) + direction, buttons.size())]


func _exit_tree() -> void:
	GlobalEvents.game_state_updated.disconnect(_on_game_state_updated)
	GameManager.connection_changed.disconnect(_on_connection_changed)


func _on_singleplayer_button_pressed() -> void:
	_open_flow("singleplayer")


func _on_multiplayer_button_pressed() -> void:
	_open_flow("lobby" if GameManager.session != null else "auth")


func _on_account_button_pressed() -> void:
	_open_flow("profile" if GameManager.session != null else "auth")


func _open_flow(view_name: String) -> void:
	SoundSys.play_sfx_requested.emit("ui_click", "SFX")
	GameManager.requested_view = view_name
	GlobalEvents.request_game_state_change.emit(
		{
			"new_state": GameManager.GameState.keys()[GameManager.GameState.PLAYING],
			"reason": "open_%s" % view_name,
		}
	)
	GlobalEvents.scene_push_requested.emit(ONLINE_FLOW_SCENE)


func _on_options_button_pressed() -> void:
	SoundSys.play_sfx_requested.emit("ui_click", "SFX")
	GlobalEvents.request_game_state_change.emit(
		{
			"new_state": GameManager.GameState.keys()[GameManager.GameState.SETTINGS],
			"reason": "open_options",
		}
	)


func _on_exit_button_pressed() -> void:
	SoundSys.play_sfx_requested.emit("ui_click", "SFX")
	GlobalEvents.request_game_state_change.emit(
		{
			"new_state": GameManager.GameState.keys()[GameManager.GameState.QUIT_CONFIRMATION],
			"reason": "exit_game",
		}
	)


func _on_button_mouse_entered() -> void:
	SoundSys.play_sfx_requested.emit("ui_rollover", "SFX")


func _on_connection_changed(_connected: bool) -> void:
	_refresh_account_button()


func _refresh_account_button() -> void:
	account_button.text = tr("GAME_PROFILE") if GameManager.session != null else tr("GAME_ACCOUNT")


func _on_game_state_updated(state_data: Dictionary) -> void:
	visible = state_data.get("new_state", "") == GameManager.GameState.keys()[GameManager.GameState.MENU]
	if visible:
		_refresh_account_button()
		singleplayer_button.call_deferred("grab_focus")
