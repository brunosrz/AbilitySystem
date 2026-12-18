extends PanelContainer

@onready var label: Label = $Label
@onready var animation_player: AnimationPlayer = $AnimationPlayer


func show_toast(message: String, type: String = "info") -> void:
	label.text = message


	visible = true
	animation_player.play("fade_in_out")


func _on_animation_player_animation_finished(anim_name: String) -> void:
	if anim_name == "fade_in_out":
		visible = false
		queue_free()
