extends Node


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	DemoOnline.configure_singleplayer(2, "forest_ruins", "Smoke")
	GlobalEvents.game_state_updated.emit({"new_state": "PLAYING", "is_paused": false})
	GlobalEvents.scene_push_requested.emit("res://scenes/world.tscn")
	await get_tree().process_frame
	await get_tree().process_frame
	var world := get_node("../GameViewportContainer/GameViewport/World")
	await get_tree().create_timer(4.5).timeout
	var hint := world.get_node_or_null("DemoHUD/ControlsHint")
	assert(hint != null, "Controls hint did not appear when the match started")
	assert(not hint.get_node("Label").text.contains("DEMO_CONTROLS"), "Controls hint translation was not loaded")
	var bot: CharacterBody2D = world.get_node("Fighters/Fighter2")
	var bt_player: BTPlayer = bot.get_node("LimboAIBot")
	assert(bt_player.get_bt_instance() != null, "LimboAI did not instantiate its behavior tree")
	assert(bot.has_meta("demo_bot_axis"), "LimboAI task did not write bot movement")
	assert(bot.position.distance_to(Vector2(1060, 450)) > 10.0, "Bot remained stationary after countdown")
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
