extends ASCue


func _on_active(spec: ASCueSpec) -> void:
	var fighter := spec.target_node as PlayerFighter
	if fighter == null:
		return
	fighter.begin_jump_ability()
