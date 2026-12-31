extends CharacterBody2D
class_name PrototypeEnemy

signal defeated(world_position: Vector2, experience_value: int)

enum MovementPattern { CHASER, CHARGER }

const CONTACT_DAMAGE_RANGE: float = 28.5
const SEPARATION_RADIUS: float = 26.0
const SEPARATION_STRENGTH: float = 115.0
const ARENA_HALF_WIDTH: float = 922.0
const ARENA_HALF_HEIGHT: float = 622.0

const CHARGE_TRIGGER_RANGE: float = 360.0
const CHARGE_WINDUP_DURATION: float = 0.58
const CHARGE_DURATION: float = 0.42
const CHARGE_SPEED_MULTIPLIER: float = 2.85
const CHARGE_COOLDOWN: float = 2.7

var target: Node2D
var move_speed: float = 72.0
var max_health: int = 1
var health: int = 1
var touch_timer: float = 0.0
var movement_pattern: int = MovementPattern.CHASER
var dash_cooldown_timer: float = 0.0
var dash_windup_timer: float = 0.0
var dash_duration_timer: float = 0.0
var dash_direction: Vector2 = Vector2.RIGHT
var is_dashing: bool = false
var hit_flash_timer: float = 0.0


func _ready() -> void:
	add_to_group("enemies")


func configure(focus: Node2D, speed: float, hit_points: int, pattern: int = MovementPattern.CHASER) -> void:
	target = focus
	move_speed = speed
	max_health = maxi(hit_points, 1)
	health = max_health
	movement_pattern = pattern
	dash_cooldown_timer = randf_range(0.8, 1.5) if movement_pattern == MovementPattern.CHARGER else 0.0


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	touch_timer = maxf(touch_timer - delta, 0.0)
	hit_flash_timer = maxf(hit_flash_timer - delta, 0.0)
	if movement_pattern == MovementPattern.CHARGER:
		_process_charger(delta)
	else:
		_chase_target()
	_clamp_to_arena()
	if _is_touching_target() and touch_timer <= 0.0:
		target.call("take_damage", 1)
		touch_timer = 0.7
	queue_redraw()


func _process_charger(delta: float) -> void:
	if dash_windup_timer > 0.0:
		dash_windup_timer = maxf(dash_windup_timer - delta, 0.0)
		velocity = Vector2.ZERO
		if dash_windup_timer <= 0.0:
			is_dashing = true
			dash_duration_timer = CHARGE_DURATION
		return

	if is_dashing:
		velocity = dash_direction * move_speed * CHARGE_SPEED_MULTIPLIER
		move_and_slide()
		dash_duration_timer -= delta
		if dash_duration_timer <= 0.0:
			is_dashing = false
			dash_cooldown_timer = CHARGE_COOLDOWN
		return

	dash_cooldown_timer = maxf(dash_cooldown_timer - delta, 0.0)
	var distance := global_position.distance_to(target.global_position)
	if dash_cooldown_timer <= 0.0 and distance <= CHARGE_TRIGGER_RANGE and distance > 36.0:
		dash_direction = global_position.direction_to(target.global_position)
		dash_windup_timer = CHARGE_WINDUP_DURATION
		velocity = Vector2.ZERO
		return
	_chase_target()


func _chase_target() -> void:
	var direction := global_position.direction_to(target.global_position)
	velocity = direction * move_speed + _compute_separation()
	move_and_slide()


func _compute_separation() -> Vector2:
	var push := Vector2.ZERO
	var radius_sq := SEPARATION_RADIUS * SEPARATION_RADIUS
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if candidate == self or not is_instance_valid(candidate):
			continue
		var other := candidate as Node2D
		if other == null:
			continue
		var offset := global_position - other.global_position
		var dist_sq := offset.length_squared()
		if dist_sq > 0.001 and dist_sq < radius_sq:
			var dist := sqrt(dist_sq)
			push += (offset / dist) * ((SEPARATION_RADIUS - dist) / SEPARATION_RADIUS)
	return push * SEPARATION_STRENGTH


func _clamp_to_arena() -> void:
	global_position.x = clampf(global_position.x, -ARENA_HALF_WIDTH, ARENA_HALF_WIDTH)
	global_position.y = clampf(global_position.y, -ARENA_HALF_HEIGHT, ARENA_HALF_HEIGHT)


func _is_touching_target() -> bool:
	if global_position.distance_squared_to(target.global_position) <= CONTACT_DAMAGE_RANGE * CONTACT_DAMAGE_RANGE:
		return true
	for i in range(get_slide_collision_count()):
		var collision := get_slide_collision(i)
		if collision != null and collision.get_collider() == target:
			return true
	return false


func take_damage(amount: int) -> void:
	health -= amount
	if health <= 0:
		defeated.emit(global_position, 1)
		queue_free()
	else:
		hit_flash_timer = 0.14
		queue_redraw()


func _draw() -> void:
	if dash_windup_timer > 0.0:
		var progress := clampf(1.0 - dash_windup_timer / CHARGE_WINDUP_DURATION, 0.0, 1.0)
		var dash_distance := move_speed * CHARGE_SPEED_MULTIPLIER * CHARGE_DURATION
		var end_point := dash_direction * dash_distance
		var fill_point := dash_direction * (dash_distance * progress)
		var side := dash_direction.orthogonal()
		draw_line(Vector2.ZERO, end_point, Color(1.0, 0.62, 0.25, 0.28), 16.0)
		draw_line(Vector2.ZERO, end_point, Color(1.0, 0.76, 0.42, 0.55), 2.5)
		draw_line(Vector2.ZERO, fill_point, Color(1.0, 0.82, 0.46, 0.92), 5.0)
		draw_colored_polygon(
			PackedVector2Array([
				end_point + dash_direction * 8.0,
				end_point - dash_direction * 8.0 + side * 8.0,
				end_point - dash_direction * 8.0 - side * 8.0,
			]),
			Color(1.0, 0.78, 0.38, 0.88)
		)
		draw_arc(Vector2.ZERO, 17.5 + sin(progress * PI) * 2.0, 0.0, TAU, 32, Color("ffbf72"), 2.2, true)
	elif is_dashing:
		draw_line(-dash_direction * 10.0, -dash_direction * 52.0, Color(1.0, 0.78, 0.42, 0.72), 9.0)
		draw_line(-dash_direction * 8.0, -dash_direction * 36.0, Color(1.0, 0.94, 0.78, 0.9), 3.5)

	if movement_pattern == MovementPattern.CHARGER:
		draw_colored_polygon(PackedVector2Array([Vector2(-9, -8), Vector2(-17, -16), Vector2(-3, -13)]), Color("ffd089"))
		draw_colored_polygon(PackedVector2Array([Vector2(9, -8), Vector2(17, -16), Vector2(3, -13)]), Color("ffd089"))

	draw_circle(Vector2.ZERO, 14.0, Color("3c2430"))
	var body_color := Color("d45763")
	if movement_pattern == MovementPattern.CHARGER:
		body_color = Color("ef8d42")
	if hit_flash_timer > 0.0:
		body_color = Color("fff4e4")
	draw_circle(Vector2.ZERO, 11.2, body_color)
	if max_health > 1 and health > 1:
		draw_arc(Vector2.ZERO, 14.8, 0.0, TAU, 28, Color("f6c97b"), 2.0, true)
	draw_circle(Vector2(-4, -2), 1.8, Color("fff0dc"))
	draw_circle(Vector2(4, -2), 1.8, Color("fff0dc"))
	draw_line(Vector2(-3, 5), Vector2(3, 5), Color("3c2430"), 1.6)
