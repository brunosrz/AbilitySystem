extends ASCue

@export var movement_speed: float = 780.0
@export var movement_duration: float = 0.22


func _on_active(spec: ASCueSpec) -> void:
	var fighter: Node = spec.target_node as Node
	if fighter == null or not fighter.has_method(&"begin_movement_ability"):
		return
	fighter.call(&"begin_movement_ability", movement_speed, movement_duration)


func _on_remove(spec: ASCueSpec) -> void:
	var fighter: Node = spec.target_node as Node
	if fighter == null or not fighter.has_method(&"end_movement_ability"):
		return
	fighter.call(&"end_movement_ability")
