extends Button

const MOTION_SHADER := preload("res://resources/menu_button_motion.gdshader")
const DURATION := 0.30

@export var compact := false
var _motion_material: ShaderMaterial
var _motion: Tween
var _emphasis := 0.0
var _wave: Tween
var _displacement := Vector2.ZERO


func _ready() -> void:
	clip_text = false
	alignment = HORIZONTAL_ALIGNMENT_CENTER
	text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	if compact:
		custom_minimum_size = Vector2(204, 40)
		add_theme_font_size_override("font_size", 18)
	# A unique material keeps focus transitions independent for each button.
	_motion_material = ShaderMaterial.new()
	_motion_material.shader = MOTION_SHADER
	_motion_material.set_shader_parameter("growth", Vector2(0.035, 0.06) if compact else Vector2(0.045, 0.065))
	material = _motion_material
	_set_emphasis(0.0)
	_set_displacement(Vector2.ZERO)
	resized.connect(_update_motion_size)
	_update_motion_size()
	mouse_entered.connect(grab_focus)
	focus_entered.connect(_on_focus_entered)
	focus_exited.connect(_on_focus_exited)
	get_viewport().gui_focus_changed.connect(_on_gui_focus_changed)
	if has_focus():
		_set_emphasis(1.0)


func _update_motion_size() -> void:
	_motion_material.set_shader_parameter("button_size", size)


func _set_emphasis(value: float) -> void:
	_emphasis = value
	_motion_material.set_shader_parameter("emphasis", value)


func _animate_emphasis(target: float) -> void:
	if _motion != null:
		_motion.kill()
	_motion = create_tween()
	_motion.set_trans(Tween.TRANS_SINE)
	_motion.set_ease(Tween.EASE_IN_OUT)
	_motion.tween_method(_set_emphasis, _emphasis, target, DURATION)


func _on_focus_entered() -> void:
	_animate_emphasis(1.0)


func _on_focus_exited() -> void:
	_animate_emphasis(0.0)


func _on_gui_focus_changed(focused: Control) -> void:
	var offset := Vector2.ZERO
	if focused != null and focused != self and focused.get_parent() == get_parent():
		var delta := position - focused.position
		if absf(delta.y) >= absf(delta.x) and absf(delta.y) > 0.0:
			offset.y = signf(delta.y) * 3.0
		elif absf(delta.x) > 0.0:
			offset.x = signf(delta.x) * 5.0
	if _wave != null:
		_wave.kill()
	_wave = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_wave.tween_method(_set_displacement, _displacement, offset, DURATION)


func _set_displacement(value: Vector2) -> void:
	_displacement = value
	_motion_material.set_shader_parameter("displacement", value)
