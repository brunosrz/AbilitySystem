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

var animation_catalog: Array[Dictionary] = []
var animation_names: Array[String] = []
var fighters: Array[Dictionary] = []
var selected_fighter := 0
var preview_animation_index := 0
var status_label: Label
var hint_label: Label
var nakama_label: Label
var message_label: Label


func _ready() -> void:
	randomize()
	_load_animation_catalog()
	_build_arena()
	_build_fighters()
	_build_hud()
	_connect_to_nakama()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color("101723"))
	for x in range(0, 1281, 48):
		draw_line(Vector2(x, 0), Vector2(x, 720), Color(0.14, 0.19, 0.27, 0.42), 1.0)
	for y in range(0, 721, 48):
		draw_line(Vector2(0, y), Vector2(1280, y), Color(0.14, 0.19, 0.27, 0.42), 1.0)
	draw_rect(Rect2(44, 166, 1192, 210), Color("182331"), true)
	draw_rect(Rect2(44, 166, 1192, 210), Color("38506a"), false, 2.0)
	draw_rect(Rect2(44, 468, 1192, 210), Color("182331"), true)
	draw_rect(Rect2(44, 468, 1192, 210), Color("38506a"), false, 2.0)
	draw_rect(Rect2(62, 342, 1156, 20), Color("41556a"), true)
	draw_rect(Rect2(62, 642, 1156, 20), Color("41556a"), true)
	draw_rect(Rect2(62, 342, 1156, 4), Color("82c8dc"), true)
	draw_rect(Rect2(62, 642, 1156, 4), Color("82c8dc"), true)
	draw_string(ThemeDB.fallback_font, Vector2(64, 154), "UPPER RING", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("93a8bb"))
	draw_string(ThemeDB.fallback_font, Vector2(64, 456), "LOWER RING", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("93a8bb"))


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
	for floor_y: int in [350, 650]:
		var floor_body := StaticBody2D.new()
		floor_body.position = Vector2(640, floor_y + 10)
		floor_body.collision_layer = 1
		floor_body.collision_mask = 1
		var floor_shape := CollisionShape2D.new()
		var rectangle := RectangleShape2D.new()
		rectangle.size = Vector2(1156, 20)
		floor_shape.shape = rectangle
		floor_body.add_child(floor_shape)
		add_child(floor_body)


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
		strike.add_cost("Stamina", 4.0)
		ability_component.unlock_ability_by_resource(strike)
		ability_component.ability_activated.connect(_on_ability_activated.bind(fighter_index))
		ability_component.ability_failed.connect(_on_ability_failed.bind(fighter_index))

		fighters.append(
			{
				"body": body,
				"sprite": sprite,
				"component": ability_component,
				"attributes": attribute_set,
				"strike": strike,
				"bounds": data["bounds"],
				"floor": data["floor"],
				"is_attacking": false,
				"regen_time": 0.0,
				"last_animation": "idle",
				"is_previewing": false,
			}
		)
		_play_animation(fighter_index, "idle")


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
	status_label.text = "Ability System / Nakama — four fighters, one player"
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
	_refresh_hud()


func _physics_process(delta: float) -> void:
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


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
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
	var fighter: Dictionary = fighters[selected_fighter]
	var activated: bool = fighter["component"].try_activate_ability_by_resource(fighter["strike"])
	if not activated:
		message_label.text = "Quick Strike is on cooldown or needs more Stamina."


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
	status_label.text = "ABILITY SYSTEM   /   NAKAMA   •   %s%s" % [FIGHTERS[selected_fighter]["name"], stamina_text]
	hint_label.text = "1–4 select   A/D move   Space jump   F quick strike   Q/E preview all %d animations" % animation_names.size()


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
