extends Node2D

const ANIMATION_CATALOG_PATH := "res://assets/sprites/player/animations.json"
const FIGHTERS := [
	{"name": "Player 1", "color": Color(0.65, 0.88, 1.0), "start": Vector2(340, 320), "bounds": Vector2(95, 625), "floor": 350},
	{"name": "Player 2", "color": Color(1.0, 0.67, 0.63), "start": Vector2(940, 320), "bounds": Vector2(655, 1185), "floor": 350},
	{"name": "Player 3", "color": Color(0.72, 1.0, 0.69), "start": Vector2(340, 620), "bounds": Vector2(95, 625), "floor": 650},
	{"name": "Player 4", "color": Color(1.0, 0.87, 0.58), "start": Vector2(940, 620), "bounds": Vector2(655, 1185), "floor": 650},
]
const GRAVITY := 1100.0
const WALK_SPEED := 190.0
const JUMP_SPEED := -420.0
const ATTACK_ANIMATION := "punch_jab"
const DEVICE_ID_PATH := "user://ability_system_nakama_device_id.txt"
const ARENA_LAYER_ORDER := ["sky", "far", "middle", "foreground", "platforms"]
const ARENA_PARALLAX := [Vector2.ZERO, Vector2(0.08, 0.0), Vector2(0.2, 0.0), Vector2(0.38, 0.0), Vector2.ZERO]
const ARENA_PLATFORM_DATA := {
	"forest_ruins": [[300, 500, 450], [780, 980, 395]],
	"lantern_harbor": [[100, 310, 410], [650, 870, 465]],
	"volcanic_forge": [[380, 560, 475], [720, 910, 360]],
	"hanging_garden": [[180, 420, 380], [840, 1080, 420]],
	"crystal_crypt": [[290, 500, 425], [720, 970, 355]],
}

var animation_catalog: Array[Dictionary] = []
var animation_names: Array[String] = []
var fighters: Array[Dictionary] = []
var selected_fighter := 0
var preview_animation_index := 0
var status_label: Label
var hint_label: Label
var nakama_label: Label
var message_label: Label
var match_status_label: Label
var player_hud_labels: Array[Label] = []
var arena_camera: Camera2D
var online_mode := false
var input_send_elapsed := 0.0
var result_panel: PanelContainer
var result_label: Label


func _ready() -> void:
	randomize()
	_load_animation_catalog()
	_build_arena()
	_build_fighters()
	_build_camera()
	_build_hud()
	online_mode = not DemoOnline.match_id.is_empty()
	if online_mode:
		DemoOnline.match_state_received.connect(_on_network_state)
		DemoOnline.match_notice_received.connect(_on_network_notice)
		for fighter: Dictionary in fighters:
			fighter["body"].visible = false
		if not DemoOnline.latest_state.is_empty():
			_on_network_state(DemoOnline.latest_state)
	else:
		_connect_to_nakama()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color("101723"))
	for x in range(0, 1281, 48):
		draw_line(Vector2(x, 0), Vector2(x, 720), Color(0.14, 0.19, 0.27, 0.42), 1.0)
	for y in range(0, 721, 48):
		draw_line(Vector2(0, y), Vector2(1280, y), Color(0.14, 0.19, 0.27, 0.42), 1.0)
	draw_rect(Rect2(0, 598, 1280, 122), Color("182331"), true)
	draw_rect(Rect2(0, 598, 1280, 122), Color("38506a"), false, 2.0)
	draw_rect(Rect2(0, 598, 1280, 5), Color("82c8dc"), true)


func _load_animation_catalog() -> void:
	var file := FileAccess.open(ANIMATION_CATALOG_PATH, FileAccess.READ)
	if file == null:
		push_error("Unable to open the player animation catalog.")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Array:
		push_error("The player animation catalog must contain a JSON array.")
		return
	for entry: Variant in parsed:
		if entry is Dictionary:
			animation_catalog.append(entry)
			animation_names.append(str(entry.get("name", "")))
	animation_names.sort()


func _build_arena() -> void:
	var arena_id := str(DemoOnline.latest_state.get("arenaId", "forest_ruins"))
	for layer_index in range(ARENA_LAYER_ORDER.size()):
		var layer_name: String = ARENA_LAYER_ORDER[layer_index]
		var texture := load("res://assets/arenas/%s/%s.png" % [arena_id, layer_name]) as Texture2D
		if texture == null:
			continue
		var parallax := Parallax2D.new()
		parallax.name = "ArenaLayer_%s" % layer_name
		parallax.scroll_scale = ARENA_PARALLAX[layer_index]
		parallax.repeat_size = Vector2(1280, 0)
		parallax.z_index = -20 + layer_index
		var image := Sprite2D.new()
		image.texture = texture
		image.centered = false
		parallax.add_child(image)
		add_child(parallax)
	for floor_y: int in [600]:
		var floor_body := StaticBody2D.new()
		floor_body.position = Vector2(640, floor_y + 60)
		floor_body.collision_layer = 1
		floor_body.collision_mask = 1
		var floor_shape := CollisionShape2D.new()
		var rectangle := RectangleShape2D.new()
		rectangle.size = Vector2(1280, 120)
		floor_shape.shape = rectangle
		floor_body.add_child(floor_shape)
		add_child(floor_body)
	for platform: Array in ARENA_PLATFORM_DATA.get(arena_id, []):
		var platform_body := StaticBody2D.new()
		var left := float(platform[0])
		var right := float(platform[1])
		var top := float(platform[2])
		platform_body.position = Vector2((left + right) * 0.5, top + 12.0)
		platform_body.collision_layer = 1
		platform_body.collision_mask = 1
		var platform_shape := CollisionShape2D.new()
		var platform_rectangle := RectangleShape2D.new()
		platform_rectangle.size = Vector2(right - left, 24.0)
		platform_shape.shape = platform_rectangle
		platform_body.add_child(platform_shape)
		add_child(platform_body)


func _build_fighters() -> void:
	var shared_frames := _create_sprite_frames()
	for fighter_index in range(FIGHTERS.size()):
		var data: Dictionary = FIGHTERS[fighter_index]
		var body := CharacterBody2D.new()
		body.name = "Fighter%d" % (fighter_index + 1)
		body.position = data["start"]
		body.collision_layer = 1
		body.collision_mask = 1
		body.floor_snap_length = 8.0
		add_child(body)

		var collider := CollisionShape2D.new()
		var capsule := CapsuleShape2D.new()
		capsule.radius = 12.0
		capsule.height = 44.0
		collider.shape = capsule
		body.add_child(collider)

		var sprite := AnimatedSprite2D.new()
		sprite.name = "CharacterSprite"
		sprite.sprite_frames = shared_frames
		sprite.modulate = data["color"]
		sprite.scale = Vector2(2.0, 2.0)
		sprite_animation_offset(sprite)
		body.add_child(sprite)
		sprite.animation_finished.connect(_on_animation_finished.bind(fighter_index))

		var name_label := Label.new()
		name_label.text = data["name"]
		name_label.position = Vector2(-60, -125)
		name_label.size = Vector2(120, 28)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.add_theme_font_size_override("font_size", 18)
		name_label.add_theme_color_override("font_color", data["color"])
		name_label.add_theme_color_override("font_shadow_color", Color(0.02, 0.04, 0.07, 0.9))
		name_label.add_theme_constant_override("shadow_offset_x", 2)
		name_label.add_theme_constant_override("shadow_offset_y", 2)
		body.add_child(name_label)

		var ability_component: Variant = ClassDB.instantiate("ASComponent")
		if ability_component == null:
			push_error("AbilitySystem GDExtension did not register ASComponent.")
			continue
		ability_component.name = "AbilitySystem"
		body.add_child(ability_component)
		var attribute_set: Variant = ClassDB.instantiate("ASAttributeSet")
		var stamina: Variant = ClassDB.instantiate("ASAttribute")
		stamina.attribute_name = "Stamina"
		stamina.min_value = 0.0
		stamina.max_value = 100.0
		stamina.base_value = 100.0
		attribute_set.add_attribute_definition(stamina)
		ability_component.add_attribute_set(attribute_set)
		var strike: Variant = ClassDB.instantiate("ASAbility")
		strike.ability_name = "Quick Strike"
		strike.ability_tag = StringName("Ability.Demo.QuickStrike")
		strike.cooldown_duration = 0.75
		strike.add_cost("Stamina", 12.0)
		ability_component.unlock_ability_by_resource(strike)
		var arrow: Variant = ClassDB.instantiate("ASAbility")
		arrow.ability_name = "Bow Shot"
		arrow.ability_tag = StringName("Ability.Demo.BowShot")
		arrow.cooldown_duration = 1.0
		arrow.add_cost("Stamina", 25.0)
		ability_component.unlock_ability_by_resource(arrow)
		ability_component.ability_activated.connect(_on_ability_activated.bind(fighter_index))
		ability_component.ability_failed.connect(_on_ability_failed.bind(fighter_index))

		fighters.append(
			{
				"body": body,
				"sprite": sprite,
				"name_label": name_label,
				"component": ability_component,
				"attributes": attribute_set,
				"strike": strike,
				"arrow": arrow,
				"bounds": data["bounds"],
				"floor": data["floor"],
				"is_attacking": false,
				"regen_time": 0.0,
				"last_animation": "idle",
				"is_previewing": false,
				"network_target": data["start"],
				"network_data": {},
			}
		)
		_play_animation(fighter_index, "idle")


func _build_camera() -> void:
	arena_camera = Camera2D.new()
	arena_camera.name = "ArenaCamera"
	arena_camera.zoom = Vector2(1.08, 1.08)
	arena_camera.position_smoothing_enabled = true
	arena_camera.position_smoothing_speed = 8.0
	arena_camera.limit_left = 0
	arena_camera.limit_right = 1280
	arena_camera.limit_top = 0
	arena_camera.limit_bottom = 720
	add_child(arena_camera)
	arena_camera.make_current()


func _create_sprite_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	for entry: Dictionary in animation_catalog:
		var animation_name: String = entry["name"]
		var texture := load(entry["path"]) as Texture2D
		if texture == null:
			push_warning("Unable to load animation sheet: %s" % entry["path"])
			continue
		frames.add_animation(animation_name)
		frames.set_animation_speed(animation_name, float(entry["fps"]))
		frames.set_animation_loop(animation_name, bool(entry["loop"]))
		var frame_width := int(entry["frame_width"])
		var frame_height := int(entry["frame_height"])
		for frame_index in range(int(entry["frame_count"])):
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(frame_index * frame_width, 0, frame_width, frame_height)
			frames.add_frame(animation_name, atlas)
	return frames


func sprite_animation_offset(sprite: AnimatedSprite2D) -> void:
	sprite.position.y = 22.0 - 48.0


func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "DemoHUD"
	add_child(canvas)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 16)
	panel.custom_minimum_size = Vector2(510, 90)
	canvas.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	panel.add_child(column)
	status_label = Label.new()
	status_label.text = tr("DEMO_ONLINE_TITLE")
	status_label.add_theme_font_size_override("font_size", 19)
	column.add_child(status_label)
	hint_label = Label.new()
	hint_label.add_theme_font_size_override("font_size", 14)
	column.add_child(hint_label)
	nakama_label = Label.new()
	nakama_label.text = "Nakama: connecting to demo server…"
	nakama_label.add_theme_color_override("font_color", Color("91d4c2"))
	column.add_child(nakama_label)
	message_label = Label.new()
	message_label.position = Vector2(18, 114)
	message_label.add_theme_font_size_override("font_size", 16)
	message_label.add_theme_color_override("font_color", Color("ffd27a"))
	canvas.add_child(message_label)
	match_status_label = Label.new()
	match_status_label.position = Vector2(500, 20)
	match_status_label.size = Vector2(280, 64)
	match_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	match_status_label.add_theme_font_size_override("font_size", 17)
	match_status_label.add_theme_color_override("font_color", Color("f6d88b"))
	canvas.add_child(match_status_label)
	for index in range(4):
		var fighter_panel := PanelContainer.new()
		fighter_panel.position = Vector2(18 if index in [0, 2] else 1000, 162 if index < 2 else 244)
		fighter_panel.custom_minimum_size = Vector2(260, 70)
		canvas.add_child(fighter_panel)
		var player_label := Label.new()
		player_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		player_label.add_theme_font_size_override("font_size", 15)
		fighter_panel.add_child(player_label)
		player_hud_labels.append(player_label)
	_build_result_overlay(canvas)
	_refresh_hud()


func _build_result_overlay(canvas: CanvasLayer) -> void:
	result_panel = PanelContainer.new()
	result_panel.position = Vector2(390, 245)
	result_panel.custom_minimum_size = Vector2(500, 210)
	result_panel.visible = false
	canvas.add_child(result_panel)
	var result_column := VBoxContainer.new()
	result_column.alignment = BoxContainer.ALIGNMENT_CENTER
	result_column.add_theme_constant_override("separation", 14)
	result_panel.add_child(result_column)
	result_label = Label.new()
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_label.add_theme_font_size_override("font_size", 24)
	result_column.add_child(result_label)
	var return_button := Button.new()
	return_button.text = tr("DEMO_RETURN_TO_LOBBY")
	return_button.pressed.connect(_return_to_lobby)
	result_column.add_child(return_button)


func _physics_process(delta: float) -> void:
	if online_mode:
		await _physics_process_online(delta)
		return
	for fighter_index in range(fighters.size()):
		var fighter: Dictionary = fighters[fighter_index]
		var body: CharacterBody2D = fighter["body"]
		if not body.is_on_floor():
			body.velocity.y += GRAVITY * delta
		if fighter_index == selected_fighter and not fighter["is_attacking"]:
			var direction := Input.get_axis("move_left", "move_right")
			body.velocity.x = direction * WALK_SPEED
			if direction != 0.0:
				fighter["is_previewing"] = false
				fighter["sprite"].flip_h = direction < 0.0
			if Input.is_action_just_pressed("jump") and body.is_on_floor():
				fighter["is_previewing"] = false
				body.velocity.y = JUMP_SPEED
				_play_animation(fighter_index, "jump")
			elif absf(direction) > 0.1:
				_play_animation(fighter_index, "run")
			elif body.is_on_floor() and not fighter["is_previewing"]:
				_play_animation(fighter_index, "idle")
		else:
			body.velocity.x = move_toward(body.velocity.x, 0.0, WALK_SPEED * 5.0 * delta)
		body.move_and_slide()
		var bounds: Vector2 = fighter["bounds"]
		body.position.x = clampf(body.position.x, bounds.x, bounds.y)
		if body.is_on_floor() and body.position.y > float(fighter["floor"]) - 8.0 and not fighter["is_attacking"]:
			if fighter["last_animation"] == "jump" or fighter["last_animation"] == "jump_new":
				fighter["is_previewing"] = true
				_play_animation(fighter_index, "land")
		var attributes: Variant = fighter["attributes"]
		fighter["regen_time"] = float(fighter["regen_time"]) + delta
		if float(fighter["regen_time"]) >= 1.0:
			fighter["regen_time"] = 0.0
			var current_stamina := float(attributes.get_attribute_value("Stamina"))
			if current_stamina < 100.0:
				attributes.set_attribute_base_value("Stamina", minf(100.0, current_stamina + 8.0))
	_refresh_hud()


func _physics_process_online(delta: float) -> void:
	if fighters.is_empty():
		return
	input_send_elapsed += delta
	var axis := Input.get_axis("move_left", "move_right")
	if input_send_elapsed >= 0.1:
		input_send_elapsed = 0.0
		await DemoOnline.send_input(axis, Input.is_action_just_pressed("jump"))
	for fighter: Dictionary in fighters:
		var body: CharacterBody2D = fighter["body"]
		if body.visible:
			body.position = body.position.lerp(fighter["network_target"], minf(delta * 12.0, 1.0))
			if fighter["network_data"].get("userId") == DemoOnline.session.user_id:
				arena_camera.position = arena_camera.position.lerp(body.position, minf(delta * 8.0, 1.0))
	_refresh_hud()


func _on_network_state(state: Dictionary) -> void:
	var players: Array = state.get("players", [])
	var local_user_id := str(DemoOnline.session.user_id) if DemoOnline.session != null else ""
	if state.get("phase") == "finished":
		var result_lines: PackedStringArray = [tr("DEMO_MATCH_RESULT") % _winner_name(state)]
		for player: Dictionary in players:
			result_lines.append(
				tr("DEMO_RESULT_PLAYER") % [
					player.get("username", "Player"), player.get("deaths", 0), player.get("respawns", 0)
				]
			)
		result_label.text = "\n".join(result_lines)
		result_panel.visible = true
	else:
		result_panel.visible = false
	for fighter_index in range(fighters.size()):
		var fighter: Dictionary = fighters[fighter_index]
		var body: CharacterBody2D = fighter["body"]
		body.visible = fighter_index < players.size()
		if not body.visible:
			continue
		var player: Dictionary = players[fighter_index]
		var old_position: Vector2 = fighter["network_target"]
		fighter["network_target"] = Vector2(float(player.get("x", 160.0)), 600.0 + float(player.get("y", 0.0)))
		var player_name := str(player.get("username", "Player %d" % (fighter_index + 1)))
		var team := int(player.get("team", -1))
		if team >= 0:
			var team_name := tr("DEMO_TEAM_ONE") if team == 0 else tr("DEMO_TEAM_TWO")
			fighter["name_label"].text = "%s  •  %s" % [team_name, player_name]
			fighter["name_label"].add_theme_color_override("font_color", Color("80d5ff") if team == 0 else Color("ff9b8d"))
		else:
			fighter["name_label"].text = player_name
		fighter["network_data"] = player
		if str(player.get("userId", "")) == local_user_id:
			selected_fighter = fighter_index
			var attributes: Variant = fighter["attributes"]
			attributes.set_attribute_base_value("Stamina", float(player.get("stamina", 100)))
		body.modulate = Color(0.45, 0.45, 0.45, 0.65) if player.get("eliminated", false) else Color.WHITE
		if player.get("eliminated", false):
			_play_animation(fighter_index, "death")
		elif not fighter["last_animation"].begins_with("punch") and not fighter["last_animation"].begins_with("bow"):
			if float(player.get("y", 0.0)) < -12.0:
				_play_animation(fighter_index, "jump")
			elif absf(float(player.get("x", 0.0)) - old_position.x) > 1.0:
				_play_animation(fighter_index, "run")
			else:
				_play_animation(fighter_index, "idle")
		var stat_label := player_hud_labels[fighter_index]
		stat_label.text = tr("DEMO_FIGHTER_HUD") % [player.get("username", "Player"), player.get("health", 0), player.get("stamina", 0), player.get("respawns", 0)]
		stat_label.get_parent().visible = true
	for fighter_index in range(players.size(), player_hud_labels.size()):
		player_hud_labels[fighter_index].get_parent().visible = false
	var seconds_left := int(state.get("remainingTicks", 0)) / 10
	if state.get("phase") == "countdown":
		var count := ceili(float(state.get("countdownTicks", 0)) / 10.0)
		match_status_label.text = "%s\n%02d:%02d" % [tr("DEMO_MATCH_COUNTDOWN") % count, seconds_left / 60, seconds_left % 60]
	else:
		match_status_label.text = "%02d:%02d" % [seconds_left / 60, seconds_left % 60]
	_refresh_hud()


func _winner_name(state: Dictionary) -> String:
	var winner := str(state.get("winner", ""))
	if winner == "team_0":
		return tr("DEMO_TEAM_ONE")
	if winner == "team_1":
		return tr("DEMO_TEAM_TWO")
	if winner.is_empty() or winner == "draw":
		return tr("DEMO_DRAW")
	for player: Dictionary in state.get("players", []):
		if str(player.get("userId", "")) == winner:
			return str(player.get("username", winner))
	return winner


func _return_to_lobby() -> void:
	await DemoOnline.leave_room()
	DemoOnline.latest_state = {}
	get_tree().change_scene_to_file("res://scenes/ui/online_flow.tscn")


func _on_network_notice(notice: Dictionary) -> void:
	if notice.get("kind") == "attack":
		for fighter_index in range(fighters.size()):
			var player: Dictionary = fighters[fighter_index].get("network_data", {})
			if player.get("userId") == notice.get("userId"):
				var attack_animation := "bow_draw_shoot" if notice.get("attack") == "arrow" else ATTACK_ANIMATION
				_play_animation(fighter_index, attack_animation)
				break


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if online_mode:
		if event.keycode == KEY_F:
			_activate_strike()
		elif event.keycode == KEY_E:
			_activate_arrow()
		return
	if event.keycode >= KEY_1 and event.keycode <= KEY_4:
		selected_fighter = event.keycode - KEY_1
		message_label.text = "Selected %s" % FIGHTERS[selected_fighter]["name"]
		_refresh_hud()
	elif event.keycode == KEY_F:
		_activate_strike()
	elif event.keycode == KEY_E:
		_preview_animation(1)
	elif event.keycode == KEY_Q:
		_preview_animation(-1)


func _activate_strike() -> void:
	if fighters.is_empty():
		return
	if online_mode:
		var fighter: Dictionary = fighters[selected_fighter]
		if fighter["component"].try_activate_ability_by_resource(fighter["strike"]):
			await DemoOnline.send_input(Input.get_axis("move_left", "move_right"), false, "strike")
		return
	var fighter: Dictionary = fighters[selected_fighter]
	var activated: bool = fighter["component"].try_activate_ability_by_resource(fighter["strike"])
	if not activated:
		message_label.text = "Quick Strike is on cooldown or needs more Stamina."


func _activate_arrow() -> void:
	if not online_mode or fighters.is_empty():
		return
	var fighter: Dictionary = fighters[selected_fighter]
	if fighter["component"].try_activate_ability_by_resource(fighter["arrow"]):
		await DemoOnline.send_input(Input.get_axis("move_left", "move_right"), false, "arrow")


func _preview_animation(direction: int) -> void:
	if animation_names.is_empty():
		return
	preview_animation_index = posmod(preview_animation_index + direction, animation_names.size())
	fighters[selected_fighter]["is_previewing"] = true
	_play_animation(selected_fighter, animation_names[preview_animation_index])
	message_label.text = "Animation %d/%d: %s" % [preview_animation_index + 1, animation_names.size(), animation_names[preview_animation_index]]


func _play_animation(fighter_index: int, animation_name: String) -> void:
	if fighter_index >= fighters.size():
		return
	var sprite: AnimatedSprite2D = fighters[fighter_index]["sprite"]
	if not sprite.sprite_frames.has_animation(animation_name):
		return
	if sprite.animation == animation_name and sprite.is_playing():
		return
	for entry: Dictionary in animation_catalog:
		if entry["name"] == animation_name:
			sprite.position.y = 22.0 - float(entry["frame_height"])
			break
	sprite.play(animation_name)
	fighters[fighter_index]["last_animation"] = animation_name


func _on_animation_finished(fighter_index: int) -> void:
	if fighter_index >= fighters.size():
		return
	fighters[fighter_index]["is_attacking"] = false
	fighters[fighter_index]["is_previewing"] = false
	if fighter_index == selected_fighter:
		_play_animation(fighter_index, "idle")


func _on_ability_activated(_spec: Object, fighter_index: int) -> void:
	if fighter_index >= fighters.size():
		return
	fighters[fighter_index]["is_attacking"] = true
	fighters[fighter_index]["is_previewing"] = false
	_play_animation(fighter_index, ATTACK_ANIMATION)
	message_label.text = "%s activated Quick Strike through ASComponent." % FIGHTERS[fighter_index]["name"]


func _on_ability_failed(ability_name: StringName, reason: String, fighter_index: int) -> void:
	if fighter_index == selected_fighter:
		message_label.text = "%s: %s" % [ability_name, reason]


func _refresh_hud() -> void:
	if status_label == null or hint_label == null:
		return
	var stamina_text := ""
	if selected_fighter < fighters.size():
		var current_stamina := float(fighters[selected_fighter]["attributes"].get_attribute_value("Stamina"))
		stamina_text = "  •  Stamina %.0f/100" % current_stamina
	var selected_name: String = fighters[selected_fighter]["name_label"].text if online_mode and selected_fighter < fighters.size() else FIGHTERS[selected_fighter]["name"]
	status_label.text = tr("DEMO_FIGHTER_TITLE") % [selected_name, stamina_text]
	hint_label.text = tr("DEMO_CONTROLS")


func _connect_to_nakama() -> void:
	_connect_to_nakama_async()


func _connect_to_nakama_async() -> void:
	var host := str(ProjectSettings.get_setting("nakama/host", "127.0.0.1"))
	var port := int(ProjectSettings.get_setting("nakama/port", 7350))
	var scheme := str(ProjectSettings.get_setting("nakama/scheme", "http"))
	var server_key := str(ProjectSettings.get_setting("nakama/server_key", "defaultkey"))
	var client: Variant = Nakama.create_client(server_key, host, port, scheme)
	var session: Variant = await client.authenticate_device_async(_get_device_id(), "AbilitySystem Player", true)
	if session.is_exception():
		nakama_label.text = "Nakama: offline — %s:%d" % [host, port]
		message_label.text = "Start the Nakama demo server to enable the connection status check."
		return
	nakama_label.text = "Nakama: authenticated as one player — checking server RPC…"
	var rpc_result: Variant = await client.rpc_async(session, "demo_server_status", {})
	if rpc_result.is_exception():
		nakama_label.text = "Nakama: authenticated; status RPC failed."
		return
	var payload: Variant = JSON.parse_string(rpc_result.payload)
	var service_name := "Nakama server"
	if payload is Dictionary:
		service_name = str(payload.get("service", service_name))
	nakama_label.text = "Nakama: connected • one authenticated player controls four fighters • %s" % service_name


func _get_device_id() -> String:
	if FileAccess.file_exists(DEVICE_ID_PATH):
		var existing := FileAccess.get_file_as_string(DEVICE_ID_PATH).strip_edges()
		if not existing.is_empty():
			return existing
	var device_id := "%s-%s-%s" % [OS.get_unique_id().sha256_text().substr(0, 24), Time.get_ticks_usec(), randi()]
	var file := FileAccess.open(DEVICE_ID_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(device_id)
	return device_id
