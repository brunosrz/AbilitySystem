extends HBoxContainer

signal remap_requested(action: String, input_type: String)

var action_name: String

@onready var action_label: Label = $ActionLabel
@onready var key_button: Button = $KeyButton
@onready var controller_button: Button = $ControllerButton
@onready var mouse_button: Button = $MouseButton


func _ready() -> void:
	var style = preload("res://scripts/ui/common/interface_style.gd")
	for button: Button in [key_button, controller_button, mouse_button]:
		style.button_style(button)


func set_action_name(name: String) -> void:
	action_name = name
	var key := "UI_INPUT_ACTION_" + name.to_upper()
	var translated := tr(key)
	action_label.text = translated if translated != key else name.replace("_", " ").capitalize()


func update_bindings(bindings: Array) -> void:
	var keyboard_bindings: PackedStringArray = []
	var controller_bindings: PackedStringArray = []
	var mouse_bindings: PackedStringArray = []
	for event_data: Dictionary in bindings:
		match event_data.get("type", ""):
			"InputEventKey":
				var parts := PackedStringArray()
				for modifier in ["ctrl", "alt", "shift", "meta"]:
					if event_data.get(modifier, false):
						parts.append(modifier.capitalize())
				parts.append(OS.get_keycode_string(int(event_data.get("keycode", 0)) as Key))
				keyboard_bindings.append("+".join(parts))
			"InputEventJoypadMotion":
				controller_bindings.append("Axis %s %s" % [event_data.get("axis", 0), "−" if int(event_data.get("direction", 1)) < 0 else "+"])
			"InputEventJoypadButton":
				controller_bindings.append("J%s" % event_data.get("button_index", 0))
			"InputEventMouseButton":
				mouse_bindings.append("M%s" % event_data.get("button_index", 0))

	key_button.text = " / ".join(keyboard_bindings) if not keyboard_bindings.is_empty() else tr("UI_NONE")
	controller_button.text = " / ".join(controller_bindings) if not controller_bindings.is_empty() else tr("UI_NONE")
	mouse_button.text = " / ".join(mouse_bindings) if not mouse_bindings.is_empty() else tr("UI_NONE")


func get_button_for_type(input_type: String) -> Button:
	match input_type:
		"keyboard":
			return key_button
		"controller":
			return controller_button
		"mouse":
			return mouse_button
	return null


func set_listening(input_type: String) -> void:
	var button = get_button_for_type(input_type)
	if button:
		button.text = tr("UI_INPUT_LISTENING")


func _on_key_button_pressed() -> void:
	remap_requested.emit(action_name, "keyboard")


func _on_controller_button_pressed() -> void:
	remap_requested.emit(action_name, "controller")


func _on_mouse_button_pressed() -> void:
	remap_requested.emit(action_name, "mouse")
