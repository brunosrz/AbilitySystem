extends Node

const TOUCH_SCENE := preload("res://scenes/ui/mobile/touch_controls.tscn")


func _ready() -> void:
	var controls := TOUCH_SCENE.instantiate()
	add_child(controls)
	controls._enabled = true
	controls.show()
	await get_tree().process_frame
	var move: Vector2 = controls.get_node("Movement").get_rect().get_center() + Vector2(50, 0)
	var attack: Vector2 = controls.get_node("Actions/attack").get_rect().get_center() + controls.get_node("Actions").position
	_touch(controls, 0, move, true)
	assert(Input.get_action_strength("move_right") > 0.5)
	_touch(controls, 1, attack, true)
	assert(Input.is_action_pressed("attack"))
	_touch(controls, 1, attack, false)
	assert(not Input.is_action_pressed("attack"))
	assert(Input.get_action_strength("move_right") > 0.5)
	controls._release_all()
	assert(not Input.is_action_pressed("move_right"))
	assert(controls.aim_direction().is_zero_approx())
	print("Mobile touch controls passed")
	get_tree().quit()


func _touch(controls: Control, index: int, position: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = position
	event.pressed = pressed
	controls._input(event)
	Input.flush_buffered_events()
