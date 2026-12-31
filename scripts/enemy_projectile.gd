extends Node2D
class_name PrototypeEnemyOrb

var target: Node2D
var velocity: Vector2 = Vector2.RIGHT * 185.0
var damage: int = 1
var time_left: float = 4.2
var phase: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("enemy_projectiles")


func configure(start_pos: Vector2, dir: Vector2, focus: Node2D, orb_speed: float = 185.0, hit_damage: int = 1) -> void:
	global_position = start_pos
	target = focus
	velocity = dir.normalized() * orb_speed
	damage = hit_damage


func _physics_process(delta: float) -> void:
	time_left -= delta
	phase += delta * 9.0
	if time_left <= 0.0:
		queue_free()
		return
	global_position += velocity * delta
	if absf(global_position.x) > 965.0 or absf(global_position.y) > 665.0:
		queue_free()
		return
	if is_instance_valid(target) and global_position.distance_squared_to(target.global_position) <= 17.5 * 17.5:
		target.call("take_damage", damage)
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var dir := velocity.normalized()
	var pulse := 1.0 + sin(phase) * 0.14
	draw_line(-dir * 14.0, Vector2.ZERO, Color(0.68, 0.34, 0.96, 0.48), 5.0)
	draw_circle(Vector2.ZERO, 7.2 * pulse, Color(0.45, 0.16, 0.72, 0.52))
	draw_circle(Vector2.ZERO, 4.8 * pulse, Color("b968ff"))
	draw_circle(Vector2.ZERO, 2.2, Color("f6e6ff"))
