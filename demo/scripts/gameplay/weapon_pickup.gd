extends Area2D

signal collected(item: DemoItemDefinition, player_index: int)

@export var item: DemoItemDefinition:
	set(value):
		if item == value:
			return
		if item != null and item.changed.is_connected(_update_display):
			item.changed.disconnect(_update_display)
		item = value
		if item != null:
			item.changed.connect(_update_display)
		_update_display()
@export var lifetime_seconds := 18.0

var _age := 0.0
var _glow: Polygon2D
var _icon: Sprite2D
var _velocity_y := 0.0
var _landed := false


func _ready() -> void:
	monitoring = true
	monitorable = true
	body_entered.connect(_on_body_entered)
	_glow = Polygon2D.new()
	_glow.polygon = PackedVector2Array([Vector2(0, -24), Vector2(18, 0), Vector2(0, 24), Vector2(-18, 0)])
	_glow.color = Color(0.12, 0.16, 0.2, 0.65)
	add_child(_glow)
	_icon = Sprite2D.new()
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_icon)
	_update_display()
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 30.0
	collision.shape = shape
	add_child(collision)


func _update_display() -> void:
	if not is_instance_valid(_icon):
		return
	_icon.texture = item.icon if item != null else null
	if _icon.texture != null:
		var texture_size := _icon.texture.get_size()
		_icon.scale = Vector2.ONE * (42.0 / maxf(texture_size.x, texture_size.y))


func _process(delta: float) -> void:
	_age += delta
	if not _landed:
		_velocity_y += 980.0 * delta
		var arena := get_parent()
		var landing_y := float(arena.find_drop_height(global_position.x, global_position.y)) if arena.has_method("find_drop_height") else 572.0
		position.y = minf(position.y + _velocity_y * delta, landing_y)
		if position.y >= landing_y:
			_landed = true
	else:
		position.y += sin(_age * 3.0) * 0.18
	_glow.rotation += delta * 0.45
	_glow.modulate.a = 0.82 + sin(_age * 4.0) * 0.14
	if _age >= lifetime_seconds:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if not body is CharacterBody2D or not body.has_meta("demo_player_index"):
		return
	if item == null:
		return
	collected.emit(item, int(body.get_meta("demo_player_index", 0)))
	queue_free()
