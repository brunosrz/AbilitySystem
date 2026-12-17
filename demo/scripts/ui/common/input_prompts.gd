extends RefCounted

const ROOT := "res://assets/ui/kenney/runtime/"


static func icon_for(event: InputEvent, style: String) -> Texture2D:
	var folder := "keyboard"
	var icon := ""
	if event is InputEventKey:
		var code: Key = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		icon = "keyboard_" + OS.get_keycode_string(code).to_lower().replace(" ", "_")
	elif event is InputEventMouseButton:
		var mouse_names := {
			MOUSE_BUTTON_LEFT: "mouse_left", MOUSE_BUTTON_RIGHT: "mouse_right",
			MOUSE_BUTTON_MIDDLE: "mouse_scroll", MOUSE_BUTTON_XBUTTON1: "mouse_side_back",
			MOUSE_BUTTON_XBUTTON2: "mouse_side_forward", MOUSE_BUTTON_WHEEL_UP: "mouse_scroll_up",
			MOUSE_BUTTON_WHEEL_DOWN: "mouse_scroll_down",
		}
		icon = mouse_names.get(event.button_index, "")
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		folder = style if style in ["xbox", "switch", "deck", "generic"] else "xbox"
		var buttons := {
			"xbox": ["xbox_button_a", "xbox_button_b", "xbox_button_x", "xbox_button_y", "xbox_button_back", "xbox_guide", "xbox_button_start", "xbox_ls", "xbox_rs", "xbox_lb", "xbox_rb", "xbox_dpad_up", "xbox_dpad_down", "xbox_dpad_left", "xbox_dpad_right"],
			"switch": ["switch_button_b", "switch_button_a", "switch_button_y", "switch_button_x", "switch_button_minus", "switch_button_home", "switch_button_plus", "switch_stick_l_press", "switch_stick_r_press", "switch_button_l", "switch_button_r", "switch_dpad_up", "switch_dpad_down", "switch_dpad_left", "switch_dpad_right"],
			"deck": ["steamdeck_button_a", "steamdeck_button_b", "steamdeck_button_x", "steamdeck_button_y", "steamdeck_button_view", "steamdeck_button_guide", "steamdeck_button_options", "steamdeck_stick_l_press", "steamdeck_stick_r_press", "steamdeck_button_l1", "steamdeck_button_r1", "steamdeck_dpad_up", "steamdeck_dpad_down", "steamdeck_dpad_left", "steamdeck_dpad_right"],
			"generic": ["generic_button_circle", "generic_button_square", "generic_button", "generic_button_circle", "generic_button", "generic_button", "generic_button", "generic_stick_press", "generic_stick_press", "generic_button_trigger_a", "generic_button_trigger_b", "generic_stick_up", "generic_stick_down", "generic_stick_left", "generic_stick_right"],
		}
		if event is InputEventJoypadButton:
			var names: Array = buttons[folder]
			if event.button_index >= 0 and event.button_index < names.size():
				icon = names[event.button_index]
		else:
			var axes := {
				"xbox": ["xbox_stick_l_horizontal", "xbox_stick_l_vertical", "xbox_stick_r_horizontal", "xbox_stick_r_vertical", "xbox_lt", "xbox_rt"],
				"switch": ["switch_stick_l_horizontal", "switch_stick_l_vertical", "switch_stick_r_horizontal", "switch_stick_r_vertical", "switch_button_zl", "switch_button_zr"],
				"deck": ["steamdeck_stick_l_horizontal", "steamdeck_stick_l_vertical", "steamdeck_stick_r_horizontal", "steamdeck_stick_r_vertical", "steamdeck_button_l2", "steamdeck_button_r2"],
				"generic": ["generic_joystick_horizontal", "generic_stick_vertical", "generic_stick_horizontal", "generic_stick_vertical", "generic_button_trigger_a", "generic_button_trigger_b"],
			}
			var names: Array = axes[folder]
			if event.axis >= 0 and event.axis < names.size():
				icon = names[event.axis]
	if icon.is_empty():
		return null
	var path := ROOT + folder + "/" + icon + ".png"
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


static func events_for(action: String, gamepad: bool) -> Array[InputEvent]:
	var result: Array[InputEvent] = []
	if not InputMap.has_action(action):
		return result
	for event: InputEvent in InputMap.action_get_events(action):
		if gamepad and (event is InputEventJoypadButton or event is InputEventJoypadMotion):
			result.append(event)
			break
		if not gamepad and (event is InputEventKey or event is InputEventMouseButton):
			result.append(event)
	return result
