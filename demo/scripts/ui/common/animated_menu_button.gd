extends Button

@export var compact := false


func _ready() -> void:
	clip_text = false
	alignment = HORIZONTAL_ALIGNMENT_CENTER
	text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	if compact:
		custom_minimum_size = Vector2(208, 40)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_entered.connect(grab_focus)
