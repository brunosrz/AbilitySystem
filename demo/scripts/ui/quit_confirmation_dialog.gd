extends PanelContainer

const UIStyle = preload("res://scripts/ui/common/interface_style.gd")

@onready var yes_button: Button = $Center/Card/MarginContainer/VBoxContainer/HBoxContainer/YesButton
@onready var no_button: Button = $Center/Card/MarginContainer/VBoxContainer/HBoxContainer/NoButton


func _ready() -> void:
	UIStyle.apply_panel($Center/Card)
	UIStyle.button_style(yes_button)
	yes_button.add_theme_stylebox_override("normal", preload("res://resources/royal_danger.tres"))
	yes_button.add_theme_color_override("font_color", Color("fff0cf"))
	UIStyle.button_style(no_button)
	GlobalEvents.game_state_updated.connect(_on_game_state_updated)

	yes_button.pressed.connect(_on_yes_button_pressed)
	no_button.pressed.connect(_on_no_button_pressed)

	hide()

	process_mode = Node.PROCESS_MODE_ALWAYS

	GlobalEvents.show_quit_confirmation_requested.connect(_on_show_quit_confirmation_requested)
	GlobalEvents.hide_quit_confirmation_requested.connect(_on_hide_quit_confirmation_requested)


func _exit_tree() -> void:
	GlobalEvents.show_quit_confirmation_requested.disconnect(_on_show_quit_confirmation_requested)
	GlobalEvents.hide_quit_confirmation_requested.disconnect(_on_hide_quit_confirmation_requested)


func _on_yes_button_pressed() -> void:
	GlobalEvents.quit_confirmed.emit()


func _on_no_button_pressed() -> void:
	GlobalEvents.quit_cancelled.emit()
	hide()


func _on_show_quit_confirmation_requested() -> void:
	show()
	no_button.call_deferred("grab_focus")


func _on_hide_quit_confirmation_requested() -> void:
	hide()


func _on_game_state_updated(state_data: Dictionary) -> void:
	var new_state_key = state_data.get("new_state", "")
	visible = (
		new_state_key == GameManager.GameState.keys()[GameManager.GameState.QUIT_CONFIRMATION]
	)
