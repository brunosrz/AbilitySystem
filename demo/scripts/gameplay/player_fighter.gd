class_name DemoPlayerFighter
extends CharacterBody2D

signal ability_activated(spec: Object)
signal ability_failed(ability_name: StringName, reason: String)
signal animation_finished
signal attack_frame_changed

const MAX_HEALTH := 60.0
const MAX_STAMINA := 100.0
const WALK_SPEED := 190.0
const JUMP_SPEED := -870.0
const GRAVITY := 1100.0
const ATTACK_ANIMATION := "punch_jab"
const FIST_ITEM := preload("res://resources/items/fist.tres")
const BOW_ITEM := preload("res://resources/items/bow.tres")
const KATANA_ITEM := preload("res://resources/items/katana.tres")

@onready var sprite: AnimatedSprite2D = $CharacterSprite
@onready var nameplate: Label = $Nameplate
@onready var ability_component: ASComponent = $ASComponent

var attribute_set: ASAttributeSet
var strike_ability: ASAbility
var arrow_ability: ASAbility
var katana_ability: ASAbility
var strike_damage: ASEffect
var arrow_damage: ASEffect
var katana_damage: ASEffect
var last_animation := "idle"
var _stamina_regen_elapsed := 0.0


func configure_fighter(
	fighter_index: int,
	display_name: String,
	color: Color,
	local_match: bool,
	animation_names: Array[String],
	animation_abilities: Dictionary
) -> void:
	set_meta("demo_player_index", fighter_index)
	set_meta("demo_inventory", {"bow": false, "katana": false})
	add_to_group("demo_fighters")
	sprite.modulate = color
	sprite.scale = Vector2(2.0, 2.0)
	nameplate.text = display_name
	nameplate.add_theme_font_override("font", preload("res://assets/fonts/sourcesans.otf"))
	nameplate.add_theme_font_size_override("font_size", 22)
	nameplate.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	nameplate.add_theme_constant_override("outline_size", 3)
	nameplate.add_theme_color_override("font_color", color)
	nameplate.add_theme_color_override("font_shadow_color", Color(0.02, 0.04, 0.07, 0.9))
	nameplate.add_theme_constant_override("shadow_offset_x", 2)
	nameplate.add_theme_constant_override("shadow_offset_y", 2)

	attribute_set = ASAttributeSet.new()
	var health := ASAttribute.new()
	health.attribute_name = "Health"
	health.min_value = 0.0
	health.max_value = MAX_HEALTH
	health.base_value = MAX_HEALTH
	attribute_set.add_attribute_definition(health)
	var stamina := ASAttribute.new()
	stamina.attribute_name = "Stamina"
	stamina.min_value = 0.0
	stamina.max_value = MAX_STAMINA
	stamina.base_value = MAX_STAMINA
	attribute_set.add_attribute_definition(stamina)
	ability_component.add_attribute_set(attribute_set)
	ability_component.register_node(&"CharacterSprite", sprite)

	strike_ability = _make_ability("Quick Strike", &"Ability.Fist.QuickStrike", FIST_ITEM, &"Event.Attack.Melee", "Melee Swing", &"Cue.Unarmed.Melee", ATTACK_ANIMATION)
	arrow_ability = _make_ability("Bow Shot", &"Ability.Bow.Shot", BOW_ITEM, &"Event.Attack.Ranged", "Bow Release", &"Cue.Bow.Shot", "bow_draw_shoot")
	katana_ability = _make_ability("Katana Crescent", &"Ability.Katana.Crescent", KATANA_ITEM, &"Event.Attack.Melee", "Katana Crescent", &"Cue.Katana.Attack", "katana_attack_sheathe")
	ability_component.unlock_ability_by_resource(strike_ability)
	if not local_match:
		ability_component.unlock_ability_by_resource(arrow_ability)
	for animation_name in animation_names:
		var animation_ability := animation_abilities.get(animation_name) as ASAbility
		if animation_ability != null:
			ability_component.unlock_ability_by_resource(animation_ability)

	strike_damage = _make_damage("Arena Strike Damage", &"Effect.Damage.Unarmed", -12.0)
	arrow_damage = _make_damage("Bow Shot Damage", &"Effect.Damage.Arrow", -18.0)
	katana_damage = _make_damage("Katana Damage", &"Effect.Damage.Katana", -20.0)
	ability_component.ability_activated.connect(_on_component_ability_activated)
	ability_component.ability_failed.connect(_on_component_ability_failed)
	sprite.animation_finished.connect(func() -> void: animation_finished.emit())
	sprite.frame_changed.connect(func() -> void: attack_frame_changed.emit())


func _make_ability(
	ability_name: String,
	tag: StringName,
	item: DemoItemDefinition,
	event_tag: StringName,
	cue_name: String,
	cue_tag: StringName,
	animation_name: String
) -> ASAbility:
	var ability := ASAbility.new()
	ability.ability_name = ability_name
	ability.ability_tag = tag
	ability.cooldown_duration = item.cooldown
	ability.add_cost("Stamina", item.stamina_cost)
	ability.events_on_activate = [event_tag]
	var cue := ASCueAnimation.new()
	cue.cue_name = cue_name
	cue.cue_tag = cue_tag
	cue.node_name = &"CharacterSprite"
	cue.animation_name = animation_name
	ability.cues = [cue]
	return ability


func _make_damage(effect_name: String, effect_tag: StringName, magnitude: float) -> ASEffect:
	var effect := ASEffect.new()
	effect.effect_name = effect_name
	effect.effect_tag = effect_tag
	effect.duration_policy = 0
	effect.add_modifier(&"Health", 0, magnitude)
	return effect


func _on_component_ability_activated(spec: Object) -> void:
	ability_activated.emit(spec)


func _on_component_ability_failed(ability_name: StringName, reason: String) -> void:
	ability_failed.emit(ability_name, reason)


func play_demo_animation(animation_name: String, animation_catalog: Array[Dictionary]) -> void:
	if not sprite.sprite_frames.has_animation(animation_name):
		return
	if sprite.animation == animation_name and sprite.is_playing():
		return
	for entry: Dictionary in animation_catalog:
		if entry.get("name") == animation_name:
			sprite.position.y = 22.0 - float(entry.get("frame_height", 0.0))
			break
	sprite.play(animation_name)
	last_animation = animation_name


func update_demo_motion(
	delta: float,
	axis: float,
	jump_requested: bool,
	crouching: bool,
	attacking: bool,
	previewing: bool,
	equipped_item: DemoItemDefinition,
	minimum_x: float,
	maximum_x: float,
	animation_catalog: Array[Dictionary]
) -> void:
	var speed_factor := 0.5 if crouching or attacking else 1.0
	velocity.x = axis * WALK_SPEED * speed_factor
	if jump_requested and is_on_floor():
		velocity.y = JUMP_SPEED
		if not attacking:
			play_demo_animation("jump", animation_catalog)
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	move_and_slide()
	position.x = clampf(position.x, minimum_x, maximum_x)
	if is_on_floor() and not attacking:
		if crouching:
			play_demo_animation("crouch_walk" if absf(axis) > 0.1 else "bow_crouch_idle" if equipped_item != null and equipped_item.id == &"bow" else "crouch_idle", animation_catalog)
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
			play_demo_animation(move_animation, animation_catalog)
		elif not previewing:
			var idle_animation := "idle"
			if equipped_item != null and equipped_item.id in [&"katana", &"sword", &"bow"]:
				idle_animation = str(equipped_item.id) + "_idle"
			play_demo_animation(idle_animation, animation_catalog)


func regenerate_stamina(delta: float, interval: float, amount: float) -> void:
	_stamina_regen_elapsed += delta
	if _stamina_regen_elapsed < interval:
		return
	_stamina_regen_elapsed = 0.0
	var current := float(attribute_set.get_attribute_value("Stamina"))
	if current < MAX_STAMINA:
		attribute_set.set_attribute_base_value("Stamina", minf(MAX_STAMINA, current + amount))
