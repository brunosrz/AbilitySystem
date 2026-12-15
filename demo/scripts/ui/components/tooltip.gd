extends Control

@onready var label: Label = $Label


func _ready() -> void:
	visible = false


func set_text(text_content: String) -> void:
	label.text = text_content
	var label_size := label.get_combined_minimum_size()
	custom_minimum_size = Vector2(maxf(280.0, label_size.x + 28.0), maxf(52.0, label_size.y + 20.0))
	size = custom_minimum_size
