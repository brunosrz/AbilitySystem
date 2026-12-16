extends Button

@onready var animation_player: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	focus_entered.connect(_on_focus_entered)
	focus_exited.connect(_on_focus_exited)


func _on_focus_entered() -> void:
	animation_player.play("focus", -1.0, 1.0)


func _on_focus_exited() -> void:
	animation_player.play("focus", -1.0, -1.0, true)
