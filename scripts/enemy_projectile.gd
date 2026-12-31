extends Node2D
class_name PrototypeEnemyOrb

var target: Node2D
var velocity: Vector2 = Vector2.RIGHT * 185.0
var damage: int = 1
var orb_color: Color = Color("b968ff")
var time_left: float = 4.4
var phase: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("enemy_projectiles")


func configure(
	start_pos: Vector2,
	dir: Vector2,
	focus: Node2D,
	orb_speed: float = 185.0,
	hit_damage: int = 1,
	tint: Color = Color("b968ff")
) -> void:
	global_position = start_pos
	target = focus
	velocity = dir.normalized() * orb_speed
	damage = hit_damage
	orb_color = tint


func _physics_process(delta: float) -> void:
	time_left -= delta
	phase += delta * 9.0
	if time_left <= 0.0:
		remove_from_group("enemy_projectiles")
		queue_free()
		return
	global_position += velocity * delta
	if absf(global_position.x) > 965.0 or absf(global_position.y) > 665.0:
		remove_from_group("enemy_projectiles")
		queue_free()
		return

	# Blocked by tactical terrain pillars
	for pillar in get_tree().get_nodes_in_group("terrain_pillars"):
		if not is_instance_valid(pillar):
			continue
		var pnode := pillar as Node2D
		var pr := float(pillar.get("pillar_radius")) + 5.0
		if pnode != null and global_position.distance_squared_to(pnode.global_position) <= pr * pr:
			remove_from_group("enemy_projectiles")
			queue_free()
			return

	if is_instance_valid(target) and global_position.distance_squared_to(target.global_position) <= 17.5 * 17.5:
		target.call("take_damage", damage)
		remove_from_group("enemy_projectiles")
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var dir := velocity.normalized()
	var pulse := 1.0 + sin(phase) * 0.14
	draw_line(-dir * 14.0, Vector2.ZERO, Color(orb_color.r, orb_color.g, orb_color.b, 0.46), 5.0)
	draw_circle(Vector2.ZERO, 7.2 * pulse, Color(orb_color.r * 0.6, orb_color.g * 0.6, orb_color.b * 0.6, 0.54))
	draw_circle(Vector2.ZERO, 4.8 * pulse, orb_color)
	draw_circle(Vector2.ZERO, 2.2, Color.WHITE)
