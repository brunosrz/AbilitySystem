extends ASCue


func _on_active(spec: ASCueSpec) -> void:
	var fighter: Node = spec.target_node as Node
	if fighter == null or not fighter.has_method(&"begin_jump_ability"):
		return
	fighter.call(&"begin_jump_ability")
