class_name FighterItemDefinition
extends Resource

@export var id: StringName
@export var display_name: String = ""
@export var icon: Texture2D
@export var damage: float = 0.0
@export var stamina_cost: float = 0.0
@export var cooldown: float = 0.0
@export var attack_range: float = 0.0
@export var animation: StringName
@export_range(0.0, 1.0, 0.05) var impact_frame_fraction: float = 0.5
@export var bleed_damage: float = 0.0
@export var bleed_duration: float = 0.0
@export var bleed_period: float = 1.0
