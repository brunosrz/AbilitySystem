extends PanelContainer

@onready var label: Label = $Label
@onready var animation_player: AnimationPlayer = $AnimationPlayer


func show_toast(message: String, type: String = "info") -> void:
	label.text = message
	label.add_theme_color_override("font_color", Color("fff0cf") if type == "error" else Color("302016"))

	var panel_style := (preload("res://resources/royal_danger.tres") if type == "error" else preload("res://resources/pixel_panel.tres")) as StyleBoxTexture
	add_theme_stylebox_override("panel", panel_style)

	visible = true
	animation_player.play("fade_in_out")


func _on_animation_player_animation_finished(anim_name: String) -> void:
	if anim_name == "fade_in_out":
		visible = false
		queue_free()
