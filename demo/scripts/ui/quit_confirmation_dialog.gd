extends PanelContainer

const UIStyle = preload("res://scripts/ui/common/interface_style.gd")
const Backdrop = preload("res://scripts/ui/common/interface_backdrop.gd")

@onready var yes_button: Button = $Center/Card/MarginContainer/VBoxContainer/HBoxContainer/YesButton
@onready var no_button: Button = $Center/Card/MarginContainer/VBoxContainer/HBoxContainer/NoButton


func _ready() -> void:
	var backdrop := Backdrop.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	move_child(backdrop, 0)
	$Center/Card.add_theme_stylebox_override("panel", UIStyle.illuminated_surface())
	UIStyle.button_style(yes_button)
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
