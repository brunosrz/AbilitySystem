extends PanelContainer

@onready var label: Label = $Label
@onready var animation_player: AnimationPlayer = $AnimationPlayer


func show_toast(message: String, type: String = "info") -> void:
	label.text = message

	var panel_style := StyleBoxFlat.new()
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(8)
	panel_style.content_margin_left = 16.0
	panel_style.content_margin_top = 10.0
	panel_style.content_margin_right = 16.0
	panel_style.content_margin_bottom = 10.0
	panel_style.shadow_color = Color(0, 0, 0, 0.35)
	panel_style.shadow_size = 12
	panel_style.shadow_offset = Vector2(0, 4)

	match type:
		"info":
			panel_style.bg_color = Color("29292b")
			panel_style.border_color = Color("68686b")
		"success":
			panel_style.bg_color = Color("26352c")
			panel_style.border_color = Color("587260")
		"error":
			panel_style.bg_color = Color("392829")
			panel_style.border_color = Color("805457")
		_:
			panel_style.bg_color = Color("2d2d2e")
			panel_style.border_color = Color("606063")
	add_theme_stylebox_override("panel", panel_style)

	visible = true
	animation_player.play("fade_in_out")


func _on_animation_player_animation_finished(anim_name: String) -> void:
	if anim_name == "fade_in_out":
		visible = false
		queue_free()
