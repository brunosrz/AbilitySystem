extends VBoxContainer

const PROMPT_STYLES := ["xbox", "switch", "deck", "generic"]
const PROMPT_NAMES := ["Xbox", "Nintendo Switch", "Steam Deck", "Generic"]

var _pending_rebind: Dictionary = {}

@onready var input_actions_container: VBoxContainer = $ScrollContainer/InputActionsContainer
@onready var reset_button: Button = $ResetButton


func _ready() -> void:
	GlobalEvents.loading_input_map_changed.connect(_update_ui)
	var selector: OptionButton = $PromptStyle/Select
	for label: String in PROMPT_NAMES:
		selector.add_item(label)
	selector.item_selected.connect(_on_prompt_style_selected)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	GlobalEvents.loading_settings_changed.connect(_sync_prompt_style)
	_sync_prompt_style(SettingsManager.settings)
	_on_joy_connection_changed(0, false)
	for row in input_actions_container.get_children():
		if row.has_meta("action"):
			row.remap_requested.connect(_on_remap_requested.bind(row))
	reset_button.pressed.connect(_on_reset_button_pressed)
	preload("res://scripts/ui/common/interface_style.gd").button_style(reset_button)

	GlobalEvents.request_loading_input_map_changed.emit()


func _update_ui(input_map_data: Dictionary) -> void:
	_pending_rebind = {}

	for row in input_actions_container.get_children():
		if not row.has_meta("action"):
			continue
		var action: String = row.get_meta("action")
		row.visible = input_map_data.get("general", {}).has(action)
		row.set_action_name(action)
		row.update_bindings(input_map_data.get("general", {}).get(action, []))


func _on_reset_button_pressed() -> void:
	GlobalEvents.request_reset_input_map.emit()


func _on_remap_requested(action: String, input_type: String, row: Node) -> void:
	if not _pending_rebind.is_empty():
		return

	row.set_listening(input_type)
	_pending_rebind = {"action": action, "input_type": input_type}


func _input(event: InputEvent) -> void:
	if _pending_rebind.is_empty() or not is_visible_in_tree():
		return

	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_cancel_pending_rebind()
		return

	var input_type: String = _pending_rebind["input_type"]
	var captured_event: InputEvent = null

	match input_type:
		"keyboard":
			if event is InputEventKey and event.pressed and not event.echo:
				captured_event = event
		"controller":
			if event is InputEventJoypadButton and event.pressed:
				captured_event = event
			elif event is InputEventJoypadMotion and absf(event.axis_value) >= 0.7:
				var axis := InputEventJoypadMotion.new()
				axis.axis = event.axis
				axis.axis_value = signf(event.axis_value)
				axis.device = -1
				captured_event = axis
		"mouse":
			if event is InputEventMouseButton and event.pressed:
				captured_event = event

	if captured_event == null:
		return

	get_viewport().set_input_as_handled()

	var action: String = _pending_rebind["action"]
	_pending_rebind = {}
	SettingsManager.rebind_action(action, input_type, captured_event)


func _cancel_pending_rebind() -> void:
	_pending_rebind = {}
	GlobalEvents.request_loading_input_map_changed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree() and not _pending_rebind.is_empty():
		_cancel_pending_rebind()


func _sync_prompt_style(settings: Dictionary) -> void:
	var index := PROMPT_STYLES.find(str(settings.get("gamepad_prompt_style", "xbox")))
	$PromptStyle/Select.select(maxi(index, 0))


func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	$PromptStyle.visible = not Input.get_connected_joypads().is_empty()


func _on_prompt_style_selected(index: int) -> void:
	GlobalEvents.setting_changed.emit({"gamepad_prompt_style": PROMPT_STYLES[index]})
