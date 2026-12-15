extends ASCue

@export var movement_speed: float = 780.0
@export var movement_duration: float = 0.22


func _on_active(spec: ASCueSpec) -> void:
	var fighter := spec.target_node as PlayerFighter
	if fighter == null:
		return
	fighter.begin_movement_ability(movement_speed, movement_duration)


func _on_remove(spec: ASCueSpec) -> void:
	var fighter := spec.target_node as PlayerFighter
	if fighter == null:
		return
	fighter.end_movement_ability()
