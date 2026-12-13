extends Node


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	assert(GameManager.has_signal("match_state_received") and GameManager.has_method("authenticate"), "GameManager lost online session features")
	assert(get_node_or_null("/root/DemoOnline") == null, "DemoOnline must not be an autoload")
	var fighter_scene := preload("res://scenes/actors/player_fighter.tscn").instantiate()
	var scene_frames: SpriteFrames = fighter_scene.get_node("CharacterSprite").sprite_frames
	assert(scene_frames != null, "Character scene has no SpriteFrames")
	var catalog: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/player/animations.json"))
	assert(scene_frames.get_animation_names().size() == catalog.size(), "SpriteFrames does not contain every catalog animation")
	for entry: Dictionary in catalog:
		assert(scene_frames.has_animation(entry.name) and scene_frames.get_frame_count(entry.name) == int(entry.frame_count), "Missing animation or frame: %s" % entry.name)
	fighter_scene.free()
	var brain := preload("res://scripts/ai/bot_fighter_brain.gd").new()
	assert(brain._combat_axis(200.0, false, false) > 0.0, "Bot should approach distant opponent")
	assert(brain._combat_axis(20.0, false, false) < 0.0, "Bot should retreat from nearby opponent")
	assert(brain._combat_axis(40.0, false, false) == 0.0, "Bot should hold melee distance")
	assert(brain._combat_axis(40.0, false, true) < 0.0, "Bot should retreat after attack")
	assert(brain._combat_axis(-100.0, true, false) > 0.0, "Ranged bot should move away from nearby opponent")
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
		assert(absf(floor_top - bottom) < 1.0, "Fighter started above the floor")
		assert(fighter.sprite.flip_h == (fighter.body.global_position.x > 640), "Fighter must face the center")
	await get_tree().create_timer(4.5).timeout
	var team_order: Array[int] = [1, 0, 1, 0]
	world._layout_hud_cards(team_order)
	var card0: Control = world.player_hud_labels[0].get_parent().get_parent()
	var card1: Control = world.player_hud_labels[1].get_parent().get_parent()
	var card2: Control = world.player_hud_labels[2].get_parent().get_parent()
	var card3: Control = world.player_hud_labels[3].get_parent().get_parent()
	assert(card0.position.x > card1.position.x and card2.position.x > card3.position.x, "Cards must be grouped by team")
	assert(card0.position.y < card2.position.y and card1.position.y < card3.position.y, "Team cards must not overlap")
	world.local_elapsed = 65.0
	world._physics_process_singleplayer(0.001)
	assert(world.match_status_label.text == "01:05", "Timer must display elapsed time")
	world.local_elapsed = 1.5
	world._update_message_position()
	assert(world.message_label.position.y >= 590.0, "Messages must be below the arena")
	var hint := world.get_node_or_null("DemoHUD/ControlsHint")
	assert(hint != null, "Controls hint did not appear when the match started")
	assert(not hint.get_node("Label").text.contains("DEMO_CONTROLS"), "Controls hint translation was not loaded")
	assert(world.player_health_texts[0].get_parent() == world.player_health_bars[0], "Health text must be inside its progress bar")
	assert(world.player_stamina_texts[0].get_parent() == world.player_stamina_bars[0], "Stamina text must be inside its progress bar")
	assert(world.player_inventory_slots[0].size() == 7, "HUD must show all inventory weapons")
	var bot: CharacterBody2D = world.get_node("Fighters/Fighter2")
	var bt_player: BTPlayer = bot.get_node("LimboAIBot")
	assert(bt_player.get_bt_instance() != null, "LimboAI did not instantiate its behavior tree")
	assert(bot.has_meta("demo_bot_axis"), "LimboAI task did not write bot movement")
	assert(bot.position.distance_to(Vector2(1060, 450)) > 10.0, "Bot remained stationary after countdown")
	assert(InputMap.action_get_events("attack").any(func(event: InputEvent) -> bool: return event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT), "Left mouse attack is missing")
	assert(InputMap.action_get_events("aim_right").any(func(event: InputEvent) -> bool: return event is InputEventJoypadMotion), "Gamepad aim is missing")
	assert(not InputMap.has_action("attack_arrow") and not InputMap.has_action("attack_katana"), "Attacks must share one input")
	assert(InputMap.action_get_events("jump").any(func(event: InputEvent) -> bool: return event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT), "Right mouse jump is missing")
	var attacker: Dictionary = world.fighters[0]
	var target: Dictionary = world.fighters[1]
	attacker.body.position = Vector2(500, 510)
	bot.position = Vector2(530, 510)
	target.knockdown_until = 0
	target.is_attacking = false
	bot.set_meta("demo_bot_retreat", 0.0)
	bot.set_meta("demo_bot_next_engage", 0)
	var start_bot_x := bot.position.x
	await get_tree().create_timer(0.12).timeout
	assert(bot.position.x > start_bot_x + 5.0, "LimboAI bot failed to retreat during the match")
	bt_player.active = false
	bot.set_meta("demo_bot_axis", 1.0)
	bot.set_meta("demo_bot_attack", "")
	target.knockdown_until = 0
	target.is_attacking = true
	world._physics_process_singleplayer(0.001)
	assert(is_equal_approx(bot.velocity.x, 95.0), "Attacking bot should move at half speed")
	target.is_attacking = false
	world._physics_process_singleplayer(0.001)
	assert(is_equal_approx(bot.velocity.x, 190.0), "Bot speed should recover after attack")
	Input.action_press("move_right")
	attacker.knockdown_until = 0
	attacker.is_attacking = true
	world._physics_process_singleplayer(0.001)
	assert(is_equal_approx(attacker.body.velocity.x, 95.0), "Attacking player should move at half speed")
	Input.action_release("move_right")
	attacker.is_attacking = false
	bot.set_meta("demo_bot_axis", 0.0)
	assert(attacker.body.has_node("Hitboxes/Fist/Delivery") and target.body.has_node("Hurtbox/CollisionShape2D"), "Character lacks hitbox or hurtbox")
	for weapon in ["Fist", "Sword", "Katana", "Pickaxe", "Axe", "Bow", "Pistol"]:
		assert(attacker.body.has_node("Hitboxes/%s/Delivery" % weapon), "%s hitbox or delivery missing" % weapon)
	var fist_shape: RectangleShape2D = attacker.body.get_node("Hitboxes/Fist/CollisionShape2D").shape
	assert(fist_shape.size == Vector2(24, 24), "Runtime must preserve the editor hitbox")
	attacker.body.position = Vector2(400, 510)
	target.body.position = Vector2(490, 510)
	target.knockdown_until = 0
	target.attributes.set_attribute_base_value("Health", 60.0)
	await get_tree().physics_frame
	attacker.hitboxes["fist"].trigger(0.15)
	await get_tree().create_timer(0.2).timeout
	assert(is_equal_approx(target.attributes.get_attribute_value("Health"), 60.0), "Fist hit beyond its visible range")
	target.body.position = Vector2(435, 510)
	await get_tree().physics_frame
	attacker.hitboxes["fist"].trigger(0.25)
	await get_tree().create_timer(0.2).timeout
	assert(is_equal_approx(target.attributes.get_attribute_value("Health"), 48.0), "Melee delivery did not hit the hurtbox exactly once")
	target.knockdown_until = 0
	target.attributes.set_attribute_base_value("Health", 60.0)
	var shot := preload("res://scenes/actors/attack_projectile.tscn").instantiate()
	world.add_child(shot)
	shot.global_position = attacker.body.global_position + Vector2(0, -21)
	shot.configure(0, attacker.component, world._attack_package(preload("res://resources/items/arrow.tres")), 420.0, true, Vector2.RIGHT, world)
	shot.hit.connect(world._on_delivery_hit)
	shot.trigger()
	await get_tree().create_timer(0.2).timeout
	assert(target.attributes.get_attribute_value("Health") <= 42.0, "Projectile delivery did not hit the hurtbox")
	world._on_weapon_collected(preload("res://resources/items/bow.tres"), 0)
	var scroll := InputEventMouseButton.new()
	scroll.button_index = MOUSE_BUTTON_WHEEL_UP
	scroll.pressed = true
	world._unhandled_input(scroll)
	assert(world.fighters[0].equipped_item == null, "Wheel did not switch from bow to fists")
	scroll.button_index = MOUSE_BUTTON_WHEEL_DOWN
	world._unhandled_input(scroll)
	assert(world.fighters[0].equipped_item.id == &"bow", "Wheel did not switch back to bow")
	world._refresh_local_hud()
	var slots: Array = world.player_inventory_slots[0]
	assert(slots[3].icon.texture == preload("res://resources/items/bow.tres").icon, "Equipped bow should have its colored icon")
	assert(slots[0].icon.texture == world.grayscale_weapon_icons["fist"], "Unequipped fists should be grayscale")
	assert(slots[1].icon.modulate.a < 0.5, "Unavailable weapon should be dimmed")
	world.fighters[0].knockdown_until = 0
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	world._unhandled_input(click)
	assert(world.fighters[0].active_attack == "arrow", "Left mouse did not attack with equipped bow")
	var exact: Vector2 = world._bot_aim_direction(Vector2.ZERO, Vector2(100, 0), 0.5, 1.0)
	var inaccurate: Vector2 = world._bot_aim_direction(Vector2.ZERO, Vector2(100, 0), 0.0, 1.0)
	assert(exact.is_equal_approx(Vector2.RIGHT), "A 50 percent roll must aim exactly")
	assert(inaccurate.y > 0.0 and inaccurate.angle() <= TAU * 0.01001, "Bot error must be bounded")
	var projectile := preload("res://scenes/actors/attack_projectile.tscn").instantiate()
	world.add_child(projectile)
	projectile.position = Vector2(100, 100)
	var diagonal := Vector2(1, -1).normalized()
	projectile.configure(0, world.fighters[0].component, world._attack_package(preload("res://resources/items/arrow.tres")), 420.0, true, diagonal, world)
	projectile.trigger()
	await get_tree().create_timer(0.1).timeout
	assert(projectile.position.x > 100 and projectile.position.y < 100, "Projectile did not follow the diagonal aim")
	projectile.queue_free()
	for arena_name in ["forest_ruins", "lantern_harbor", "volcanic_forge", "hanging_garden", "crystal_crypt"]:
		var arena: Node = load("res://scenes/arenas/%s.tscn" % arena_name).instantiate()
		assert(arena.get_node("SkyLayer/Artwork").texture != null, "%s has no sky art" % arena_name)
		assert(arena.get_node("FarLayer/Artwork").texture != null, "%s has no far art" % arena_name)
		assert(arena.get_node("MiddleLayer/Artwork").texture != null, "%s has no middle art" % arena_name)
		assert(arena.get_node("Floor/CollisionShape2D").shape != null, "%s has no floor collision" % arena_name)
		assert(arena.get_node("Platform1/CollisionShape2D").shape != null, "%s has no platform collision" % arena_name)
		arena.free()
	await get_tree().create_timer(7.0).timeout
	assert(world.get_node_or_null("DemoHUD/ControlsHint") == null, "Controls hint did not disappear")
	print("Singleplayer smoke passed: controls hint, scene, Ability System, LimboAI and five collision-backed arenas")
	get_tree().quit(0)
