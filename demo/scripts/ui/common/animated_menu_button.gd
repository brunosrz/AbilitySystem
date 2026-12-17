extends Button

const DURATION := 0.30

@export var compact := false
var _motion: Tween
var _emphasis := 0.0


func _ready() -> void:
	clip_text = false
	alignment = HORIZONTAL_ALIGNMENT_CENTER
	text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	if compact:
		custom_minimum_size = Vector2(208, 40)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_theme_font_size_override("font_size", 18)
	resized.connect(_center_pivot)
	_center_pivot()
	mouse_entered.connect(grab_focus)
	focus_entered.connect(_on_focus_entered)
	focus_exited.connect(_on_focus_exited)


func _center_pivot() -> void:
	pivot_offset = size * 0.5


func _animate_emphasis(target: float) -> void:
	if _motion != null:
		_motion.kill()
	_motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion.tween_method(_set_emphasis, _emphasis, target, DURATION)


func _set_emphasis(value: float) -> void:
	_emphasis = value
	# Keep the control inside its container while animating focus.
	self_modulate = Color.WHITE.lerp(Color(1.12, 1.07, 0.95), value)


func _on_focus_entered() -> void:
	_animate_emphasis(1.0)


func _on_focus_exited() -> void:
	_animate_emphasis(0.0)
