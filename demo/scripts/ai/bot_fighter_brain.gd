extends BTAction
## LimboAI task that selects an opponent and writes a compact command for the arena.

@export var melee_range: float = 92.0
@export var ranged_range: float = 420.0


func _tick(delta: float) -> Status:
	var arena: Node = agent
	while is_instance_valid(arena) and not arena.has_method("choose_bot_target"):
		arena = arena.get_parent()
	if not is_instance_valid(arena) or not arena.has_method("choose_bot_target"):
		return FAILURE
	var target: CharacterBody2D = arena.choose_bot_target(agent)
	if not is_instance_valid(target):
		return FAILURE
	var horizontal_distance: float = target.global_position.x - agent.global_position.x
	var vertical_distance: float = absf(target.global_position.y - agent.global_position.y)
	var inventory: Dictionary = agent.get_meta("demo_inventory", {"sword": true, "bow": false})
	var direction := signf(horizontal_distance)
	agent.set_meta("demo_bot_axis", direction)
	agent.set_meta("demo_bot_jump", target.global_position.y < agent.global_position.y - 45.0 and agent.is_on_floor() and randf() < delta * 1.2)
	if vertical_distance < 82.0 and absf(horizontal_distance) <= melee_range and randf() < delta * 0.8:
		agent.set_meta("demo_bot_attack", "katana" if inventory.get("katana", false) else "strike")
	elif inventory.get("bow", false) and absf(horizontal_distance) <= ranged_range and randf() < delta * 0.28:
		agent.set_meta("demo_bot_attack", "arrow")
	return RUNNING
