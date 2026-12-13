extends Area2D

signal hit(target: Node2D, attacker_index: int)

var attacker_index := -1
var arena: Node
var delivery: ASDelivery
var direction := Vector2.RIGHT
var speed := 0.0
var remaining_distance := 0.0
var _hit_ids: Dictionary = {}


func configure(owner_index: int, owner_component: ASComponent, payload: ASPackage, reach: float, projectile: bool, facing: Vector2, world: Node) -> void:
	attacker_index = owner_index
	arena = world
	direction = facing.normalized() if not facing.is_zero_approx() else Vector2.RIGHT
	collision_layer = 0
	collision_mask = 4
	monitorable = false
	monitoring = false
	var collision := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision == null:
		collision = CollisionShape2D.new()
		collision.name = "CollisionShape2D"
		add_child(collision)
	if collision.shape == null:
		var shape := RectangleShape2D.new()
		shape.size = Vector2(18.0, 12.0) if projectile else Vector2(reach, 24.0)
		collision.shape = shape
		if not projectile:
			collision.position = Vector2(reach * 0.5, -28.0)
	delivery = get_node_or_null("Delivery") as ASDelivery
	if delivery == null:
		delivery = ASDelivery.new()
		delivery.name = "Delivery"
		add_child(delivery)
	delivery.package = payload
	delivery.source_component = owner_component
	delivery.one_shot = projectile
	if projectile:
		speed = 650.0
		remaining_distance = reach


func trigger(duration: float = 0.15) -> void:
	_hit_ids.clear()
	delivery.activate(duration if speed == 0.0 else remaining_distance / speed)
	monitoring = true


func deactivate() -> void:
	if delivery != null:
		delivery.deactivate()
	monitoring = false


func _physics_process(delta: float) -> void:
	if delivery == null or not delivery.is_delivery_valid():
		if speed > 0.0:
			queue_free()
		elif monitoring:
			monitoring = false
		return
	if speed > 0.0:
		position += direction * speed * delta
	for hurtbox in get_overlapping_areas():
		if not hurtbox.is_in_group("fighter_hurtbox"):
			continue
		var body := hurtbox.get_parent() as Node2D
		if body == null or _hit_ids.has(body.get_instance_id()) or not arena.can_receive_delivery(attacker_index, body):
			continue
		_hit_ids[body.get_instance_id()] = true
		delivery.deliver(body)
		hit.emit(body, attacker_index)
		if speed > 0.0:
			queue_free()
			return
