extends Area2D
class_name PrototypeProjectile

var target: Node2D
var travel_direction: Vector2 = Vector2.RIGHT
var speed: float = 560.0
var damage: int = 1
var time_left: float = 2.5


func _ready() -> void:
	add_to_group("projectiles")
	body_entered.connect(_on_body_entered)


func configure(start_position: Vector2, target_node: Node2D, hit_damage: int) -> void:
	global_position = start_position
	target = target_node
	damage = hit_damage
	if is_instance_valid(target_node):
		var dir := start_position.direction_to(target_node.global_position)
		if dir.length_squared() > 0.001:
			travel_direction = dir


func _physics_process(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0:
		queue_free()
		return
	if is_instance_valid(target):
		var desired := global_position.direction_to(target.global_position)
		if desired.length_squared() > 0.001:
			travel_direction = desired
	global_position += travel_direction * speed * delta
	if absf(global_position.x) > 980.0 or absf(global_position.y) > 680.0:
		queue_free()
		return
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies"):
		body.call("take_damage", damage)
		queue_free()


func _draw() -> void:
	draw_line(-travel_direction * 12.0, Vector2.ZERO, Color(1.0, 0.76, 0.32, 0.65), 4.5)
	draw_circle(Vector2.ZERO, 6.0, Color("fff1a8"))
	draw_circle(Vector2.ZERO, 3.0, Color("f29b38"))
