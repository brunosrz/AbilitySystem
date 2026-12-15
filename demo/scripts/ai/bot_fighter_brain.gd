extends BTAction
## LimboAI task that selects an opponent and writes a compact command for the arena.

@export var melee_range: float = 58.0
@export var safe_melee_distance: float = 18.0
@export var ranged_safe_distance: float = 105.0
@export var ranged_preferred_distance: float = 230.0
@export var retreat_seconds: float = 0.45
@export var reengage_delay_seconds: float = 0.35
@export var melee_reengage_distance: float = 90.0
@export var ranged_range: float = 420.0
@export var jump_height_threshold: float = 105.0
@export var jump_approach_distance: float = 130.0
@export var jump_cooldown_seconds: float = 0.9


func _tick(delta: float) -> Status:
	var bot: CharacterBody2D = agent as CharacterBody2D
	if bot == null:
		return FAILURE
	var component := bot.get_node_or_null("ASComponent") as ASComponent
	if component == null:
		return FAILURE
	var arena: Node = agent
	while is_instance_valid(arena) and not arena.has_method("choose_bot_target"):
		arena = arena.get_parent()
	if not is_instance_valid(arena) or not arena.has_method("choose_bot_target"):
		return FAILURE
	var target: CharacterBody2D = arena.choose_bot_target(bot)
	if not is_instance_valid(target):
		return FAILURE
	bot.set_meta("bot_target", target)
	bot.set_meta("bot_sprint", false)
	var weapon_target: Area2D = arena.choose_bot_weapon_target(bot)
	if is_instance_valid(weapon_target):
		var weapon_distance: float = bot.global_position.distance_to(weapon_target.global_position)
		if weapon_distance > 34.0:
			var weapon_direction: float = signf(weapon_target.global_position.x - bot.global_position.x)
			var weapon_jump_cooldown: float = maxf(0.0, float(bot.get_meta("bot_jump_cooldown", 0.0)) - delta)
			var weapon_jump: bool = weapon_jump_cooldown <= 0.0 and bot.is_on_floor() and weapon_target.global_position.y < bot.global_position.y - jump_height_threshold
			if weapon_jump:
				weapon_jump_cooldown = jump_cooldown_seconds
			bot.set_meta("bot_jump_cooldown", weapon_jump_cooldown)
			bot.set_meta("bot_axis", weapon_direction)
			bot.set_meta("bot_jump", weapon_jump)
			bot.set_meta("bot_sprint", weapon_distance > 190.0 and component.get_attribute_value_by_tag(&"Stamina") > 30.0)
			bot.set_meta("bot_attack", "")
			return RUNNING
	var horizontal_distance: float = target.global_position.x - bot.global_position.x
	var vertical_distance: float = absf(target.global_position.y - bot.global_position.y)
	var equipped: String = str(bot.get_meta("equipped_weapon", "fist"))
	var retreat_left: float = maxf(0.0, float(bot.get_meta("bot_retreat", 0.0)) - delta)
	if retreat_left <= 0.0 and absf(horizontal_distance) < safe_melee_distance:
		retreat_left = retreat_seconds
		bot.set_meta("bot_next_engage", Time.get_ticks_msec() + int((retreat_seconds + reengage_delay_seconds) * 1000.0))
	bot.set_meta("bot_retreat", retreat_left)
	var next_engage: int = int(bot.get_meta("bot_next_engage", 0))
	var can_engage: bool = Time.get_ticks_msec() >= next_engage
	var direction: float = _combat_axis(horizontal_distance, equipped in ["bow", "pistol"], retreat_left > 0.0, can_engage)
	if (bot.global_position.x < 72.0 and direction < 0.0) or (bot.global_position.x > 1208.0 and direction > 0.0):
		direction = 0.0
	bot.set_meta("bot_axis", direction)
	bot.set_meta(
		"bot_sprint",
		absf(horizontal_distance) > 300.0
			and direction * horizontal_distance > 0.0
			and component.get_attribute_value_by_tag(&"Stamina") > 30.0
	)
	var jump_cooldown: float = maxf(0.0, float(bot.get_meta("bot_jump_cooldown", 0.0)) - delta)
	var jump_requested: bool = false
	if (
		jump_cooldown <= 0.0
		and bot.is_on_floor()
		and target.is_on_floor()
		and target.global_position.y < bot.global_position.y - jump_height_threshold
		and absf(horizontal_distance) <= jump_approach_distance
	):
		jump_requested = true
		jump_cooldown = jump_cooldown_seconds
	bot.set_meta("bot_jump_cooldown", jump_cooldown)
	bot.set_meta("bot_jump", jump_requested)
	if retreat_left <= 0.0 and can_engage:
		if equipped in ["bow", "pistol"]:
			if bot.global_position.distance_to(target.global_position) <= ranged_range and randf() < delta * 1.0:
				bot.set_meta("bot_attack", "arrow" if equipped == "bow" else equipped)
				bot.set_meta("bot_retreat", retreat_seconds)
				bot.set_meta("bot_next_engage", Time.get_ticks_msec() + int((retreat_seconds + reengage_delay_seconds) * 1000.0))
		elif vertical_distance < 82.0 and absf(horizontal_distance) <= melee_range and randf() < delta * 1.8:
			bot.set_meta("bot_attack", "strike" if equipped == "fist" else equipped)
			bot.set_meta("bot_retreat", retreat_seconds)
			bot.set_meta("bot_next_engage", Time.get_ticks_msec() + int((retreat_seconds + reengage_delay_seconds) * 1000.0))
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
