extends Node


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	if not _expect(GameManager.has_signal("match_state_received") and GameManager.has_method("authenticate"), "GameManager lost online session features"):
		return
	if not _expect(get_node_or_null("/root/OnlineFlow") == null, "OnlineFlow must not be an autoload"):
		return
	var fighter_scene := preload("res://scenes/actors/player_fighter.tscn").instantiate()
	var scene_frames: SpriteFrames = fighter_scene.get_node("CharacterSprite").sprite_frames
	if not _expect(scene_frames != null, "Character scene has no SpriteFrames"):
		return
	var catalog: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/player/animations.json"))
	if not _expect(scene_frames.get_animation_names().size() == catalog.size(), "SpriteFrames does not contain every catalog animation"):
		return
	for entry: Dictionary in catalog:
		if not _expect(scene_frames.has_animation(entry.name) and scene_frames.get_frame_count(entry.name) == int(entry.frame_count), "Missing animation or frame: %s" % entry.name):
			return
	fighter_scene.free()
	var brain := preload("res://scripts/ai/bot_fighter_brain.gd").new()
	if not _expect(brain._combat_axis(200.0, false, false) > 0.0, "Bot should approach distant opponent"):
		return
	if not _expect(brain._combat_axis(10.0, false, false) < 0.0, "Bot should retreat inside its safe melee distance"):
		return
	if not _expect(brain._combat_axis(20.0, false, false) == 0.0, "Bot should hold its melee distance"):
		return
	if not _expect(brain._combat_axis(40.0, false, false) == 0.0, "Bot should hold melee distance"):
		return
	if not _expect(brain._combat_axis(40.0, false, true) < 0.0, "Bot should retreat after attack"):
		return
	if not _expect(brain._combat_axis(-100.0, true, false) > 0.0, "Ranged bot should move away from nearby opponent"):
		return
	GameManager.configure_singleplayer(2, "forest_ruins", "Smoke")
	GlobalEvents.game_state_updated.emit({"new_state": "PLAYING", "is_paused": false})
	GlobalEvents.scene_push_requested.emit("res://scenes/world.tscn")
	await get_tree().process_frame
	await get_tree().process_frame
	var world := get_node("../GameViewportContainer/GameViewport/World")
	await get_tree().process_frame
	var floor_shape: CollisionShape2D = world.get_node("ArenaSlot/Arena_forest_ruins/Floor/CollisionShape2D")
	var floor_top := floor_shape.to_global(floor_shape.shape.get_rect().position).y
	for index in range(2):
		var fighter: Dictionary = world.fighters[index]
		var body_shape: CollisionShape2D = fighter.body.get_node("CollisionShape2D")
		var bottom := body_shape.to_global(Vector2(0, body_shape.shape.get_rect().end.y)).y
		if not _expect(absf(floor_top - bottom) < 1.0, "Fighter started above the floor"):
			return
		if not _expect(fighter.sprite.flip_h == (fighter.body.global_position.x > 640), "Fighter must face the center"):
			return
	await get_tree().create_timer(4.5).timeout
	var team_order: Array[int] = [1, 0, 1, 0]
	world._layout_hud_cards(team_order)
	var card0: Control = world.player_hud_labels[0].get_parent().get_parent().get_parent()
	var card1: Control = world.player_hud_labels[1].get_parent().get_parent().get_parent()
	var card2: Control = world.player_hud_labels[2].get_parent().get_parent().get_parent()
	var card3: Control = world.player_hud_labels[3].get_parent().get_parent().get_parent()
	if not _expect(card0.position.x > card1.position.x and card2.position.x > card3.position.x, "Cards must be grouped by team"):
		return
	if not _expect(card0.position.y < card2.position.y and card1.position.y < card3.position.y, "Team cards must not overlap"):
		return
	world.local_elapsed = 65.0
	world._physics_process_singleplayer(0.001)
	if not _expect(world.match_status_label.text == "01:05", "Timer must display elapsed time"):
		return
	world.local_elapsed = 1.5
	world._update_message_position()
	if not _expect(world.message_label.position.y >= 590.0, "Messages must be below the arena"):
		return
	var hint := world.get_node_or_null("MatchHUD/ControlsHint")
	if not _expect(hint != null, "Controls hint did not appear when the match started"):
		return
	var hint_labels: Array[Node] = hint.find_children("*", "Label", true, false)
	var hints_are_translated := not hint_labels.is_empty()
	for hint_label: Label in hint_labels:
		hints_are_translated = hints_are_translated and not hint_label.text.begins_with("GAME_HINT_")
	if not _expect(hints_are_translated, "Controls hint translation was not loaded"):
		return
	if not _expect(world.player_health_texts[0].get_parent() == world.player_health_bars[0], "Health text must be inside its progress bar"):
		return
	if not _expect(world.player_stamina_texts[0].get_parent() == world.player_stamina_bars[0], "Stamina text must be inside its progress bar"):
		return
	world._update_fighter_hud(0, "Smoke", 60, 100, 1, {}, "fist", 0)
	if not _expect(world.player_life_icons[0][0].texture == world.life_full_texture and world.player_life_icons[0][1].texture == world.life_empty_texture, "Life diamonds must show remaining lives"):
		return
	world._update_score([2, 1])
	if not _expect(world.score_label.text == "1   ⚔   2", "Score must reflect opposing deaths"):
		return
	if not _expect(world.player_inventory_slots[0].size() == 7, "HUD must show all inventory weapons"):
		return
	var bot: CharacterBody2D = world.get_node("Fighters/Fighter2")
	var bt_player: BTPlayer = bot.get_node("LimboAIBot")
	if not _expect(bt_player.get_bt_instance() != null, "LimboAI did not instantiate its behavior tree"):
		return
	if not _expect(bot.has_meta("bot_axis"), "LimboAI task did not write bot movement"):
		return
	if not _expect(bot.position.distance_to(Vector2(1060, 450)) > 10.0, "Bot remained stationary after countdown"):
		return
	if not _expect(InputMap.action_get_events("attack").any(func(event: InputEvent) -> bool: return event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT), "Left mouse attack is missing"):
		return
	if not _expect(InputMap.action_get_events("aim_right").any(func(event: InputEvent) -> bool: return event is InputEventJoypadMotion), "Gamepad aim is missing"):
		return
	if not _expect(not InputMap.has_action("attack_arrow") and not InputMap.has_action("attack_katana"), "Attacks must share one input"):
		return
	if not _expect(InputMap.action_get_events("jump").any(func(event: InputEvent) -> bool: return event is InputEventKey and event.physical_keycode == KEY_SPACE), "Space jump is missing"):
		return
	if not _expect(InputMap.action_get_events("sprint").any(func(event: InputEvent) -> bool: return event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT), "Right mouse sprint is missing"):
		return
	var attacker: Dictionary = world.fighters[0]
	var target: Dictionary = world.fighters[1]
	attacker.body.position = Vector2(500, 510)
	bot.position = Vector2(515, 510)
	target.knockdown_until = 0
	target.is_attacking = false
	bot.set_meta("equipped_weapon", "sword")
	bot.set_meta("bot_retreat", 0.0)
	bot.set_meta("bot_next_engage", 0)
	var start_bot_x := bot.position.x
	await get_tree().create_timer(0.12).timeout
	if not _expect(bot.position.x > start_bot_x + 5.0, "LimboAI bot failed to retreat during the match"):
		return
	bt_player.active = false
	bot.set_meta("bot_axis", 1.0)
	bot.set_meta("bot_attack", "")
	var bot_component: ASComponent = bot.get_node("ASComponent")
	bot_component.add_tag(&"State.Action.Attacking")
	world._physics_process_singleplayer(0.001)
	if not _expect(is_equal_approx(bot.velocity.x, bot.WALK_SPEED * 0.5), "Attacking bot should move at half speed"):
		return
	bot_component.remove_tag(&"State.Action.Attacking")
	world._physics_process_singleplayer(0.001)
	if not _expect(is_equal_approx(bot.velocity.x, bot.WALK_SPEED), "Bot speed should recover after attack"):
		return
	Input.action_press("move_right")
	attacker.knockdown_until = 0
	attacker.component.add_tag(&"State.Action.Attacking")
	world._physics_process_singleplayer(0.001)
	if not _expect(is_equal_approx(attacker.body.velocity.x, attacker.body.WALK_SPEED * 0.5), "Attacking player should move at half speed"):
		return
	Input.action_release("move_right")
	attacker.component.remove_tag(&"State.Action.Attacking")
	bot.set_meta("bot_axis", 0.0)
	if not _expect(attacker.body.has_node("Hitboxes/Fist/Delivery") and target.body.has_node("Hurtbox/CollisionShape2D"), "Character lacks hitbox or hurtbox"):
		return
	for weapon in ["Fist", "Sword", "Katana", "Pickaxe", "Axe", "Bow", "Pistol"]:
		if not _expect(attacker.body.has_node("Hitboxes/%s/Delivery" % weapon), "%s hitbox or delivery missing" % weapon):
			return
	var fist_shape: RectangleShape2D = attacker.body.get_node("Hitboxes/Fist/CollisionShape2D").shape
	if not _expect(fist_shape.size == Vector2(24, 24), "Runtime must preserve the editor hitbox"):
		return
	attacker.body.position = Vector2(400, 510)
	target.body.position = Vector2(490, 510)
	target.knockdown_until = 0
	target.component.set_attribute_base_value_by_tag(&"Health", 60.0)
	await get_tree().physics_frame
	attacker.hitboxes["fist"].trigger(0.15)
	await get_tree().create_timer(0.2).timeout
	if not _expect(is_equal_approx(target.component.get_attribute_value_by_tag(&"Health"), 60.0), "Fist hit beyond its visible range"):
		return
	target.body.position = Vector2(435, 510)
	await get_tree().physics_frame
	attacker.hitboxes["fist"].trigger(0.25)
	await get_tree().create_timer(0.2).timeout
	if not _expect(is_equal_approx(target.component.get_attribute_value_by_tag(&"Health"), 48.0), "Melee delivery did not hit the hurtbox exactly once"):
		return
	target.knockdown_until = 0
	target.component.set_attribute_base_value_by_tag(&"Health", 60.0)
	target.component.remove_effect_by_tag(&"Effect.State.Knockdown")
	var shot := preload("res://scenes/actors/attack_projectile.tscn").instantiate()
	world.add_child(shot)
	shot.global_position = attacker.body.global_position + Vector2(0, -21)
	shot.configure(0, attacker.component, world._attack_package(preload("res://resources/items/arrow.tres")), 420.0, true, Vector2.RIGHT, world)
	shot.hit.connect(world._on_delivery_hit)
	shot.trigger()
	await get_tree().create_timer(0.2).timeout
	if not _expect(target.component.get_attribute_value_by_tag(&"Health") <= 42.0, "Projectile delivery did not hit the hurtbox"):
		return
	world._on_weapon_collected(preload("res://resources/items/bow.tres"), 0)
	var scroll := InputEventMouseButton.new()
	scroll.button_index = MOUSE_BUTTON_WHEEL_UP
	scroll.pressed = true
	world._unhandled_input(scroll)
	if not _expect(world.fighters[0].equipped_item == null, "Wheel did not switch from bow to fists"):
		return
	scroll.button_index = MOUSE_BUTTON_WHEEL_DOWN
	world._unhandled_input(scroll)
	if not _expect(world.fighters[0].equipped_item.id == &"bow", "Wheel did not switch back to bow"):
		return
	world._refresh_local_hud()
	var slots: Array = world.player_inventory_slots[0]
	if not _expect(slots[3].icon.texture == preload("res://resources/items/bow.tres").icon, "Equipped bow should have its colored icon"):
		return
	if not _expect(slots[0].icon.texture == preload("res://resources/items/fist.tres").icon, "Available fists should retain their color"):
		return
	if not _expect(slots[1].icon.modulate.a < 0.5, "Unavailable weapon should be dimmed"):
		return
	world.fighters[0].knockdown_until = 0
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	world._unhandled_input(click)
	if not _expect(world.fighters[0].active_attack == "arrow", "Left mouse did not attack with equipped bow"):
		return
	var exact: Vector2 = world._bot_aim_direction(Vector2.ZERO, Vector2(100, 0), 0.5, 1.0)
	var inaccurate: Vector2 = world._bot_aim_direction(Vector2.ZERO, Vector2(100, 0), 0.0, 1.0)
	if not _expect(exact.is_equal_approx(Vector2.RIGHT), "A 50 percent roll must aim exactly"):
		return
	if not _expect(inaccurate.y > 0.0 and inaccurate.angle() <= TAU * 0.01001, "Bot error must be bounded"):
		return
	var projectile := preload("res://scenes/actors/attack_projectile.tscn").instantiate()
	world.add_child(projectile)
	projectile.position = Vector2(100, 100)
	var diagonal := Vector2(1, -1).normalized()
	projectile.configure(0, world.fighters[0].component, world._attack_package(preload("res://resources/items/arrow.tres")), 420.0, true, diagonal, world)
	projectile.trigger()
	await get_tree().create_timer(0.1).timeout
	if not _expect(projectile.position.x > 100 and projectile.position.y < 100, "Projectile did not follow the diagonal aim"):
		return
	projectile.queue_free()
	for arena_name in ["forest_ruins", "lantern_harbor", "volcanic_forge", "hanging_garden", "crystal_crypt"]:
		var arena: Node = load("res://scenes/arenas/%s.tscn" % arena_name).instantiate()
		if not _expect(arena.get_node("SkyLayer/Artwork").texture != null, "%s has no sky art" % arena_name):
			return
		if not _expect(arena.get_node("FarLayer/Artwork").texture != null, "%s has no far art" % arena_name):
			return
		if not _expect(arena.get_node("MiddleLayer/Artwork").texture != null, "%s has no middle art" % arena_name):
			return
		if not _expect(arena.get_node("Floor/CollisionShape2D").shape != null, "%s has no floor collision" % arena_name):
			return
		if not _expect(arena.get_node("Platform1/CollisionShape2D").shape != null, "%s has no platform collision" % arena_name):
			return
		arena.free()
	await get_tree().create_timer(7.0).timeout
	if not _expect(world.get_node_or_null("MatchHUD/ControlsHint") == null, "Controls hint did not disappear"):
		return
	print("Singleplayer smoke passed: controls hint, scene, Ability System, LimboAI and five collision-backed arenas")
	get_tree().quit(0)


func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error("Singleplayer smoke check failed: %s" % message)
	get_tree().quit(1)
	return false
