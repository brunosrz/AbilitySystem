extends BTAction
## LimboAI task that selects an opponent and writes a compact command for the arena.

@export var melee_range: float = 46.0
@export var safe_melee_distance: float = 32.0
@export var ranged_safe_distance: float = 170.0
@export var ranged_preferred_distance: float = 280.0
@export var retreat_seconds: float = 1.4
@export var reengage_delay_seconds: float = 1.5
@export var melee_reengage_distance: float = 160.0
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
	var retreat_left := maxf(0.0, float(agent.get_meta("demo_bot_retreat", 0.0)) - delta)
	if retreat_left <= 0.0 and absf(horizontal_distance) < safe_melee_distance:
		retreat_left = retreat_seconds
		agent.set_meta("demo_bot_next_engage", Time.get_ticks_msec() + int((retreat_seconds + reengage_delay_seconds) * 1000.0))
	agent.set_meta("demo_bot_retreat", retreat_left)
	var next_engage := int(agent.get_meta("demo_bot_next_engage", 0))
	var can_engage := Time.get_ticks_msec() >= next_engage
	var direction := _combat_axis(horizontal_distance, equipped in ["bow", "pistol"], retreat_left > 0.0, can_engage)
	if (agent.global_position.x < 72.0 and direction < 0.0) or (agent.global_position.x > 1208.0 and direction > 0.0):
		direction = 0.0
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
	if retreat_left <= 0.0 and can_engage:
		if equipped in ["bow", "pistol"]:
			if agent.global_position.distance_to(target.global_position) <= ranged_range and randf() < delta * 0.28:
				agent.set_meta("demo_bot_attack", "arrow" if equipped == "bow" else equipped)
				agent.set_meta("demo_bot_retreat", retreat_seconds)
				agent.set_meta("demo_bot_next_engage", Time.get_ticks_msec() + int((retreat_seconds + reengage_delay_seconds) * 1000.0))
		elif vertical_distance < 82.0 and absf(horizontal_distance) <= melee_range and randf() < delta * 0.8:
			agent.set_meta("demo_bot_attack", "strike" if equipped == "fist" else equipped)
			agent.set_meta("demo_bot_retreat", retreat_seconds)
			agent.set_meta("demo_bot_next_engage", Time.get_ticks_msec() + int((retreat_seconds + reengage_delay_seconds) * 1000.0))
	return RUNNING


func _combat_axis(horizontal_distance: float, ranged: bool, retreating: bool, can_engage: bool = true) -> float:
	var distance := absf(horizontal_distance)
	var toward := signf(horizontal_distance)
	if is_zero_approx(toward):
		toward = 1.0
	if retreating or distance < (ranged_safe_distance if ranged else safe_melee_distance):
		return -toward
	if ranged:
		if distance > ranged_preferred_distance:
			return toward
	elif distance > melee_reengage_distance or (can_engage and distance > melee_range):
		return toward
	return 0.0
