extends Node

const REQUIRED_CLASSES := ["ASComponent", "ASAbility", "ASStateSnapshot", "ASContainerField", "BTPlayer"]


func _ready() -> void:
	var missing: PackedStringArray = []
	for required_class: String in REQUIRED_CLASSES:
		if not ClassDB.class_exists(required_class):
			missing.append(required_class)
	if not missing.is_empty():
		push_error("Ability System / LimboAI extension classes were not registered: %s" % ", ".join(missing))
		get_tree().quit(1)
		return
	get_tree().quit(0)
