class_name PlayerFighter
extends CharacterBody2D

signal ability_activated(spec: Object)
signal ability_failed(ability_name: StringName, reason: String)
signal ability_ended(spec: Object, was_cancelled: bool)

const MAX_HEALTH := 60.0
const MAX_STAMINA := 100.0
const WALK_SPEED := 228.0
const JUMP_SPEED := -870.0
const GRAVITY := 1320.0
const SPRINT_SPEED_MULTIPLIER := 1.5
const STAMINA_REGEN_DELAY := 0.8
const DASH_SPEED := 780.0
const DASH_DURATION := 0.22
const SPRINT_COST_INTERVAL := 0.12
const SPRINT_STAMINA_COST := 2.8
const SPRITE_BASELINE_FROM_CENTER := 16.0
const SPRINT_ABILITY := preload("res://resources/abilities/movement/sprint.tres")
const JUMP_ABILITY := preload("res://resources/abilities/movement/jump.tres")
const MOVEMENT_GROUNDED_TAG := &"State.Movement.Grounded"
const MOVEMENT_JUMPING_TAG := &"State.Movement.Jumping"
const MOVEMENT_FALLING_TAG := &"State.Movement.Falling"
const MOVEMENT_AIRBORNE_TAG := &"State.Movement.Airborne"
@onready var sprite: AnimatedSprite2D = $CharacterSprite
@onready var body_collision: CollisionShape2D = $CollisionShape2D
@onready var nameplate: Label = $Nameplate
@onready var ability_component: ASComponent = $ASComponent

var strike_ability: ASAbility
var arrow_ability: ASAbility
var katana_ability: ASAbility
var stamina_regeneration_effect: ASEffect
var health_restoration_effect: ASEffect
var death_recorded_effect: ASEffect
var invulnerability_effect: ASEffect
var knockdown_effect: ASEffect
var effect_catalog: Array[ASEffect] = []
var item_catalog: Dictionary = {}
var last_animation := "idle"
var _stamina_regen_delay_remaining := 0.0
var _dash_time_remaining := 0.0
var _dash_direction := Vector2.RIGHT
var _dash_speed := DASH_SPEED
var _prepared_movement_direction := Vector2.RIGHT
var _sprint_cost_remaining := 0.0
var _sprint_exhausted := false
var _stamina_regeneration_active := false
var animation_catalog: Array[Dictionary] = []
var sprint_ability: ASAbility
var jump_ability: ASAbility
var fall_ability: ASAbility
var animation_abilities: Dictionary = {}


func configure_fighter(
	fighter_index: int,
	display_name: String,
	color: Color,
	local_match: bool,
	animation_names: Array[String],
	p_animation_abilities: Dictionary,
	p_animation_catalog: Array[Dictionary]
) -> void:
	set_meta("fighter_index", fighter_index)
	add_to_group("fighters")
	sprite.modulate = color
	sprite.speed_scale = 1.2
	sprite.scale = Vector2(2.0, 2.0)
	align_sprite_to_floor()
	nameplate.text = display_name
	nameplate.add_theme_font_override("font", preload("res://assets/fonts/sourcesans.otf"))
	nameplate.add_theme_font_size_override("font_size", 22)
	nameplate.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	nameplate.add_theme_constant_override("outline_size", 3)
	nameplate.add_theme_color_override("font_color", color)
	nameplate.add_theme_color_override("font_shadow_color", Color(0.02, 0.04, 0.07, 0.9))
	nameplate.add_theme_constant_override("shadow_offset_x", 2)
	nameplate.add_theme_constant_override("shadow_offset_y", 2)

	var container := ability_component.get_container()
	if container == null or container.attribute_set == null:
		push_error("PlayerFighter requires an ASContainer with an attribute set.")
		return
	animation_catalog = p_animation_catalog
	animation_abilities = p_animation_abilities
	sprint_ability = _find_catalog_ability(container, &"Ability.Movement.Sprint")
	jump_ability = _find_catalog_ability(container, &"Ability.Movement.Jump")
	if sprint_ability == null or jump_ability == null:
		push_error("PlayerFighter ASContainer must catalog sprint and jump abilities.")
		return
	var configured_effects: Array = container.get_custom_field(&"effect_catalog", [])
	for configured_effect: ASEffect in configured_effects:
		if configured_effect != null and not effect_catalog.has(configured_effect):
			effect_catalog.append(configured_effect)
	stamina_regeneration_effect = _find_catalog_effect(&"Effect.Stamina.Regeneration")
	health_restoration_effect = _find_catalog_effect(&"Effect.Health.Restoration")
	death_recorded_effect = _find_catalog_effect(&"Effect.Match.DeathRecorded")
	invulnerability_effect = _find_catalog_effect(&"Effect.State.Invulnerability")
	knockdown_effect = _find_catalog_effect(&"Effect.State.Knockdown")
	if stamina_regeneration_effect == null or health_restoration_effect == null or death_recorded_effect == null or invulnerability_effect == null or knockdown_effect == null:
		push_error("PlayerFighter ASContainer effect catalog is missing a required gameplay effect.")
		return
	for catalog_ability: ASAbility in container.abilities:
		for cue: ASCue in catalog_ability.cues:
			if not container.has_cue_resource(cue):
				container.add_cue(cue)
			ability_component.register_cue_resource(cue)
	for cue: ASCue in container.cues:
		ability_component.register_cue_resource(cue)
	for effect: ASEffect in effect_catalog:
		for cue: ASCue in effect.cues:
			if not container.has_cue_resource(cue):
				container.add_cue(cue)
			ability_component.register_cue_resource(cue)
	ability_component.unlock_ability_by_resource(sprint_ability)
	ability_component.unlock_ability_by_resource(jump_ability)
	fall_ability = _find_catalog_ability(container, &"Ability.Movement.Fall")
	if fall_ability == null:
		push_error("PlayerFighter ASContainer must catalog the fall ability.")
		return
	ability_component.unlock_ability_by_resource(fall_ability)
	_set_movement_state(MOVEMENT_GROUNDED_TAG)
	var inventory_items: Array = container.get_custom_field(&"inventory", [])
	if inventory_items.is_empty():
		push_error("PlayerFighter requires an ASContainer inventory array.")
		return
	for item: FighterItemDefinition in inventory_items:
		if item != null:
			if item.damage_effect == null or item.knockdown_effect == null:
				push_error("Every ASContainer inventory item must define damage and knockdown ASEffect resources.")
				return
			if not effect_catalog.has(item.damage_effect) or not effect_catalog.has(item.knockdown_effect):
				push_error("Every item ASEffect must be present in the ASContainer effect catalog.")
				return
			if item.bleeding_effect != null and not effect_catalog.has(item.bleeding_effect):
				push_error("Every item bleeding effect must be present in the ASContainer effect catalog.")
				return
			item_catalog[str(item.id)] = item
	var owned_items: Dictionary = {}
	for item_id: String in item_catalog:
		if item_id != "fist":
			owned_items[item_id] = false
	set_meta("inventory", owned_items)
	grant_item(&"fist")
	set_equipped_item(&"fist")
	ability_component.register_node(&"CharacterSprite", sprite)

	var fist_item := item_catalog.get("fist") as FighterItemDefinition
	if fist_item == null:
		push_error("PlayerFighter inventory must define the fist item.")
		return
	strike_ability = _find_catalog_ability(container, &"Ability.Fist.QuickStrike")
	arrow_ability = _find_catalog_ability(container, &"Ability.Bow.Shot")
	katana_ability = _find_catalog_ability(container, &"Ability.Katana.Crescent")
	if strike_ability == null or arrow_ability == null or katana_ability == null:
		push_error("PlayerFighter ASContainer must catalog Quick Strike, Bow Shot and Katana Crescent.")
		return
	ability_component.unlock_ability_by_resource(strike_ability)
	if not local_match:
		ability_component.unlock_ability_by_resource(arrow_ability)
	for animation_name in animation_names:
		var animation_ability := animation_abilities.get(animation_name) as ASAbility
		if animation_ability != null:
			if not container.has_ability(animation_ability):
				container.add_ability(animation_ability)
			ability_component.unlock_ability_by_resource(animation_ability)

	ability_component.ability_activated.connect(_on_component_ability_activated)
	ability_component.ability_ended.connect(_on_component_ability_ended)
	ability_component.ability_failed.connect(_on_component_ability_failed)


func _find_catalog_ability(container: ASContainer, ability_tag: StringName) -> ASAbility:
	for ability: ASAbility in container.abilities:
		if ability != null and ability.ability_tag == ability_tag:
			return ability
	return null


func _find_catalog_effect(effect_tag: StringName) -> ASEffect:
	for effect: ASEffect in effect_catalog:
		if effect.effect_tag == effect_tag:
			return effect
	return null


func _on_component_ability_activated(spec: Object) -> void:
	ability_activated.emit(spec)


func _on_component_ability_ended(spec: Object, was_cancelled: bool) -> void:
	ability_ended.emit(spec, was_cancelled)


func _on_component_ability_failed(ability_name: StringName, reason: String) -> void:
	ability_failed.emit(ability_name, reason)


func play_animation(animation_name: String, _catalog: Array[Dictionary]) -> void:
	var sprite_animation := animation_name
	if not sprite.sprite_frames.has_animation(sprite_animation):
		return
	if sprite.animation == sprite_animation and sprite.is_playing():
		last_animation = animation_name
		return
	var animation_ability := fall_ability if animation_name == "fall" else animation_abilities.get(animation_name) as ASAbility
	if animation_ability == null:
		push_error("PlayerFighter has no ASAbility for animation: " + animation_name)
		return
	if ability_component.try_activate_ability_by_resource(animation_ability):
		last_animation = animation_name


func align_sprite_to_floor() -> void:
	# Both 48px and 64px sheets place the grounded baseline 16px below
	# their center. Animation cues can switch sheets without calling play_animation.
	var feet_y := body_collision.position.y + body_collision.shape.get_rect().end.y
	sprite.position.y = feet_y - SPRITE_BASELINE_FROM_CENTER * sprite.scale.y


func update_motion(
	delta: float,
	axis: float,
	crouching: bool,
	attacking: bool,
	previewing: bool,
	sprinting: bool,
	equipped_item: FighterItemDefinition,
	minimum_x: float,
	maximum_x: float,
	p_animation_catalog: Array[Dictionary]
) -> void:
	var was_on_floor := is_on_floor()
	if _dash_time_remaining > 0.0:
		_dash_time_remaining = maxf(0.0, _dash_time_remaining - delta)
		velocity = _dash_direction * _dash_speed
		move_and_slide()
		position.x = clampf(position.x, minimum_x, maximum_x)
		if _dash_time_remaining <= 0.0:
			velocity = Vector2.ZERO
		return
	var is_sliding := sprinting and crouching and absf(axis) > 0.01 and not attacking
	var is_sprinting := sprinting and absf(axis) > 0.01 and not crouching and not attacking
	var speed_factor := 1.35 if is_sliding else 0.5 if crouching or attacking else 1.0
	velocity.x = axis * WALK_SPEED * speed_factor * (SPRINT_SPEED_MULTIPLIER if is_sprinting else 1.0)
	if is_sliding:
		velocity.x = axis * WALK_SPEED * 1.65
	sprite.speed_scale = 1.65 if is_sliding else 1.45 if is_sprinting else 1.2
	if not was_on_floor:
		velocity.y += GRAVITY * delta
	move_and_slide()
	position.x = clampf(position.x, minimum_x, maximum_x)
	if is_on_floor():
		_set_movement_state(MOVEMENT_GROUNDED_TAG)
		if not was_on_floor:
			if not attacking:
				play_animation("land", p_animation_catalog)
			return
		if not attacking and last_animation == "land" and sprite.is_playing():
			return
	elif velocity.y < 0.0:
		_set_movement_state(MOVEMENT_JUMPING_TAG)
		if not attacking and not last_animation.begins_with("jump"):
			play_animation("jump_new", p_animation_catalog)
	else:
		_set_movement_state(MOVEMENT_FALLING_TAG)
		if not attacking:
			play_animation("fall", p_animation_catalog)
	if not is_on_floor() or attacking:
		return
	if is_sliding:
		play_animation("slide", p_animation_catalog)
	elif crouching:
		play_animation("crouch_walk" if absf(axis) > 0.1 else "bow_crouch_idle" if equipped_item != null and equipped_item.id == &"bow" else "crouch_idle", p_animation_catalog)
	elif absf(axis) > 0.1:
		var move_animation := "run"
		if equipped_item != null:
			if equipped_item.id == &"katana":
				move_animation = "katana_run"
			elif equipped_item.id == &"sword":
				move_animation = "sword_run"
			elif equipped_item.id == &"bow":
				move_animation = "bow_draw_walk"
			elif equipped_item.id == &"pistol":
				move_animation = "running_aiming"
		play_animation(move_animation, p_animation_catalog)
	elif not previewing:
		var idle_animation := "idle"
		if equipped_item != null and equipped_item.id in [&"katana", &"sword", &"bow"]:
			idle_animation = str(equipped_item.id) + "_idle"
		play_animation(idle_animation, p_animation_catalog)


func _set_movement_state(state_tag: StringName) -> void:
	for movement_tag: StringName in [MOVEMENT_GROUNDED_TAG, MOVEMENT_AIRBORNE_TAG, MOVEMENT_JUMPING_TAG, MOVEMENT_FALLING_TAG]:
		if movement_tag != state_tag and ability_component.has_tag(movement_tag):
			ability_component.remove_tag(movement_tag)
	if state_tag in [MOVEMENT_JUMPING_TAG, MOVEMENT_FALLING_TAG] and not ability_component.has_tag(MOVEMENT_AIRBORNE_TAG):
		ability_component.add_tag(MOVEMENT_AIRBORNE_TAG)
	if not ability_component.has_tag(state_tag):
		ability_component.add_tag(state_tag)


func prepare_movement_ability(direction: Vector2) -> void:
	_prepared_movement_direction = direction.normalized() if not direction.is_zero_approx() else Vector2.LEFT if sprite.flip_h else Vector2.RIGHT


func cancel_movement_ability() -> void:
	_prepared_movement_direction = Vector2.LEFT if sprite.flip_h else Vector2.RIGHT


func begin_movement_ability(speed: float, duration: float) -> void:
	_dash_direction = _prepared_movement_direction
	_dash_time_remaining = duration
	sprite.flip_h = _dash_direction.x < 0.0
	var movement_animation := &"air_spin" if not is_on_floor() and speed == DASH_SPEED else &"dash" if speed == DASH_SPEED else &"roll_quick"
	if sprite.sprite_frames.has_animation(movement_animation) and duration > 0.0:
		var animation_speed := sprite.sprite_frames.get_animation_speed(movement_animation)
		var frame_count := sprite.sprite_frames.get_frame_count(movement_animation)
		if animation_speed > 0.0:
			sprite.speed_scale = float(frame_count) / (animation_speed * duration)
	_dash_speed = speed
	delay_stamina_regeneration()


func end_movement_ability() -> void:
	_dash_time_remaining = 0.0
	velocity.x = 0.0


func is_dashing() -> bool:
	return _dash_time_remaining > 0.0


func update_knockdown_motion(delta: float, minimum_x: float, maximum_x: float) -> void:
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
	move_and_slide()
	position.x = clampf(position.x, minimum_x, maximum_x)


func grant_item(item_id: StringName) -> void:
	var owned_tag := StringName("State.Inventory.Owns.%s" % str(item_id).capitalize())
	if not ability_component.has_tag(owned_tag):
		ability_component.add_tag(owned_tag)


func set_equipped_item(item_id: StringName) -> void:
	for catalog_item: FighterItemDefinition in item_catalog.values():
		var catalog_equipped_tag := StringName("State.Inventory.Equipped.%s" % str(catalog_item.id).capitalize())
		if ability_component.has_tag(catalog_equipped_tag):
			ability_component.remove_tag(catalog_equipped_tag)
	var equipped_tag := StringName("State.Inventory.Equipped.%s" % str(item_id).capitalize())
	if not ability_component.has_tag(equipped_tag):
		ability_component.add_tag(equipped_tag)


func has_item(item_id: StringName) -> bool:
	return ability_component.has_tag(StringName("State.Inventory.Owns.%s" % str(item_id).capitalize()))


func activate_jump_ability() -> bool:
	if not is_on_floor():
		return false
	return ability_component.try_activate_ability_by_resource(jump_ability, self)


func begin_jump_ability() -> void:
	if not is_on_floor():
		return
	velocity.y = JUMP_SPEED
	_set_movement_state(MOVEMENT_JUMPING_TAG)


func update_stamina(delta: float, sprint_requested: bool) -> bool:
	var current := ability_component.get_attribute_value_by_tag(&"Stamina")
	_sprint_cost_remaining = maxf(0.0, _sprint_cost_remaining - delta)
	if not sprint_requested:
		_sprint_exhausted = false
	if current < SPRINT_STAMINA_COST:
		_sprint_exhausted = true
	var can_sprint := sprint_requested and not _sprint_exhausted and current >= SPRINT_STAMINA_COST
	if can_sprint:
		if _sprint_cost_remaining <= 0.0:
			if ability_component.try_activate_ability_by_resource(sprint_ability, self):
				_sprint_cost_remaining = SPRINT_COST_INTERVAL
			else:
				can_sprint = false
	if can_sprint:
		delay_stamina_regeneration()
		return true
	_stamina_regen_delay_remaining = maxf(0.0, _stamina_regen_delay_remaining - delta)
	if _stamina_regen_delay_remaining <= 0.0 and current < MAX_STAMINA:
		if not _stamina_regeneration_active:
			ability_component.apply_effect_by_resource(stamina_regeneration_effect, 1.0, self)
			_stamina_regeneration_active = true
	elif current >= MAX_STAMINA:
		_stop_stamina_regeneration()
	return false


func delay_stamina_regeneration() -> void:
	_stamina_regen_delay_remaining = STAMINA_REGEN_DELAY
	_stop_stamina_regeneration()


func _stop_stamina_regeneration() -> void:
	if not _stamina_regeneration_active:
		return
	ability_component.remove_effect_by_resource(stamina_regeneration_effect)
	_stamina_regeneration_active = false
