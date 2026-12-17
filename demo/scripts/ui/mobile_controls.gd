extends Control
## Touch input is owned per finger so simultaneous actions can be released independently.

const DEAD_ZONE := 0.16
var _fingers: Dictionary = {}
var _action_counts: Dictionary = {}
var _move := Vector2.ZERO
var _aim := Vector2.ZERO
var _enabled := false
@onready var joystick: Control = $Movement
@onready var nub: TextureRect = $Movement/Nub
@onready var aim_area: Control = $Aim
@onready var buttons: Array[Node] = $Actions.get_children()


func _ready() -> void:
	_enabled = OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--touch-controls")
	GlobalEvents.game_state_updated.connect(_on_game_state_updated)
	visible = _enabled and GameManager.current_game_state == GameManager.GameState.PLAYING
	get_window().focus_exited.connect(_release_all)
	visibility_changed.connect(_on_visibility_changed)
	resized.connect(_update_safe_area)
	_update_safe_area()


func _update_safe_area() -> void:
	if not is_node_ready():
		return
	if not OS.has_feature("mobile"):
		return
	# Convert the display safe area into the viewport's stretched coordinates.
	var safe := DisplayServer.get_display_safe_area()
	var screen_to_local := get_global_transform_with_canvas().affine_inverse()
	var screen_transform := get_viewport().get_screen_transform()
	var transform := screen_to_local * screen_transform.affine_inverse()
	var top_left := transform * Vector2(safe.position)
	var bottom_right := transform * Vector2(safe.end)
	var inset := Vector2(maxf(0, top_left.x), maxf(0, top_left.y))
	var end_inset := Vector2(maxf(0, size.x - bottom_right.x), maxf(0, size.y - bottom_right.y))
	$Movement.position = Vector2(24 + inset.x, size.y - 204 - end_inset.y)
	$Actions.position = Vector2(size.x - 292 - end_inset.x, size.y - 230 - end_inset.y)
	$Pause.position = Vector2(size.x * 0.5 + 155, 16 + inset.y)
	$Aim.position = Vector2(size.x - 292 - end_inset.x, size.y - 410 - end_inset.y)


func _input(event: InputEvent) -> void:
	if not _enabled or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
			var target := _target_at(point)
			if target == "":
				return
			_fingers[event.index] = target
			_update_target(target, point, true)
		else:
			if not _fingers.has(event.index):
				return
			var target: String = _fingers[event.index]
			_fingers.erase(event.index)
			_update_target(target, Vector2.ZERO, false)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and _fingers.has(event.index):
		var target: String = _fingers[event.index]
		if target in ["move", "aim"]:
			var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
			_update_target(target, point, true)
		get_viewport().set_input_as_handled()


func _target_at(point: Vector2) -> String:
	# Buttons take precedence over the larger aiming area.
	for button: Control in buttons:
		if button.get_rect().has_point(point - $Actions.position):
			return str(button.get_meta("action"))
	if $Pause.get_rect().has_point(point):
		return "pause"
	if joystick.get_rect().has_point(point) and not _has_target("move"):
		return "move"
	if aim_area.get_rect().has_point(point) and not _has_target("aim"):
		return "aim"
	return ""


func _has_target(target: String) -> bool:
	return _fingers.values().has(target)


func _update_target(target: String, point: Vector2, pressed: bool) -> void:
	match target:
		"move":
			var radius := joystick.size.x * 0.32
			var offset := (point - joystick.get_rect().get_center()).limit_length(radius) if pressed else Vector2.ZERO
			_move = offset / radius
			if _move.length() < DEAD_ZONE:
				_move = Vector2.ZERO
			nub.position = (joystick.size - nub.size) * 0.5 + offset
			_set_strength("move_left", maxf(0, -_move.x))
			_set_strength("move_right", maxf(0, _move.x))
			_set_strength("move_up", maxf(0, -_move.y))
			_set_strength("move_down", maxf(0, _move.y))
		"aim":
			var offset := point - aim_area.get_rect().get_center()
			if pressed and offset.length() > 12:
				_aim = offset.normalized()
			elif not pressed:
				_aim = Vector2.ZERO
		_:
			_set_button(target, pressed)


func aim_direction() -> Vector2:
	return _aim


func _set_strength(action: String, strength: float) -> void:
	if strength > 0:
		Input.action_press(action, strength)
	elif _action_counts.get(action, false):
		Input.action_release(action)
	_action_counts[action] = strength > 0


func _set_button(action: String, pressed: bool) -> void:
	var count := int(_action_counts.get(action, 0))
	var next := maxi(0, count + (1 if pressed else -1))
	_action_counts[action] = next
	if (count == 0) == (next == 0):
		return
	var event := InputEventAction.new()
	event.action = action
	event.pressed = next > 0
	event.strength = 1.0 if event.pressed else 0.0
	Input.parse_input_event(event)


func _release_all() -> void:
	_fingers.clear()
	_update_target("move", Vector2.ZERO, false)
	_aim = Vector2.ZERO
	for action: String in _action_counts.keys():
		if action not in ["move_left", "move_right", "move_up", "move_down"]:
			if int(_action_counts[action]) > 0:
				_action_counts[action] = 1
				_set_button(action, false)
	_action_counts.clear()


func _on_visibility_changed() -> void:
	if is_node_ready() and not is_visible_in_tree():
		_release_all()


func _on_game_state_updated(state: Dictionary) -> void:
	visible = _enabled and state.get("new_state", "") == "PLAYING"
