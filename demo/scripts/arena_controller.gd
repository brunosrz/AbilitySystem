extends Node2D

const ANIMATION_CATALOG_PATH := "res://assets/sprites/player/animations.json"
const FIGHTERS := [
	{"name": "Player 1", "color": Color("48c9ff"), "start": Vector2(160, 450), "bounds": Vector2(48, 1232), "floor": 485},
	{"name": "Player 2", "color": Color("ff6262"), "start": Vector2(1120, 450), "bounds": Vector2(48, 1232), "floor": 485},
	{"name": "Player 3", "color": Color("82e65c"), "start": Vector2(340, 450), "bounds": Vector2(48, 1232), "floor": 485},
	{"name": "Player 4", "color": Color("ffc947"), "start": Vector2(940, 450), "bounds": Vector2(48, 1232), "floor": 485},
]
const GRAVITY := 1320.0
const MAX_HEALTH := 60.0
const WALK_SPEED := 228.0
const JUMP_SPEED := -870.0
const ATTACK_ANIMATION := "punch_jab"
const DEVICE_ID_PATH := "user://ability_system_nakama_device_id.txt"
const ARENA_PLATFORM_DATA := {
	"forest_ruins": [[95, 545, 300], [735, 1185, 315]],
	"lantern_harbor": [[0, 600, 320], [680, 1280, 320]],
	"volcanic_forge": [[120, 570, 330], [710, 1160, 330]],
	"hanging_garden": [[100, 570, 280], [710, 1180, 315]],
	"crystal_crypt": [[120, 570, 310], [710, 1160, 295]],
}
const PLAYER_SCENE := preload("res://scenes/actors/player_fighter.tscn")
const PLAYER_CONTAINER := preload("res://resources/ability_system/player_fighter.tres")
const PICKUP_SCENE := preload("res://scenes/actors/weapon_pickup.tscn")
const ATTACK_PROJECTILE_SCENE := preload("res://scenes/actors/attack_projectile.tscn")
const BOT_BEHAVIOR := preload("res://resources/ability_system/bot_fighter.tres")
const ARENA_SCENES := {
	"forest_ruins": preload("res://scenes/arenas/forest_ruins.tscn"),
	"lantern_harbor": preload("res://scenes/arenas/lantern_harbor.tscn"),
	"volcanic_forge": preload("res://scenes/arenas/volcanic_forge.tscn"),
	"hanging_garden": preload("res://scenes/arenas/hanging_garden.tscn"),
	"crystal_crypt": preload("res://scenes/arenas/crystal_crypt.tscn"),
}

var animation_catalog: Array[Dictionary] = []
var animation_names: Array[String] = []
var animation_abilities: Dictionary = {}
var fighters: Array[Dictionary] = []
var selected_fighter := 0
var preview_animation_index := 0
var message_label: Label
var score_label: Label
var player_life_icons: Array = []
var life_full_texture: AtlasTexture
var life_empty_texture: AtlasTexture
var slot_normal_style: StyleBoxTexture
var slot_selected_style: StyleBoxTexture
var hud_panel_style: StyleBoxTexture
var hud_track_style: StyleBoxTexture
var hud_health_style: StyleBoxTexture
var hud_stamina_style: StyleBoxTexture
const HUD_ATLAS := preload("res://assets/ui/medieval/source/controles_hud.png")
const COMPLEMENTS_ATLAS := preload("res://assets/ui/medieval/source/complementos_interface.png")
var match_status_label: Label
var player_hud_labels: Array[Label] = []
var player_health_bars: Array[ProgressBar] = []
var player_stamina_bars: Array[ProgressBar] = []
var player_health_texts: Array[Label] = []
var player_stamina_texts: Array[Label] = []
var player_inventory_slots: Array[Array] = []
var grayscale_weapon_icons: Dictionary = {}
var arena_camera: Camera2D
var online_mode := false
var input_send_elapsed := 0.0
var online_jump_pending := false
var online_dash_pending := false
var result_panel: PanelContainer
var result_label: Label
var local_mode := false
var local_elapsed := 0.0
var local_countdown := 3.0
var local_match_started := false
var next_drop_at := 7.0
var match_finished := false
var controls_hint_shown := false
var aim_uses_gamepad := false
var gamepad_aim := Vector2.RIGHT
var network_projectiles: Dictionary = {}
var fist_item: FighterItemDefinition
var drop_items: Array[FighterItemDefinition] = []


func _ready() -> void:
	randomize()
	online_mode = not GameManager.match_id.is_empty()
	local_mode = GameManager.local_mode
	if not _load_item_catalog():
		return
	_load_animation_catalog()
	_build_arena()
	_build_fighters()
	_build_camera()
	_build_hud()
	get_viewport().size_changed.connect(_reposition_hud_cards)
	if online_mode:
		GameManager.match_state_received.connect(_on_network_state)
		GameManager.match_notice_received.connect(_on_network_notice)
		for fighter: Dictionary in fighters:
			fighter["body"].visible = false
		if not GameManager.latest_state.is_empty():
			_on_network_state(GameManager.latest_state)
	elif local_mode:
		_start_local_match()
	else:
		_connect_to_nakama()
	queue_redraw()


func _load_item_catalog() -> bool:
	var inventory_items: Array = PLAYER_CONTAINER.get_custom_field(&"inventory", [])
	if inventory_items.is_empty():
		push_error("Player ASContainer must provide an inventory array field.")
		return false
	for item: FighterItemDefinition in inventory_items:
		if item == null:
			push_error("Player ASContainer inventory contains an invalid item resource.")
			return false
		if item.id == &"fist":
			fist_item = item
		else:
			drop_items.append(item)
	if fist_item == null:
		push_error("Player ASContainer inventory must include the fist item.")
		return false
	return true


func _draw() -> void:
	pass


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
			var animation_name := str(entry.get("name", ""))
			var ability_path := "res://resources/abilities/animations/%s.tres" % animation_name
			var ability := load(ability_path)
			if ability == null:
				push_error("Missing animation ability: " + ability_path)
				continue
			animation_names.append(animation_name)
			animation_abilities[animation_name] = ability
	animation_names.sort()


func _build_arena() -> void:
	var arena_id := str(GameManager.local_arena_id if local_mode else GameManager.latest_state.get("arenaId", "forest_ruins"))
	if not ARENA_SCENES.has(arena_id):
		arena_id = "forest_ruins"
	var arena_slot := get_node_or_null("ArenaSlot") as Node2D
	if arena_slot == null:
		arena_slot = Node2D.new()
		arena_slot.name = "ArenaSlot"
		add_child(arena_slot)
	var scene: PackedScene = ARENA_SCENES[arena_id]
	var arena: Node2D = arena_slot.get_child(0) as Node2D if arena_slot.get_child_count() > 0 else null
	if arena != null and arena.scene_file_path == scene.resource_path:
		return
	if arena != null:
		arena_slot.remove_child(arena)
		arena.queue_free()
	arena = scene.instantiate() as Node2D
	arena.name = "Arena_%s" % arena_id
	arena_slot.add_child(arena)


func _build_fighters() -> void:
	var fighter_container := get_node_or_null("Fighters") as Node2D
	if fighter_container == null:
		fighter_container = Node2D.new()
		fighter_container.name = "Fighters"
		add_child(fighter_container)
	var fighter_limit := GameManager.local_capacity if local_mode else FIGHTERS.size()
	for fighter_index in range(fighter_limit, FIGHTERS.size()):
		var inactive_body := fighter_container.get_node_or_null("Fighter%d" % (fighter_index + 1)) as PlayerFighter
		if inactive_body == null:
			continue
		inactive_body.visible = false
		var inactive_collision := inactive_body.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if inactive_collision != null:
			inactive_collision.set_deferred("disabled", true)
	for fighter_index in range(fighter_limit):
		var data: Dictionary = FIGHTERS[fighter_index]
		var body := fighter_container.get_node_or_null("Fighter%d" % (fighter_index + 1)) as PlayerFighter
		if body == null:
			body = PLAYER_SCENE.instantiate() as PlayerFighter
			body.name = "Fighter%d" % (fighter_index + 1)
			fighter_container.add_child(body)
		body.name = "Fighter%d" % (fighter_index + 1)
		if body.position == Vector2.ZERO:
			body.position = data["start"]
		var display_name := str(data["name"])
		if local_mode:
			display_name = GameManager.local_player_name if fighter_index == 0 else "Bot %d" % fighter_index
		body.configure_fighter(
			fighter_index,
			display_name,
			data["color"],
			local_mode,
			animation_names,
			animation_abilities,
			animation_catalog
		)
		var sprite := body.sprite
		var name_label: Label = body.nameplate
		var ability_component: ASComponent = body.ability_component
		var strike: ASAbility = body.strike_ability
		var arrow: ASAbility = body.arrow_ability
		var katana: ASAbility = body.katana_ability
		body.ability_activated.connect(_on_ability_activated.bind(fighter_index))
		body.ability_ended.connect(_on_ability_ended.bind(fighter_index))
		body.ability_failed.connect(_on_ability_failed.bind(fighter_index))
		var initial_inventory: Dictionary = body.get_meta("inventory", {})
		if local_mode and fighter_index > 0:
			var bt_player := BTPlayer.new()
			bt_player.name = "LimboAIBot"
			bt_player.behavior_tree = BOT_BEHAVIOR.duplicate(true)
			bt_player.agent_node = NodePath("..")
			bt_player.set_scene_root_hint(self)
			bt_player.active = fighter_index < GameManager.local_capacity
			body.add_child(bt_player)

		fighters.append(
			{
				"body": body,
				"sprite": sprite,
				"name_label": name_label,
				"component": ability_component,
				"strike": strike,
				"arrow": arrow,
				"katana": katana,
				"team": (0 if fighter_index % 2 == 0 else 1) if local_mode and GameManager.local_capacity == 4 else -1,
				"inventory": initial_inventory.duplicate(),
				"items": body.item_catalog.duplicate(),
				"item_abilities": {},
				"equipped_item": null,
				"health": ability_component.get_attribute_value_by_tag(&"Health"),
				"deaths": roundi(ability_component.get_attribute_value_by_tag(&"Deaths")),
				"respawns": roundi(ability_component.get_attribute_value_by_tag(&"Lives")),
				"eliminated": false,
				"bounds": data["bounds"],
				"floor": data["floor"],
				"is_attacking": false,
				"active_attack": "",
				"attack_delivered": false,
				"pending_attack_animation": "",
				"combo_index": 0,
				"hitboxes": {},
				"regen_time": 0.0,
				"last_animation": "idle",
				"is_previewing": false,
				"network_target": data["start"],
				"network_data": {},
			}
		)
		_create_melee_deliveries(fighter_index)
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


func _start_local_match() -> void:
	local_elapsed = 0.0
	local_countdown = 3.0
	local_match_started = false
	match_finished = false
	var fighter_count := GameManager.local_capacity
	var randomized_teams: Array[int] = [0, 0, 1, 1]
	randomized_teams.shuffle()
	var team_positions := {0: 0, 1: 0}
	for index in range(fighters.size()):
		var fighter: Dictionary = fighters[index]
		var body: PlayerFighter = fighter.body
		body.visible = index < fighter_count
		var collision := body.get_node("CollisionShape2D") as CollisionShape2D
		collision.set_deferred("disabled", index >= fighter_count)
		if index >= fighter_count:
			continue
		var team := randomized_teams[index] if fighter_count == 4 else index
		fighter.team = team if fighter_count == 4 else -1
		var team_slot := int(team_positions.get(team, 0))
		team_positions[team] = team_slot + 1
		if fighter_count == 4:
			body.position = Vector2(250.0 + team_slot * 120.0, 450.0) if team == 0 else Vector2(910.0 + team_slot * 120.0, 450.0)
		else:
			var free_for_all_spawns: Array[Vector2] = [Vector2(220, 450), Vector2(1060, 450), Vector2(420, 450), Vector2(860, 450)]
			body.position = free_for_all_spawns[index]
		_place_fighter_on_floor(body)
		fighter.sprite.flip_h = body.global_position.x > to_global(Vector2(640.0, 0)).x
		fighter.network_target = body.position
		fighter.name_label.text = GameManager.local_player_name if index == 0 else "Bot %d" % index
		fighter.name_label.add_theme_color_override(
			"font_color", Color("174c78") if team == 0 else Color("8d211d")
		)
		if index > 0:
			body.set_meta("inventory", fighter.inventory)
	match_status_label.text = tr("GAME_MATCH_COUNTDOWN") % 3
	message_label.text = tr("GAME_LOCAL_DROP_HINT")
	selected_fighter = 0
	_refresh_local_hud()


func _place_fighter_on_floor(body: CharacterBody2D) -> void:
	var floor_collision := get_node_or_null("ArenaSlot/%s/Floor/CollisionShape2D" % get_node("ArenaSlot").get_child(0).name) as CollisionShape2D
	var body_collision := body.get_node("CollisionShape2D") as CollisionShape2D
	if floor_collision == null or floor_collision.shape == null or body_collision.shape == null:
		push_warning("Cannot place fighter: missing floor or character collision shape")
		return
	var floor_top := floor_collision.to_global(floor_collision.shape.get_rect().position).y
	var body_rect := body_collision.shape.get_rect()
	var body_bottom := body_collision.to_global(Vector2(0.0, body_rect.end.y)).y - body.global_position.y
	body.global_position.y = floor_top - body_bottom - 0.5
	body.velocity = Vector2.ZERO


func choose_bot_target(bot: CharacterBody2D) -> CharacterBody2D:
	var bot_index := int(bot.get_meta("fighter_index", -1))
	if bot_index < 0 or bot_index >= fighters.size():
		return null
	var bot_data: Dictionary = fighters[bot_index]
	var closest: CharacterBody2D
	var closest_distance := INF
	for index in range(mini(GameManager.local_capacity, fighters.size())):
		if index == bot_index:
			continue
		var candidate: Dictionary = fighters[index]
		if candidate.eliminated or (GameManager.local_capacity == 4 and candidate.team == bot_data.team):
			continue
		var candidate_body: CharacterBody2D = candidate.body
		var distance := bot.global_position.distance_to(candidate_body.global_position)
		if distance < closest_distance:
			closest = candidate_body
			closest_distance = distance
	return closest


func choose_bot_weapon_target(bot: CharacterBody2D) -> Area2D:
	if str(bot.get_meta("equipped_weapon", "fist")) != "fist":
		return null
	var inventory: Dictionary = bot.get_meta("inventory", {})
	var closest: Area2D
	var closest_distance := 560.0
	for child: Node in get_children():
		if not child is Area2D:
			continue
		var pickup := child as Area2D
		var item: FighterItemDefinition = pickup.get("item") as FighterItemDefinition
		if item == null or bool(inventory.get(str(item.id), false)):
			continue
		var distance := bot.global_position.distance_to(pickup.global_position)
		if distance < closest_distance:
			closest = pickup
			closest_distance = distance
	return closest


func find_drop_height(world_x: float, _from_y: float) -> float:
	var arena_id := str(GameManager.local_arena_id if local_mode else GameManager.latest_state.get("arenaId", "forest_ruins"))
	var landing_height := 485.0
	for platform: Array in ARENA_PLATFORM_DATA.get(arena_id, []):
		if world_x >= float(platform[0]) and world_x <= float(platform[1]):
			var platform_top := float(platform[2])
			if platform_top < landing_height:
				landing_height = platform_top
	return landing_height - 28.0


func _build_hud() -> void:
	life_full_texture = _hud_atlas_texture(Rect2(730, 90, 116, 120))
	life_empty_texture = _hud_atlas_texture(Rect2(875, 90, 122, 120))
	slot_normal_style = _hud_slot_style(false)
	slot_selected_style = _hud_slot_style(true)
	hud_panel_style = _hud_style(preload("res://assets/ui/medieval/source/paineis_botoes.png"), Rect2(30, 50, 434, 238), 20)
	hud_track_style = _hud_style(HUD_ATLAS, Rect2(30, 468, 500, 58), 0)
	hud_health_style = _hud_style(HUD_ATLAS, Rect2(575, 473, 430, 48), 0)
	hud_stamina_style = _hud_style(HUD_ATLAS, Rect2(1053, 473, 440, 48), 0)
	for item: FighterItemDefinition in [fist_item] + drop_items:
		var icon_name := "fist.png" if str(item.id) == "fist" else item.icon.resource_path.get_file()
		var icon_path := "res://assets/weapons/grayscale/" + icon_name
		grayscale_weapon_icons[str(item.id)] = load(icon_path)
	var canvas := CanvasLayer.new()
	canvas.name = "MatchHUD"
	add_child(canvas)
	message_label = Label.new()
	message_label.position = Vector2(40, 660)
	message_label.size = Vector2(1200, 36)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER





	canvas.add_child(message_label)
	var timer_plate := PanelContainer.new()
	timer_plate.name = "TimerPlate"
	timer_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timer_plate.custom_minimum_size = Vector2(180, 48)
	timer_plate.add_theme_stylebox_override("panel", _hud_style(preload("res://assets/ui/medieval/source/paineis_botoes.png"), Rect2(1136, 112, 376, 122), 8))

	canvas.add_child(timer_plate)
	timer_plate.size = timer_plate.get_combined_minimum_size()
	timer_plate.position = Vector2((get_viewport_rect().size.x - timer_plate.size.x) * 0.5, 10)
	match_status_label = Label.new()
	match_status_label.name = "MatchStatus"
	match_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	match_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	match_status_label.add_theme_color_override("font_color", Color("fff7e6"))





	var timer_column := VBoxContainer.new()
	timer_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timer_plate.add_child(timer_column)
	timer_column.add_child(match_status_label)
	score_label = Label.new()
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.add_theme_color_override("font_color", Color("fff7e6"))
	score_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timer_column.add_child(score_label)
	for index in range(4):
		var fighter_panel := PanelContainer.new()
		fighter_panel.custom_minimum_size = Vector2(300, 146)
		fighter_panel.add_theme_stylebox_override("panel", hud_panel_style)
		fighter_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fighter_panel.set_meta("hud_side", index % 2)
		fighter_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

		canvas.add_child(fighter_panel)
		var stats_column := VBoxContainer.new()

		stats_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fighter_panel.add_child(stats_column)
		var player_label := Label.new()





		player_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var name_row := HBoxContainer.new()
		name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stats_column.add_child(name_row)
		player_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_row.add_child(player_label)
		player_hud_labels.append(player_label)
		var diamonds: Array = []
		for life_index in range(3):
			var diamond := TextureRect.new()
			diamond.custom_minimum_size = Vector2(16, 16)
			diamond.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			diamond.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			diamond.mouse_filter = Control.MOUSE_FILTER_IGNORE
			name_row.add_child(diamond)
			diamonds.append(diamond)
		player_life_icons.append(diamonds)
		var health_bar := ProgressBar.new()
		health_bar.add_theme_stylebox_override("background", hud_track_style)
		health_bar.add_theme_stylebox_override("fill", hud_health_style)
		health_bar.min_value = 0.0
		health_bar.max_value = MAX_HEALTH
		health_bar.show_percentage = false
		health_bar.custom_minimum_size.y = 19

		stats_column.add_child(health_bar)
		player_health_bars.append(health_bar)
		player_health_texts.append(_bar_text(health_bar))
		var stamina_bar := ProgressBar.new()
		stamina_bar.add_theme_stylebox_override("background", hud_track_style)
		stamina_bar.add_theme_stylebox_override("fill", hud_stamina_style)
		stamina_bar.min_value = 0.0
		stamina_bar.max_value = 100.0
		stamina_bar.show_percentage = false
		stamina_bar.custom_minimum_size.y = 19

		stats_column.add_child(stamina_bar)
		player_stamina_bars.append(stamina_bar)
		player_stamina_texts.append(_bar_text(stamina_bar))
		var inventory_row := HBoxContainer.new()

		stats_column.add_child(inventory_row)
		var slots: Array = []
		for item: FighterItemDefinition in [fist_item] + drop_items:
			var frame := PanelContainer.new()
			frame.custom_minimum_size = Vector2(33, 33)
			frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			frame.mouse_filter = Control.MOUSE_FILTER_IGNORE

			frame.tooltip_text = item.display_name
			inventory_row.add_child(frame)
			var icon := TextureRect.new()
			icon.custom_minimum_size = Vector2(24, 24)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			frame.add_child(icon)
			slots.append({"frame": frame, "icon": icon})
		player_inventory_slots.append(slots)
	_build_result_overlay(canvas)
	_reposition_hud_cards.call_deferred()


func _hud_atlas_texture(region: Rect2) -> AtlasTexture:
	var result := AtlasTexture.new()
	result.atlas = HUD_ATLAS
	result.region = region
	result.filter_clip = true
	return result


func _hud_style(texture: Texture2D, region: Rect2, padding: int) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.region_rect = region
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, padding)
	return style


func _hud_slot_style(selected: bool) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = COMPLEMENTS_ATLAS
	style.region_rect = Rect2(920, 290, 250, 254) if selected else Rect2(620, 290, 250, 254)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, 0)
		style.set_content_margin(side, 5)
	return style


func _bar_text(bar: ProgressBar) -> Label:
	var label := Label.new()
	label.name = "ValueText"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 2)




	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return label


func _update_fighter_hud(index: int, name_text: String, health: float, stamina: float, respawns: int, inventory: Dictionary, equipped_id: String, team: int) -> void:
	player_hud_labels[index].add_theme_color_override("font_color", Color("174c78") if team == 0 else Color("8d211d"))
	player_hud_labels[index].text = name_text
	for life_index in range(3):
		player_life_icons[index][life_index].texture = life_full_texture if life_index < clampi(respawns, 0, 3) else life_empty_texture
	player_hud_labels[index].get_parent().get_parent().get_parent().visible = true
	player_health_bars[index].value = health
	player_stamina_bars[index].value = stamina
	player_health_texts[index].text = "♥ %d / %d" % [roundi(health), roundi(MAX_HEALTH)]
	player_stamina_texts[index].text = "✦ %d / 100" % roundi(stamina)
	var items: Array = [fist_item] + drop_items
	for item_index in range(items.size()):
		var item: FighterItemDefinition = items[item_index]
		var item_id := str(item.id)
		var selected := item_id == equipped_id
		var owned: bool = item_id == "fist" or bool(inventory.get(item_id, false))
		var slot: Dictionary = player_inventory_slots[index][item_index]
		var icon: TextureRect = slot.icon
		icon.texture = item.icon if owned else grayscale_weapon_icons.get(item_id, item.icon)
		var frame: PanelContainer = slot.frame
		frame.add_theme_stylebox_override("panel", slot_selected_style if selected else slot_normal_style)
		icon.modulate = Color.WHITE if owned else Color(1, 1, 1, 0.35)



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
	result_label.add_theme_font_size_override("font_size", 28)
	result_label.add_theme_color_override("font_color", Color("302016"))
	result_column.add_child(result_label)
	var return_button := Button.new()
	return_button.text = tr("GAME_RETURN_TO_LOBBY")

	return_button.pressed.connect(_return_to_lobby)
	result_column.add_child(return_button)


func _update_message_position() -> void:
	if message_label == null:
		return
	var viewport_size := get_viewport_rect().size
	message_label.position.x = 32.0
	message_label.size.x = maxf(0.0, viewport_size.x - 64.0)
	var arena_slot := get_node_or_null("ArenaSlot")
	if arena_slot == null or arena_slot.get_child_count() == 0:
		return
	var floor_shape := arena_slot.get_child(0).get_node_or_null("Floor/CollisionShape2D") as CollisionShape2D
	if floor_shape == null or floor_shape.shape == null:
		return
	var floor_bottom := floor_shape.to_global(Vector2(0.0, floor_shape.shape.get_rect().end.y))
	var screen_bottom: Vector2 = get_viewport().get_canvas_transform() * floor_bottom
	var last_visible_y := maxf(8.0, viewport_size.y - message_label.size.y - 8.0)
	message_label.position.y = clampf(screen_bottom.y + 8.0, 8.0, last_visible_y)


func _update_score(deaths_by_team: Array, individual_deaths: Array = []) -> void:
	if not is_instance_valid(score_label):
		return
	if not individual_deaths.is_empty():
		var values := PackedStringArray()
		for count in individual_deaths:
			values.append(str(int(count)))
		score_label.text = "  •  ".join(values)
	else:
		score_label.text = "%d   ⚔   %d" % [int(deaths_by_team[1]), int(deaths_by_team[0])]


func _layout_hud_cards(teams: Array[int]) -> void:
	for index in range(teams.size()):
		var card := player_hud_labels[index].get_parent().get_parent().get_parent() as Control
		card.set_meta("hud_side", teams[index] if teams[index] in [0, 1] else index % 2)
	_reposition_hud_cards()


func _reposition_hud_cards() -> void:
	var slots := [0, 0]
	var viewport_width := get_viewport_rect().size.x
	if is_instance_valid(match_status_label):
		var timer_plate := match_status_label.get_parent().get_parent() as Control
		timer_plate.position.x = (viewport_width - timer_plate.size.x) * 0.5
	for label: Label in player_hud_labels:
		var card := label.get_parent().get_parent().get_parent() as Control
		var side := int(card.get_meta("hud_side", 0))
		card.size = card.get_combined_minimum_size().max(Vector2(300, 146))
		card.position = Vector2(
			18 if side == 0 else viewport_width - card.size.x - 18,
			12 + slots[side] * (card.size.y + 8)
		)
		slots[side] += 1


func _physics_process(delta: float) -> void:
	_update_message_position()
	if online_mode:
		if Input.is_action_just_pressed("dash"):
			online_dash_pending = true
		await _physics_process_online(delta)
		return
	if Input.is_action_just_pressed("dash"):
		_activate_fighter_dash(selected_fighter)
	if local_mode:
		_physics_process_singleplayer(delta)
		return
	for fighter_index in range(fighters.size()):
		var fighter: Dictionary = fighters[fighter_index]
		var body: PlayerFighter = fighter["body"]
		var is_attacking := _fighter_is_attacking(fighter)
		var direction: float = Input.get_axis("move_left", "move_right") if fighter_index == selected_fighter and not is_attacking else 0.0
		var jump_requested: bool = fighter_index == selected_fighter and not is_attacking and Input.is_action_just_pressed("jump")
		var sprint_requested: bool = fighter_index == selected_fighter and not is_attacking and absf(direction) > 0.01 and Input.is_action_pressed("sprint")
		var bounds: Vector2 = fighter["bounds"]
		if direction != 0.0:
			fighter["is_previewing"] = false
			body.sprite.flip_h = direction < 0.0
		var sprinting := body.update_stamina(delta, sprint_requested)
		if jump_requested:
			body.activate_jump_ability()
		body.update_motion(delta, direction, false, is_attacking, fighter["is_previewing"], sprinting, fighter["equipped_item"], bounds.x, bounds.y, animation_catalog)


func _physics_process_singleplayer(delta: float) -> void:
	if match_finished:
		return
	if not local_match_started:
		local_countdown = maxf(0.0, local_countdown - delta)
		match_status_label.text = tr("GAME_MATCH_COUNTDOWN") % ceili(local_countdown)
		if local_countdown <= 0.0:
			local_match_started = true
			message_label.text = tr("GAME_LOCAL_DROP_HINT")
			_show_controls_hint()
		return
	local_elapsed += delta
	if local_elapsed >= 600.0:
		_finish_singleplayer_match()
		return
	if local_elapsed >= next_drop_at:
		_spawn_weapon_drop()
		next_drop_at += randf_range(12.0, 18.0)
	for fighter_index in range(GameManager.local_capacity):
		var fighter: Dictionary = fighters[fighter_index]
		if fighter.eliminated:
			continue
		var body: PlayerFighter = fighter.body
		fighter.health = maxf(0.0, body.ability_component.get_attribute_value_by_tag(&"Health"))
		fighter.deaths = roundi(body.ability_component.get_attribute_value_by_tag(&"Deaths"))
		fighter.respawns = roundi(body.ability_component.get_attribute_value_by_tag(&"Lives"))
		if fighter.health <= 0.0:
			_register_local_death(fighter)
			continue
		if body.ability_component.has_tag(&"State.Status.KnockedDown"):
			body.update_knockdown_motion(delta, 48.0, 1232.0)
			continue
		var axis := 0.0
		var jump := false
		var crouching := false
		var sprint_requested := false
		if fighter_index == 0:
			axis = Input.get_axis("move_left", "move_right")
			jump = Input.is_action_just_pressed("jump")
			crouching = Input.is_action_pressed("move_down") and body.is_on_floor()
			sprint_requested = not _fighter_is_attacking(fighter) and absf(axis) > 0.01 and Input.is_action_pressed("sprint")
			if axis != 0.0:
				fighter.is_previewing = false
				if not _fighter_is_attacking(fighter) and fighter.equipped_item == null:
					fighter.sprite.flip_h = axis < 0.0
		else:
			axis = float(body.get_meta("bot_axis", 0.0))
			if absf(axis) > 0.01 and not _fighter_is_attacking(fighter):
				fighter.sprite.flip_h = axis < 0.0
			jump = bool(body.get_meta("bot_jump", false))
			body.set_meta("bot_jump", false)
			var bot_attack := str(body.get_meta("bot_attack", ""))
			if not bot_attack.is_empty():
				body.set_meta("bot_attack", "")
				_activate_fighter_attack(fighter_index, bot_attack)
			sprint_requested = bool(body.get_meta("bot_sprint", false)) and not _fighter_is_attacking(fighter) and absf(axis) > 0.01
		if fighter_index == selected_fighter and fighter.equipped_item != null and not _fighter_is_attacking(fighter) and not body.is_dashing():
			var aim_direction := _aim_direction(fighter_index)
			if absf(aim_direction.x) > 0.01:
				fighter.sprite.flip_h = aim_direction.x < 0.0
		var sprinting := body.update_stamina(delta, sprint_requested)
		if jump:
			body.activate_jump_ability()
		body.update_motion(delta, axis, crouching, _fighter_is_attacking(fighter), fighter.is_previewing, sprinting, fighter.equipped_item, 48.0, 1232.0, animation_catalog)
	_update_local_camera(delta)
	var elapsed_seconds := int(maxf(0.0, local_elapsed))
	match_status_label.text = "%02d:%02d" % [floori(float(elapsed_seconds) / 60.0), elapsed_seconds % 60]
	_refresh_local_hud()
	_check_local_victory()


func _update_local_camera(delta: float) -> void:
	var min_x := INF
	var max_x := -INF
	var min_y := INF
	var max_y := -INF
	for index in range(GameManager.local_capacity):
		var fighter: Dictionary = fighters[index]
		if fighter.eliminated:
			continue
		var fighter_position: Vector2 = fighter.body.global_position
		min_x = minf(min_x, fighter_position.x)
		max_x = maxf(max_x, fighter_position.x)
		min_y = minf(min_y, fighter_position.y)
		max_y = maxf(max_y, fighter_position.y)
	if min_x == INF:
		return
	var horizontal_span := max_x - min_x
	var target_zoom := clampf(1280.0 / (horizontal_span + 340.0), 0.78, 1.0)
	var target_position := Vector2((min_x + max_x) * 0.5, clampf((min_y + max_y) * 0.5, 300.0, 420.0))
	arena_camera.position = arena_camera.position.lerp(target_position, minf(delta * 5.0, 1.0))
	arena_camera.zoom = arena_camera.zoom.lerp(Vector2.ONE * target_zoom, minf(delta * 2.0, 1.0))


func _spawn_weapon_drop() -> void:
	var item := PICKUP_SCENE.instantiate() as Area2D
	item.position = Vector2(randf_range(100.0, 1180.0), 90.0)
	item.item = drop_items.pick_random()
	item.collected.connect(_on_weapon_collected)
	add_child(item)
	message_label.text = tr("GAME_WEAPON_DROP") % item.item.display_name


func _on_weapon_collected(item: FighterItemDefinition, fighter_index: int) -> void:
	if fighter_index < 0 or fighter_index >= fighters.size():
		fighter_index = 0
	var fighter: Dictionary = fighters[fighter_index]
	var weapon_id := str(item.id)
	if fighter.inventory.get(weapon_id, false):
		return
	fighter.inventory[weapon_id] = true
	fighter.items[weapon_id] = item
	fighter.equipped_item = item
	var body: PlayerFighter = fighter.body
	body.grant_item(item.id)
	body.set_equipped_item(item.id)
	body.set_meta("equipped_weapon", weapon_id)
	fighter.body.set_meta("inventory", fighter.inventory)
	fighter.component.dispatch_event(&"Event.Item.PickedUp", fighter.body, 0.0, {"item_id": weapon_id})
	var attack_kind := "arrow" if weapon_id == "bow" else weapon_id
	var weapon_ability := _attack_ability(fighter_index, attack_kind, str(item.animation))
	if weapon_ability != null:
		fighter.item_abilities[weapon_id] = weapon_ability
		fighter.component.unlock_ability_by_resource(weapon_ability)
	message_label.text = tr("GAME_WEAPON_COLLECTED") % item.display_name
	_refresh_local_hud()


func _check_local_victory() -> void:
	var living_teams := {}
	for index in range(GameManager.local_capacity):
		var fighter: Dictionary = fighters[index]
		if not fighter.eliminated:
			living_teams[fighter.team if GameManager.local_capacity == 4 else index] = true
	if GameManager.local_capacity == 2 and living_teams.size() <= 1:
		_finish_singleplayer_match()
	elif GameManager.local_capacity == 4:
		var living_team_count := 0
		for team in [0, 1]:
			var team_alive := false
			for index in range(GameManager.local_capacity):
				if fighters[index].team == team and not fighters[index].eliminated:
					team_alive = true
			if team_alive:
				living_team_count += 1
		if living_team_count <= 1:
			_finish_singleplayer_match()


func _finish_singleplayer_match() -> void:
	if match_finished:
		return
	match_finished = true
	var winner := "draw"
	if GameManager.local_capacity == 2:
		var local: Dictionary = fighters[0]
		var bot: Dictionary = fighters[1]
		if local.eliminated != bot.eliminated:
			winner = "bot" if local.eliminated else "player"
		elif local.deaths != bot.deaths:
			winner = "player" if local.deaths < bot.deaths else "bot"
	elif local_elapsed < 600.0:
		var player_team: int = int(fighters[0]["team"])
		var player_team_alive := false
		var bot_team_alive := false
		for fighter_index in range(GameManager.local_capacity):
			var fighter: Dictionary = fighters[fighter_index]
			if not fighter.eliminated:
				if fighter.team == player_team:
					player_team_alive = true
				else:
					bot_team_alive = true
		if player_team_alive != bot_team_alive:
			winner = "player_team" if player_team_alive else "bot_team"
	else:
		var team_deaths := [0, 0]
		var team_lives := [0, 0]
		for fighter_index in range(GameManager.local_capacity):
			var fighter: Dictionary = fighters[fighter_index]
			team_deaths[fighter.team] += int(fighter.deaths)
			team_lives[fighter.team] += int(fighter.respawns) if not fighter.eliminated else 0
		var player_team := int(fighters[0].team)
		var opponent_team := 1 - player_team
		if team_deaths[player_team] != team_deaths[opponent_team]:
			winner = "player_team" if team_deaths[player_team] < team_deaths[opponent_team] else "bot_team"
		elif team_lives[player_team] != team_lives[opponent_team]:
			winner = "player_team" if team_lives[player_team] > team_lives[opponent_team] else "bot_team"
	var player_won := winner == "player" or winner == "player_team"
	var result_lines: PackedStringArray = [tr("GAME_MATCH_RESULT") % tr("GAME_VICTORY" if player_won else "GAME_DEFEAT" if winner != "draw" else "GAME_DRAW")]
	for fighter_index in range(GameManager.local_capacity):
		var fighter: Dictionary = fighters[fighter_index]
		result_lines.append(tr("GAME_RESULT_PLAYER") % [fighter.name_label.text, fighter.deaths, fighter.respawns])
	result_label.text = "\n".join(result_lines)
	result_panel.visible = true
	GameManager.record_singleplayer_result({
		"winner": winner,
		"won": player_won,
		"arena": GameManager.local_arena_id,
		"duration_seconds": mini(600, int(local_elapsed)),
		"deaths": fighters[0].deaths,
		"respawns": fighters[0].respawns,
		"played_at": Time.get_datetime_string_from_system(true),
		"mode": "1v1" if GameManager.local_capacity == 2 else "2v2",
	})


func _refresh_local_hud() -> void:
	var deaths_by_team := [0, 0]
	var individual_deaths: Array = []
	for index in range(mini(GameManager.local_capacity, fighters.size())):
		var fighter: Dictionary = fighters[index]
		var side := int(fighter.team) if fighter.team in [0, 1] else index % 2
		var deaths := roundi(fighter.component.get_attribute_value_by_tag(&"Deaths"))
		deaths_by_team[side] += deaths
		individual_deaths.append(deaths)
	_update_score(deaths_by_team, individual_deaths if GameManager.local_capacity == 3 else [])
	var teams: Array[int] = []
	for index in range(mini(GameManager.local_capacity, fighters.size())):
		var fighter: Dictionary = fighters[index]
		var team_name := tr("GAME_TEAM_ONE") if fighter.team == 0 else tr("GAME_TEAM_TWO") if fighter.team == 1 else ""
		var display_name: String = fighter.name_label.text if team_name.is_empty() else team_name + " • " + fighter.name_label.text
		var equipped: FighterItemDefinition = fighter.equipped_item
		var equipped_id := str(equipped.id) if equipped != null else "fist"
		var side := int(fighter.team) if fighter.team in [0, 1] else index % 2
		teams.append(side)
		var component: ASComponent = fighter.component
		fighter.deaths = roundi(component.get_attribute_value_by_tag(&"Deaths"))
		fighter.respawns = roundi(component.get_attribute_value_by_tag(&"Lives"))
		_update_fighter_hud(index, display_name, component.get_attribute_value_by_tag(&"Health"), component.get_attribute_value_by_tag(&"Stamina"), fighter.respawns, fighter.inventory, equipped_id, side)
	_layout_hud_cards(teams)
	for index in range(GameManager.local_capacity, player_hud_labels.size()):
		player_hud_labels[index].get_parent().get_parent().get_parent().visible = false


func _physics_process_online(delta: float) -> void:
	if fighters.is_empty():
		return
	input_send_elapsed += delta
	var axis := Input.get_axis("move_left", "move_right")
	if input_send_elapsed >= 0.1:
		input_send_elapsed = 0.0
		var jump := online_jump_pending
		online_jump_pending = false
		var dash := online_dash_pending
		online_dash_pending = false
		var local_fighter: Dictionary = fighters[selected_fighter]
		var sprinting: bool = Input.is_action_pressed("sprint") and absf(axis) > 0.01 and not _fighter_is_attacking(local_fighter)
		await GameManager.send_input(axis, jump, "", _aim_direction(selected_fighter), sprinting, dash)
	for fighter: Dictionary in fighters:
		var body: CharacterBody2D = fighter["body"]
		if body.visible:
			body.position = body.position.lerp(fighter["network_target"], minf(delta * 12.0, 1.0))
			if fighter["network_data"].get("userId") == GameManager.session.user_id:
				if fighter.equipped_item != null:
					var aim_direction := _aim_direction(selected_fighter)
					if absf(aim_direction.x) > 0.01:
						fighter.sprite.flip_h = aim_direction.x < 0.0
				arena_camera.position = arena_camera.position.lerp(body.position, minf(delta * 8.0, 1.0))


func _on_network_state(state: Dictionary) -> void:
	if state.get("phase") == "playing":
		_show_controls_hint()
	var players: Array = state.get("players", [])
	var local_user_id := str(GameManager.session.user_id) if GameManager.session != null else ""
	if state.get("phase") == "finished":
		var result_lines: PackedStringArray = [tr("GAME_MATCH_RESULT") % _winner_name(state)]
		for player: Dictionary in players:
			result_lines.append(
				tr("GAME_RESULT_PLAYER") % [
					player.get("username", "Player"), player.get("deaths", 0), player.get("respawns", 0)
				]
			)
		result_label.text = "\n".join(result_lines)
		result_panel.visible = true
	else:
		result_panel.visible = false
	var teams: Array[int] = []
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
			var team_name := tr("GAME_TEAM_ONE") if team == 0 else tr("GAME_TEAM_TWO")
			fighter["name_label"].text = "%s  •  %s" % [team_name, player_name]
			fighter["name_label"].add_theme_color_override("font_color", Color("174c78") if team == 0 else Color("8d211d"))
		else:
			fighter["name_label"].text = player_name
		fighter["network_data"] = player
		if str(player.get("userId", "")) == local_user_id:
			selected_fighter = fighter_index
			var component: ASComponent = fighter["component"]
			component.set_attribute_base_value_by_tag(&"Health", float(player.get("health", MAX_HEALTH)))
			component.set_attribute_base_value_by_tag(&"Stamina", float(player.get("stamina", 100)))
			component.set_attribute_base_value_by_tag(&"Lives", float(player.get("respawns", 3)))
			component.set_attribute_base_value_by_tag(&"Deaths", float(player.get("deaths", 0)))
		body.modulate = Color(0.45, 0.45, 0.45, 0.65) if player.get("eliminated", false) else Color.WHITE
		if player.get("eliminated", false):
			_play_animation(fighter_index, "death")
		elif not fighter["last_animation"].begins_with("punch") and not fighter["last_animation"].begins_with("bow"):
			var network_y := float(player.get("y", 0.0))
			if network_y < -12.0:
				var previous_network_y := old_position.y - 600.0
				_play_animation(fighter_index, "fall" if network_y > previous_network_y else "jump")
			elif absf(float(player.get("x", 0.0)) - old_position.x) > 1.0:
				_play_animation(fighter_index, "run")
			else:
				_play_animation(fighter_index, "idle")
		var inventory: Dictionary = player.get("inventory", {}) if player.get("inventory", {}) is Dictionary else {}
		var equipped_id := str(player.get("equippedItem", "fist"))
		fighter.equipped_item = _item_definition(equipped_id)
		var side := team if team in [0, 1] else fighter_index % 2
		teams.append(side)
		_update_fighter_hud(fighter_index, fighter.name_label.text, float(player.get("health", 0)), float(player.get("stamina", 0)), int(player.get("respawns", 0)), inventory, equipped_id, side)
	_layout_hud_cards(teams)
	for fighter_index in range(players.size(), player_hud_labels.size()):
		player_hud_labels[fighter_index].get_parent().get_parent().get_parent().visible = false
	var deaths_by_team := [0, 0]
	var individual_deaths: Array = []
	for index in range(players.size()):
		var player: Dictionary = players[index]
		var team := int(player.get("team", -1))
		var side := team if team in [0, 1] else index % 2
		var deaths := int(player.get("deaths", 0))
		deaths_by_team[side] += deaths
		individual_deaths.append(deaths)
	_update_score(deaths_by_team, individual_deaths if players.size() == 3 else [])
	var seconds_left := floori(float(state.get("remainingTicks", GameManager.MATCH_DURATION_SECONDS * 10)) / 10.0)
	var elapsed_seconds := maxi(0, GameManager.MATCH_DURATION_SECONDS - seconds_left)
	if state.get("phase") == "countdown":
		var count := ceili(float(state.get("countdownTicks", 0)) / 10.0)
		match_status_label.text = "%s\n%02d:%02d" % [tr("GAME_MATCH_COUNTDOWN") % count, 0, 0]
	else:
		match_status_label.text = "%02d:%02d" % [floori(float(elapsed_seconds) / 60.0), elapsed_seconds % 60]


func _winner_name(state: Dictionary) -> String:
	var winner := str(state.get("winner", ""))
	if winner == "team_0":
		return tr("GAME_TEAM_ONE")
	if winner == "team_1":
		return tr("GAME_TEAM_TWO")
	if winner.is_empty() or winner == "draw":
		return tr("GAME_DRAW")
	for player: Dictionary in state.get("players", []):
		if str(player.get("userId", "")) == winner:
			return str(player.get("username", winner))
	return winner


func _item_definition(item_id: String) -> FighterItemDefinition:
	for item: FighterItemDefinition in drop_items:
		if str(item.id) == item_id:
			return item
	return null


func _return_to_lobby() -> void:
	GameManager.returning_from_singleplayer = GameManager.local_mode
	await GameManager.leave_room()
	GameManager.latest_state = {}
	GameManager.local_mode = false
	GlobalEvents.scene_pop_requested.emit()
	GameManager.set_game_state({"new_state": "FLOW", "reason": "return_from_match"})


func _on_network_notice(notice: Dictionary) -> void:
	if notice.get("kind") == "projectile_end":
		var projectile_id := int(notice.get("projectileId", 0))
		var projectile: Variant = network_projectiles.get(projectile_id)
		if is_instance_valid(projectile):
			projectile.queue_free()
		network_projectiles.erase(projectile_id)
		return
	if notice.get("kind") == "dash":
		for fighter_index in range(fighters.size()):
			var player: Dictionary = fighters[fighter_index].get("network_data", {})
			if player.get("userId") == notice.get("userId"):
				var dash_direction := Vector2(float(notice.get("direction", 1.0)), 0.0)
				fighters[fighter_index].sprite.flip_h = dash_direction.x < 0.0
				_play_animation(fighter_index, "dash")
				break
		return
	if notice.get("kind") == "attack":
		for fighter_index in range(fighters.size()):
			var player: Dictionary = fighters[fighter_index].get("network_data", {})
			if player.get("userId") == notice.get("userId"):
				var attack_animation := str(notice.get("animation", "bow_draw_shoot" if notice.get("attack") == "arrow" else ATTACK_ANIMATION))
				var aim_direction := Vector2(float(notice.get("aimX", 1.0)), float(notice.get("aimY", 0.0)))
				if absf(aim_direction.x) > 0.01:
					fighters[fighter_index].sprite.flip_h = aim_direction.x < 0.0
				_play_animation(fighter_index, attack_animation)
				if notice.get("attack") == "arrow":
					var direction := aim_direction.normalized()
					var body := fighters[fighter_index].body as PlayerFighter
					_show_network_arrow(
						_weapon_muzzle_position(body, direction), direction, int(notice.get("projectileId", 0))
					)
				break


func _show_network_arrow(origin: Vector2, direction: Vector2, projectile_id: int) -> void:
	if direction.is_zero_approx():
		direction = Vector2.RIGHT
	var visual := Sprite2D.new()
	visual.texture = preload("res://resources/items/arrow.tres").icon
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visual.scale = Vector2.ONE * 0.18
	visual.rotation = direction.angle() - 3.0 * PI / 4.0
	add_child(visual)
	if projectile_id > 0:
		network_projectiles[projectile_id] = visual
		visual.tree_exiting.connect(func() -> void: network_projectiles.erase(projectile_id))
	visual.global_position = origin + direction * 9.0
	var tween := create_tween()
	tween.tween_property(visual, "position", visual.position + direction * 420.0, 420.0 / 650.0)
	tween.tween_callback(visual.queue_free)


func _show_controls_hint() -> void:
	if OS.has_feature("mobile") or controls_hint_shown:
		return
	controls_hint_shown = true
	var panel := PanelContainer.new()
	panel.name = "ControlsHint"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(row)
	var gamepad := not Input.get_connected_joypads().is_empty()
	var prompt_style := str(SettingsManager.settings.get("gamepad_prompt_style", "xbox"))
	var prompts := preload("res://scripts/ui/common/input_prompts.gd")
	var hints := [
		["GAME_HINT_MOVE", ["move_left", "move_right"]],
		["GAME_HINT_JUMP", ["jump"]],
		["GAME_HINT_ATTACK", ["attack"]],
		["GAME_HINT_SPRINT", ["sprint"]],
		["GAME_HINT_DASH", ["dash"]],
	]
	for hint: Array in hints:
		var events: Array[InputEvent] = []
		for action: String in hint[1]:
			events.append_array(prompts.events_for(action, gamepad))
		if gamepad and hint[0] == "GAME_HINT_MOVE" and events.size() > 1:
			events.resize(1)
		_add_control_hint(row, tr(hint[0]), events, prompt_style)
	panel.size = panel.get_combined_minimum_size()
	var viewport_size := get_viewport_rect().size
	panel.position = Vector2(
		(viewport_size.x - panel.size.x) * 0.5,
		viewport_size.y - panel.size.y - 12.0
	)
	get_node("MatchHUD").add_child(panel)
	var tween := create_tween()
	tween.tween_interval(7.0)
	tween.tween_property(panel, "modulate:a", 0.0, 0.5)
	tween.tween_callback(panel.queue_free)


func _add_control_hint(row: HBoxContainer, title: String, events: Array[InputEvent], style: String) -> void:
	var prompts := preload("res://scripts/ui/common/input_prompts.gd")
	var card := HBoxContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_constant_override("separation", 5)
	card.alignment = BoxContainer.ALIGNMENT_CENTER
	for event: InputEvent in events:
		var texture := prompts.icon_for(event, style)
		if texture == null:
			var fallback := Label.new()
			fallback.text = event.as_text()
			card.add_child(fallback)
			continue
		var icon := TextureRect.new()
		icon.texture = texture
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.custom_minimum_size = Vector2(30, 30)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card.add_child(icon)

	var label := Label.new()
	label.text = title
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", preload("res://assets/fonts/sourcesans.otf"))
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color("e3e8ec"))
	card.add_child(label)
	row.add_child(card)


func _unhandled_input(event: InputEvent) -> void:
	# Touch buttons emit actions directly. Ignore their synthetic mouse events.
	if OS.has_feature("mobile") and event is InputEventMouse and event.device == -1:
		return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		aim_uses_gamepad = false
	elif event is InputEventJoypadMotion:
		if event.axis in [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
			var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
			if stick.length_squared() > 0.04:
				gamepad_aim = stick.normalized()
				aim_uses_gamepad = true
	elif event is InputEventJoypadButton and event.pressed:
		aim_uses_gamepad = true
	if event.is_echo():
		return
	if event.is_action_pressed("attack"):
		_activate_strike()
		return
	if online_mode and event.is_action_pressed("jump"):
		online_jump_pending = true

	if online_mode:
		return
	for slot in range(7):
		if event.is_action_pressed("equip_slot_%d" % (slot + 1)):
			_equip_slot(slot)
			return
	if local_mode and (event.is_action_pressed("equip_next") or event.is_action_pressed("equip_previous")):
		var step := 1 if event.is_action_pressed("equip_next") else -1
		var current: FighterItemDefinition = fighters[selected_fighter].equipped_item
		var current_slot := 0 if current == null else drop_items.find(current) + 1
		for offset in range(1, 8):
			var slot := posmod(current_slot + step * offset, 7)
			if slot == 0 or (fighters[selected_fighter].body as PlayerFighter).has_item(drop_items[slot - 1].id):
				_equip_slot(slot)
				break


func _equip_slot(slot: int) -> void:
	if fighters.is_empty():
		return
	if local_mode:
		var body: PlayerFighter = fighters[selected_fighter].body
		if slot == 0:
			fighters[selected_fighter].equipped_item = null
			body.set_equipped_item(&"fist")
			body.set_meta("equipped_weapon", "fist")
			message_label.text = "Punhos"
		elif slot <= drop_items.size():
			var selected: FighterItemDefinition = drop_items[slot - 1]
			if body.has_item(selected.id):
				fighters[selected_fighter].equipped_item = selected
				body.set_equipped_item(selected.id)
				body.set_meta("equipped_weapon", str(selected.id))
				message_label.text = selected.display_name
	elif slot < fighters.size():
		selected_fighter = slot
		message_label.text = "Selected %s" % FIGHTERS[selected_fighter]["name"]


func _bot_aim_direction(origin: Vector2, target: Vector2, accuracy_roll: float, side: float) -> Vector2:
	var offset := target - origin
	if offset.is_zero_approx():
		return Vector2.RIGHT
	var deviation := 0.0
	if accuracy_roll < 0.5:
		var error_pixels := (0.5 - clampf(accuracy_roll, 0.0, 0.5)) * 2.0 * 30.0
		deviation = minf(atan2(error_pixels, offset.length()), TAU * 0.01) * signf(side)
	return offset.normalized().rotated(deviation)


func _aim_direction(fighter_index: int) -> Vector2:
	var fighter: Dictionary = fighters[fighter_index]
	var body := fighter.body as PlayerFighter
	var origin := _weapon_muzzle_position(body, Vector2.LEFT if body.sprite.flip_h else Vector2.RIGHT)
	if local_mode and fighter_index != selected_fighter:
		var target: Variant = fighter.body.get_meta("bot_target", null)
		if is_instance_valid(target):
			return _bot_aim_direction(origin, target.global_position + Vector2(0, -15), randf(), -1.0 if randf() < 0.5 else 1.0)
		return Vector2.LEFT if fighter.sprite.flip_h else Vector2.RIGHT
	var touch := get_node_or_null("TouchLayer/TouchControls")
	if touch != null and touch.visible:
		var touch_aim: Vector2 = touch.aim_direction()
		if not touch_aim.is_zero_approx():
			return touch_aim
		if not aim_uses_gamepad:
			return Vector2.LEFT if body.sprite.flip_h else Vector2.RIGHT
	if aim_uses_gamepad:
		return gamepad_aim
	var direction := (get_global_mouse_position() - origin).normalized()
	if direction.is_zero_approx():
		return Vector2.LEFT if fighter.sprite.flip_h else Vector2.RIGHT
	return direction


func _weapon_muzzle_position(body: PlayerFighter, direction: Vector2) -> Vector2:
	var socket := body.get_node("WeaponSocket") as Marker2D
	var offset := socket.position
	offset.x = absf(offset.x) * (-1.0 if direction.x < 0.0 else 1.0)
	return body.to_global(offset)


func _activate_strike() -> void:
	if fighters.is_empty():
		return
	if local_mode and not local_match_started:
		return
	if local_mode and fighters[selected_fighter].equipped_item != null:
		var equipped: FighterItemDefinition = fighters[selected_fighter].equipped_item
		var attack_kind := "arrow" if equipped.id == &"bow" else str(equipped.id)
		_activate_fighter_attack(selected_fighter, attack_kind, _select_attack_animation(selected_fighter, attack_kind))
		return
	if online_mode:
		var fighter: Dictionary = fighters[selected_fighter]
		if fighter["component"].try_activate_ability_by_resource(fighter["strike"]):
			await GameManager.send_input(Input.get_axis("move_left", "move_right"), false, "strike", _aim_direction(selected_fighter))
		return
	_activate_fighter_attack(selected_fighter, "strike", _select_attack_animation(selected_fighter, "strike"))


func _select_attack_animation(fighter_index: int, attack_kind: String) -> String:
	var fighter: Dictionary = fighters[fighter_index]
	var body: PlayerFighter = fighter.body
	var item: FighterItemDefinition = fist_item if attack_kind == "strike" else fighter.items.get("bow" if attack_kind == "arrow" else attack_kind)
	if item == null:
		return ATTACK_ANIMATION
	var moving: bool = absf(Input.get_axis("move_left", "move_right")) > 0.1 if fighter_index == selected_fighter else absf(body.velocity.x) > 120.0
	var combo_index := int(fighter.get("combo_index", 0))
	fighter.combo_index = combo_index + 1
	match item.id:
		&"katana":
			if not body.is_on_floor():
				return "katana_air_attack"
			if moving and (fighter_index != selected_fighter or Input.is_action_pressed("sprint")):
				return "katana_run_attack"
			return "katana_attack_sheathe" if combo_index % 2 == 0 else "katana_continuous_attack"
		&"sword":
			return "sword_stab" if moving else "sword_attack"
		&"fist":
			return "punch_jab" if combo_index % 3 == 0 else "punch_cross" if combo_index % 3 == 1 else "punch"
		&"bow":
			return "bow_crouch_draw_shoot" if Input.is_action_pressed("move_down") and body.is_on_floor() else "bow_draw_shoot"
		&"pistol":
			return "running_shooting" if moving else "shoot_two_handed"
		&"axe":
			return "woodcutting"
		&"pickaxe":
			return "mining"
	return str(item.animation)


func _attack_ability(fighter_index: int, attack_kind: String, animation_name: String) -> ASAbility:
	var fighter: Dictionary = fighters[fighter_index]
	var cache_key := "%s:%s" % [attack_kind, animation_name]
	var cached := fighter.item_abilities.get(cache_key) as ASAbility
	if cached != null:
		return cached
	var source := animation_abilities.get(animation_name) as ASAbility
	var item: FighterItemDefinition = fist_item if attack_kind == "strike" else fighter.items.get("bow" if attack_kind == "arrow" else attack_kind)
	if source == null or item == null:
		return null
	var ability := source.duplicate(true) as ASAbility
	ability.ability_name = "%s %s" % [item.display_name, animation_name.replace("_", " ").capitalize()]
	ability.ability_tag = StringName("Ability.Fighter.%d.%s.%s" % [fighter_index + 1, str(item.id).capitalize(), animation_name.capitalize()])
	ability.cooldown_duration = item.cooldown
	ability.ability_duration_policy = ASAbility.POLICY_DURATION
	var animation_duration := 0.75
	var impact_duration := 0.25
	var sprite := fighter.body.sprite as AnimatedSprite2D
	if sprite.sprite_frames.has_animation(animation_name):
		sprite.sprite_frames.set_animation_loop(animation_name, false)
		var frame_rate := sprite.sprite_frames.get_animation_speed(animation_name) * sprite.speed_scale
		if frame_rate > 0.0:
			animation_duration = float(sprite.sprite_frames.get_frame_count(animation_name)) / frame_rate
		impact_duration = animation_duration * item.impact_frame_fraction
	ability.ability_duration = maxf(0.1, animation_duration)
	ability.activation_owned_tags = [&"State.Action.Attacking"]
	ability.activation_blocked_any_tags = [&"State.Status.KnockedDown", &"State.Status.Eliminated"]
	var ability_costs: Array[Dictionary] = [{"attribute": &"Stamina", "amount": item.stamina_cost}]
	ability.costs = ability_costs
	var cancellation_tags: Array[StringName] = []
	for other_ability: ASAbility in fighter.item_abilities.values():
		if other_ability != null and other_ability.ability_tag != ability.ability_tag:
			cancellation_tags.append(other_ability.ability_tag)
	ability.activation_cancel_tags = cancellation_tags
	for cue: ASCue in ability.cues:
		var animation_cue := cue as ASCueAnimation
		if animation_cue != null:
			animation_cue.animation_name = animation_name
			animation_cue.event_type = ASCue.ON_ACTIVE
	var windup_phase := ASAbility.new()
	windup_phase.ability_name = "%s windup" % ability.ability_name
	windup_phase.ability_tag = &"Ability.Fighter.Attack.Windup"
	windup_phase.ability_duration_policy = ASAbility.POLICY_DURATION
	windup_phase.ability_duration = maxf(0.04, impact_duration)
	var delivery_phase := ASAbility.new()
	delivery_phase.ability_name = "%s delivery" % ability.ability_name
	delivery_phase.ability_tag = &"Ability.Fighter.Attack.Delivery"
	ability.phases = [windup_phase, delivery_phase]
	fighter.component.get_container().add_ability(ability)
	fighter.component.unlock_ability_by_resource(ability)
	fighter.item_abilities[cache_key] = ability
	return ability


func _activate_fighter_attack(fighter_index: int, attack_kind: String, animation_name: String = "") -> void:
	if fighter_index < 0 or fighter_index >= fighters.size():
		return
	var fighter: Dictionary = fighters[fighter_index]
	if fighter.eliminated or _fighter_is_attacking(fighter) or (fighter.component as ASComponent).has_tag(&"State.Status.KnockedDown"):
		return
	if animation_name.is_empty():
		animation_name = _select_attack_animation(fighter_index, attack_kind)
	var resource := _attack_ability(fighter_index, attack_kind, animation_name)
	if resource == null:
		return
	for active_hitbox: Area2D in fighter.hitboxes.values():
		active_hitbox.deactivate()
	fighter.attack_direction = _aim_direction(fighter_index)
	fighter.sprite.flip_h = fighter.attack_direction.x < 0.0
	fighter.pending_attack = attack_kind
	fighter.pending_attack_animation = animation_name
	if not fighter.component.try_activate_ability_by_resource(resource):
		fighter.pending_attack = ""
		fighter.pending_attack_animation = ""
		if fighter_index == 0:
			message_label.text = tr("GAME_ABILITY_UNAVAILABLE")


func _activate_fighter_dash(fighter_index: int) -> void:
	if fighter_index < 0 or fighter_index >= fighters.size():
		return
	if local_mode and not local_match_started:
		return
	var fighter: Dictionary = fighters[fighter_index]
	var body := fighter.body as PlayerFighter
	if fighter.eliminated or _fighter_is_attacking(fighter) or body.is_dashing():
		return
	var roll_requested := Input.is_action_pressed("move_down") and body.is_on_floor()
	var ability_name := "roll_quick" if roll_requested else "dash"
	var ability := animation_abilities.get(ability_name) as ASAbility
	if ability == null:
		return
	fighter.pending_attack = ability_name
	var direction := Input.get_axis("move_left", "move_right") if fighter_index == selected_fighter else signf(body.velocity.x)
	if is_zero_approx(direction):
		direction = -1.0 if body.sprite.flip_h else 1.0
	body.prepare_movement_ability(Vector2(direction, 0.0))
	if not fighter.component.try_activate_ability_by_resource(ability, body):
		fighter.pending_attack = ""
		body.cancel_movement_ability()
		if fighter_index == selected_fighter:
			message_label.text = tr("GAME_ABILITY_UNAVAILABLE")


func _attack_package(item: FighterItemDefinition) -> ASPackage:
	var payload := ASPackage.new()
	if item.damage_effect == null or item.knockdown_effect == null:
		push_error("Attack item is missing its configured damage or knockdown ASEffect.")
		return payload
	payload.add_effect(item.damage_effect)
	payload.add_effect(item.knockdown_effect)
	if item.bleeding_effect != null:
		payload.add_effect(item.bleeding_effect)
	return payload


func _create_melee_deliveries(fighter_index: int) -> void:
	var fighter: Dictionary = fighters[fighter_index]
	var items: Array = [fist_item]
	items.append_array(drop_items)
	for item: FighterItemDefinition in items:
		var hitbox: Area2D = fighter.body.get_node("Hitboxes/" + str(item.id).capitalize())
		hitbox.configure(fighter_index, fighter.component, _attack_package(item), item.attack_range, false, Vector2.RIGHT, self)
		hitbox.hit.connect(_on_delivery_hit)
		fighter.hitboxes[str(item.id)] = hitbox


func can_receive_delivery(attacker_index: int, target_body: Node2D) -> bool:
	if not target_body.has_meta("fighter_index"):
		return false
	var target_index := int(target_body.get_meta("fighter_index"))
	if target_index == attacker_index or target_index < 0 or target_index >= fighters.size():
		return false
	var target: Dictionary = fighters[target_index]
	if target.eliminated or (GameManager.local_capacity == 4 and target.team == fighters[attacker_index].team):
		return false
	var target_component: ASComponent = target.component
	return not target_component.has_tag(&"State.Status.KnockedDown") and not target_component.has_tag(&"State.Status.Invulnerable")


func _on_delivery_hit(target_body: Node2D, _attacker_index: int) -> void:
	var target_index := int(target_body.get_meta("fighter_index", -1))
	if target_index < 0 or target_index >= fighters.size():
		return
	var target: Dictionary = fighters[target_index]
	var target_component: ASComponent = target.component
	target.health = maxf(0.0, target_component.get_attribute_value_by_tag(&"Health"))
	if target.health <= 0.0:
		_register_local_death(target)
	else:
		var attacker: Dictionary = fighters[_attacker_index]
		target.is_attacking = false
		target.active_attack = ""
		if target_index != selected_fighter:
			target.body.set_meta("bot_retreat", 0.35)
			target.body.set_meta("bot_next_engage", Time.get_ticks_msec() + 850)
		target.body.velocity.x = -180.0 if attacker.sprite.flip_h else 180.0
		_play_animation(target_index, "hurt")
	message_label.text = tr("GAME_HIT_CONFIRMED") % target.name_label.text


func _deliver_attack(fighter_index: int) -> void:
	if not local_mode or fighter_index >= fighters.size():
		return
	var fighter: Dictionary = fighters[fighter_index]
	if not _fighter_is_attacking(fighter) or fighter.attack_delivered or fighter.active_attack.is_empty():
		return
	var attack_kind: String = fighter.active_attack
	var item: FighterItemDefinition = fist_item if attack_kind == "strike" else fighter.items.get("bow" if attack_kind == "arrow" else attack_kind)
	if item == null:
		return
	fighter.attack_delivered = true
	var facing := -1.0 if fighter.sprite.flip_h else 1.0
	if attack_kind in ["arrow", "pistol"]:
		var projectile: Area2D = ATTACK_PROJECTILE_SCENE.instantiate()
		add_child(projectile)
		var direction: Vector2 = fighter.get("attack_direction", Vector2.RIGHT)
		projectile.global_position = _weapon_muzzle_position(fighter.body as PlayerFighter, direction) + direction * 9.0
		var projectile_item: FighterItemDefinition = preload("res://resources/items/arrow.tres") if attack_kind == "arrow" else item
		projectile.configure(fighter_index, fighter.component, _attack_package(projectile_item), item.attack_range, true, direction, self)
		projectile.hit.connect(_on_delivery_hit)
		if attack_kind == "arrow":
			var visual := Sprite2D.new()
			visual.texture = projectile_item.icon
			visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			visual.scale = Vector2.ONE * 0.18
			visual.rotation = direction.angle() - 3.0 * PI / 4.0
			projectile.add_child(visual)
		else:
			var bullet := Polygon2D.new()
			bullet.polygon = PackedVector2Array([Vector2(-6, -2), Vector2(6, -2), Vector2(9, 0), Vector2(6, 2), Vector2(-6, 2)])
			bullet.color = Color("ffd27a")
			bullet.rotation = direction.angle()
			projectile.add_child(bullet)
		projectile.trigger()
	else:
		var hitbox: Area2D = fighter.hitboxes.get(str(item.id))
		if hitbox != null:
			hitbox.scale.x = facing
			hitbox.trigger()


func _register_local_death(fighter: Dictionary) -> void:
	var component: ASComponent = fighter.component
	var body: PlayerFighter = fighter.body
	component.apply_effect_by_resource(body.death_recorded_effect)
	component.dispatch_event(&"Event.Match.Death", body, 1.0, {"deaths": fighter.deaths + 1, "lives": fighter.respawns - 1})
	fighter.deaths = roundi(component.get_attribute_value_by_tag(&"Deaths"))
	fighter.respawns = roundi(component.get_attribute_value_by_tag(&"Lives"))
	fighter.health = maxf(0.0, component.get_attribute_value_by_tag(&"Health"))
	component.remove_effect_by_tag(&"Effect.Damage.Bleeding")
	component.remove_effect_by_tag(&"Effect.State.Knockdown")
	component.remove_effect_by_tag(&"Effect.State.Invulnerability")
	if fighter.respawns > 0:
		component.apply_effect_by_resource(body.health_restoration_effect)
		component.remove_tag(&"State.Status.Eliminated")
		component.apply_effect_by_resource(body.invulnerability_effect)
		component.dispatch_event(&"Event.Match.Respawn", body)
		fighter.health = component.get_attribute_value_by_tag(&"Health")
		var side_x := 300.0 if fighter.team == 0 else 980.0
		fighter.body.position = Vector2(side_x, 450.0)
		fighter.body.velocity = Vector2.ZERO
		fighter.is_attacking = false
		fighter.is_previewing = false
		fighter.body.visible = true
		message_label.text = tr("GAME_PLAYER_RESPAWNED") % [fighter.name_label.text, fighter.respawns]
	else:
		fighter.eliminated = true
		component.add_tag(&"State.Status.Eliminated")
		fighter.body.visible = false
		(fighter.body.get_node("CollisionShape2D") as CollisionShape2D).set_deferred("disabled", true)
		message_label.text = tr("GAME_PLAYER_ELIMINATED") % fighter.name_label.text
		return
	(fighter.body.get_node("CollisionShape2D") as CollisionShape2D).set_deferred("disabled", false)


func _preview_animation(direction: int) -> void:
	if animation_names.is_empty():
		return
	preview_animation_index = posmod(preview_animation_index + direction, animation_names.size())
	fighters[selected_fighter]["is_previewing"] = true
	var animation_name := animation_names[preview_animation_index]
	var fighter: Dictionary = fighters[selected_fighter]
	if fighter.component.try_activate_ability_by_resource(animation_abilities[animation_name]):
		fighter.last_animation = animation_name
	else:
		fighter.is_previewing = false
		message_label.text = tr("GAME_ABILITY_UNAVAILABLE")
		return
	message_label.text = "Animation %d/%d: %s" % [preview_animation_index + 1, animation_names.size(), animation_names[preview_animation_index]]


func _play_animation(fighter_index: int, animation_name: String) -> void:
	if fighter_index >= fighters.size():
		return
	var body: PlayerFighter = fighters[fighter_index]["body"]
	if animation_name != "fall" and not body.sprite.sprite_frames.has_animation(animation_name):
		return
	body.play_animation(animation_name, animation_catalog)
	fighters[fighter_index]["last_animation"] = animation_name
func _on_ability_activated(_spec: Object, fighter_index: int) -> void:
	if fighter_index >= fighters.size():
		return
	if fighters[fighter_index].is_previewing:
		return
	var ability_spec := _spec as ASAbilitySpec
	var ability: ASAbility = ability_spec.get_ability() as ASAbility if ability_spec != null else null
	if ability != null and ability.ability_tag == &"Ability.Fighter.Attack.Delivery":
		_deliver_attack(fighter_index)
		return
	if ability != null and ability.ability_tag == &"Ability.Fighter.Attack.Windup":
		return
	if ability != null and ability.ability_tag in [&"Ability.Movement.Sprint", &"Ability.Movement.Jump", &"Ability.Movement.Fall"]:
		return
	var attack_kind := str(fighters[fighter_index].get("pending_attack", ""))
	if attack_kind.is_empty():
		return
	if attack_kind in ["dash", "roll_quick"]:
		var body := fighters[fighter_index].body as PlayerFighter
		fighters[fighter_index].pending_attack = ""
		body.delay_stamina_regeneration()
		return
	fighters[fighter_index]["is_attacking"] = true
	fighters[fighter_index]["is_previewing"] = false
	fighters[fighter_index].pending_attack = ""
	fighters[fighter_index].active_attack = attack_kind
	fighters[fighter_index].attack_delivered = false
	fighters[fighter_index].pending_attack_animation = ""
	fighters[fighter_index].body.delay_stamina_regeneration()
	message_label.text = tr("GAME_ABILITY_USED") % [fighters[fighter_index].name_label.text, attack_kind]


func _fighter_is_attacking(fighter: Dictionary) -> bool:
	var component := fighter.get("component") as ASComponent
	if component != null:
		return component.has_tag(&"State.Action.Attacking")
	return bool(fighter.get("is_attacking", false))


func _on_ability_ended(spec: Object, _was_cancelled: bool, fighter_index: int) -> void:
	if fighter_index >= fighters.size():
		return
	var ability_spec := spec as ASAbilitySpec
	var ability: ASAbility = ability_spec.get_ability() as ASAbility if ability_spec != null else null
	if ability == null or not ability.activation_owned_tags.has(&"State.Action.Attacking"):
		return
	var fighter: Dictionary = fighters[fighter_index]
	fighter.is_attacking = false
	fighter.active_attack = ""
	fighter.attack_delivered = false
	fighter.pending_attack = ""
	fighter.pending_attack_animation = ""


func _on_ability_failed(ability_name: StringName, reason: String, fighter_index: int) -> void:
	if fighter_index == selected_fighter:
		message_label.text = "%s: %s" % [ability_name, reason]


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
		push_warning("Nakama is offline at %s://%s:%d." % [scheme, host, port])
		message_label.text = "Start the Nakama game server to play online."
		return
	var rpc_result: Variant = await client.rpc_async(session, "game_server_status", JSON.stringify({}))
	if rpc_result.is_exception():
		push_warning("Nakama authenticated, but game_server_status RPC failed.")
		return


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
