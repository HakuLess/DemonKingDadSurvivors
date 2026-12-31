extends Area2D
class_name PrototypeProjectile

var target: Node2D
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


func _physics_process(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0 or not is_instance_valid(target):
		queue_free()
		return
	global_position += global_position.direction_to(target.global_position) * speed * delta


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies"):
		body.call("take_damage", damage)
		queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 6.0, Color("fff1a8"))
	draw_circle(Vector2.ZERO, 3.0, Color("f29b38"))
