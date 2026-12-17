extends PanelContainer

@onready var label: Label = $Label
@onready var animation_player: AnimationPlayer = $AnimationPlayer


func show_toast(message: String, type: String = "info") -> void:
	label.text = message

	var panel_style := (preload("res://resources/pixel_pressed.tres") if type == "error" else preload("res://resources/pixel_panel.tres")) as StyleBoxTexture
	add_theme_stylebox_override("panel", panel_style)

	visible = true
	animation_player.play("fade_in_out")


func _on_animation_player_animation_finished(anim_name: String) -> void:
	if anim_name == "fade_in_out":
		visible = false
		queue_free()
