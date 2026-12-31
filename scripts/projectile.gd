extends Area2D
class_name PrototypeProjectile

var target: Node2D
var travel_direction: Vector2 = Vector2.RIGHT
var speed: float = 610.0
var damage: int = 2
var pierce_left: int = 1
var knockback_force: float = 155.0
var time_left: float = 2.2
var hit_targets: Dictionary = {}


func _ready() -> void:
	add_to_group("projectiles")
	body_entered.connect(_on_body_entered)


func configure(start_position: Vector2, target_node: Node2D, hit_damage: int, pierce_count: int = 1, bolt_speed: float = 610.0) -> void:
	global_position = start_position
	target = target_node
	damage = hit_damage
	pierce_left = maxi(pierce_count, 1)
	speed = bolt_speed
	if is_instance_valid(target_node):
		var dir := start_position.direction_to(target_node.global_position)
		if dir.length_squared() > 0.001:
			travel_direction = dir
	rotation = travel_direction.angle()


func _physics_process(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0:
		queue_free()
		return
	if is_instance_valid(target) and hit_targets.is_empty():
		var desired := global_position.direction_to(target.global_position)
		if desired.length_squared() > 0.001:
			travel_direction = travel_direction.slerp(desired, minf(delta * 10.0, 1.0)).normalized()
	rotation = travel_direction.angle()
	global_position += travel_direction * speed * delta
	if absf(global_position.x) > 980.0 or absf(global_position.y) > 680.0:
		queue_free()
		return
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("enemies"):
		return
	var id := body.get_instance_id()
	if hit_targets.has(id):
		return
	hit_targets[id] = true
	body.call("take_damage", damage, travel_direction * knockback_force, "anmie")
	pierce_left -= 1
	if pierce_left <= 0:
		queue_free()


func _draw() -> void:
	# Dark-crimson Anmie crescent sword-qi wave oriented along +X (rotated via Node2D.rotation)
	draw_line(Vector2(-22.0, 0.0), Vector2(4.0, 0.0), Color(0.82, 0.14, 0.28, 0.48), 5.5)
	draw_arc(Vector2(-3.0, 0.0), 11.5, -1.08, 1.08, 18, Color("220914"), 5.5, true)
	draw_arc(Vector2(-2.0, 0.0), 11.5, -1.02, 1.02, 18, Color("f03250"), 3.2, true)
	draw_arc(Vector2(-1.0, 0.0), 11.5, -0.72, 0.72, 14, Color("ffd2dc"), 1.6, true)
