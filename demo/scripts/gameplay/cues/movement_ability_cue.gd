extends ASCue

@export var animation_name: StringName = &"dash"
@export var movement_speed: float = 780.0
@export var movement_duration: float = 0.22


func _on_active(spec: ASCueSpec) -> void:
	var fighter := spec.target_node as PlayerFighter
	if fighter == null:
		return
	fighter.begin_movement_ability(animation_name, movement_speed, movement_duration)
