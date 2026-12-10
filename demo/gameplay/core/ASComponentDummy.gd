extends Node
## ASComponent wrapper for dummies - integrates Ability System with dummy combat
## Manages ability activation, effects, and ability-based damage scaling

class_name ASComponentDummy

var owner_node: Node = null
var container: ASContainer = null
var attribute_set: ASAttributeSet = null
var ability_system: ASComponent

# Signal compatibility
signal tag_changed(tag: StringName, added: bool)
signal ability_activated(ability: ASAbility)
signal ability_deactivated(ability: ASAbility)

func _ready() -> void:
	owner_node = get_parent()
	ability_system = ASComponent.new()
	add_child(ability_system)
	print("[ASComponentDummy] Initialized for %s" % owner_node.name)

## Get ability power from attributes
func get_power() -> float:
	if ability_system:
		return ability_system.get_attribute_value_by_tag(&"attack_power")
	return 1.0

## Get defense from attributes
func get_defense() -> float:
	if ability_system:
		return ability_system.get_attribute_value_by_tag(&"defense")
	return 0.0

## Apply damage and trigger effects
func take_damage(amount: float) -> void:
	"""Handle damage taken"""
	if owner_node and owner_node.has_method("take_damage"):
		owner_node.take_damage(amount)

## Apply an effect by tag
func apply_effect(effect_tag: String) -> void:
	"""Apply ability effect by tag"""
	if ability_system:
		ability_system.try_activate_effect_by_tag(StringName(effect_tag))

## Get current tags (for compatibility)
func get_tags() -> Array:
	var tags: Array = []
	if container:
		for ability in container.get_abilities():
			if ability:
				tags.append_array(ability.get_activation_owned_tags())
	return tags

## Check if has tag
func has_tag(tag: StringName) -> bool:
	return ability_system.has_tag(tag) if ability_system else false

## Add tag (compatibility - actual tagging handled by abilities)
func add_tag(tag: StringName) -> void:
	pass

## Remove tag (compatibility)
func remove_tag(tag: StringName) -> void:
	pass

## Try activate ability by tag
func try_activate_ability_by_tag(tag: StringName) -> bool:
	if not ability_system:
		return false
	var activated := ability_system.try_activate_ability_by_tag(tag)
	if activated:
		if container:
			for ability in container.get_abilities():
				if ability and ability.get_ability_tag() == tag:
					ability_activated.emit(ability)
					break
	return activated

## Get attribute value
func get_attribute_value_by_tag(tag: StringName) -> float:
	return ability_system.get_attribute_value_by_tag(tag) if ability_system else 0.0

## Set attribute value
func set_attribute_base_value_by_tag(tag: StringName, value: float) -> void:
	if ability_system:
		ability_system.set_attribute_base_value_by_tag(tag, value)

## Register node (for ASDelivery integration)
func register_node(tag: StringName, node: Node) -> void:
	pass

## Apply container (for ability system)
func apply_container(new_container: ASContainer) -> void:
	container = new_container
	if container:
		ability_system.apply_container(container)
		attribute_set = container.get_attribute_set()
		print("[ASComponentDummy] Container applied with %d abilities" % container.get_abilities().size())

## Unlock ability by resource
func unlock_ability_by_resource(ability: ASAbility) -> void:
	if ability_system and ability:
		ability_system.unlock_ability_by_resource(ability)

## Is ability active
func is_ability_active(tag: StringName) -> bool:
	return ability_system.is_ability_active(tag) if ability_system else false

## Cancel ability by tag
func cancel_ability_by_tag(tag: StringName) -> void:
	if ability_system:
		ability_system.cancel_ability_by_tag(tag)

## Apply effect by tag
func apply_effect_by_tag(tag: StringName) -> void:
	apply_effect(String(tag))

## Perform ability by name
func perform_ability(ability_name: String) -> bool:
	if container and ability_system:
		for ability in container.get_abilities():
			if ability and ability.get_ability_name() == ability_name:
				var activated := ability_system.try_activate_ability_by_resource(ability)
				if activated:
					ability_activated.emit(ability)
				return activated
	return false

## Get or create attribute set
func _setup_attributes() -> void:
	if not attribute_set:
		attribute_set = ASAttributeSet.new()
		if ability_system:
			ability_system.add_attribute_set(attribute_set)
		# Initialize basic attributes
		if ability_system:
			ability_system.set_attribute_base_value_by_tag(&"attack_power", 2.0)
			ability_system.set_attribute_base_value_by_tag(&"defense", 0.0)
