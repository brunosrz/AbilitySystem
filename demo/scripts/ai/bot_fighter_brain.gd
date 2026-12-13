extends BTAction
## LimboAI task that selects an opponent and writes a compact command for the arena.

@export var melee_range: float = 92.0
@export var ranged_range: float = 420.0
@export var jump_height_threshold: float = 105.0
@export var jump_approach_distance: float = 130.0
@export var jump_cooldown_seconds: float = 0.35


func _tick(delta: float) -> Status:
	var arena: Node = agent
	while is_instance_valid(arena) and not arena.has_method("choose_bot_target"):
		arena = arena.get_parent()
	if not is_instance_valid(arena) or not arena.has_method("choose_bot_target"):
		return FAILURE
	var target: CharacterBody2D = arena.choose_bot_target(agent)
	if not is_instance_valid(target):
		return FAILURE
	agent.set_meta("demo_bot_target", target)
	var horizontal_distance: float = target.global_position.x - agent.global_position.x
	var vertical_distance: float = absf(target.global_position.y - agent.global_position.y)
	var equipped := str(agent.get_meta("demo_equipped_weapon", "fist"))
	var direction := signf(horizontal_distance)
	agent.set_meta("demo_bot_axis", direction)
	var jump_cooldown := maxf(0.0, float(agent.get_meta("demo_bot_jump_cooldown", 0.0)) - delta)
	var jump_requested := false
	if (
		jump_cooldown <= 0.0
		and agent.is_on_floor()
		and target.global_position.y < agent.global_position.y - jump_height_threshold
		and absf(horizontal_distance) <= jump_approach_distance
	):
		jump_requested = true
		jump_cooldown = jump_cooldown_seconds
	agent.set_meta("demo_bot_jump_cooldown", jump_cooldown)
	agent.set_meta("demo_bot_jump", jump_requested)
	if equipped in ["bow", "pistol"]:
		if agent.global_position.distance_to(target.global_position) <= ranged_range and randf() < delta * 0.28:
			agent.set_meta("demo_bot_attack", "arrow" if equipped == "bow" else equipped)
	elif vertical_distance < 82.0 and absf(horizontal_distance) <= melee_range and randf() < delta * 0.8:
		agent.set_meta("demo_bot_attack", "strike" if equipped == "fist" else equipped)
	return RUNNING
