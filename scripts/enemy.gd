extends CharacterBody2D
class_name PrototypeEnemy

signal defeated(world_position: Vector2, experience_value: int)

enum MovementPattern { CHASER, CHARGER }

const CHARGE_TRIGGER_RANGE: float = 380.0
const CHARGE_WINDUP_DURATION: float = 0.55
const CHARGE_DURATION: float = 0.42
const CHARGE_SPEED_MULTIPLIER: float = 2.8
const CHARGE_COOLDOWN: float = 2.7

var target: Node2D
var move_speed: float = 72.0
var health: int = 1
var touch_timer: float = 0.0
var movement_pattern: int = MovementPattern.CHASER
var dash_cooldown_timer: float = 0.0
var dash_windup_timer: float = 0.0
var dash_duration_timer: float = 0.0
var dash_direction: Vector2 = Vector2.ZERO
var is_dashing: bool = false
var hit_flash_timer: float = 0.0


func _ready() -> void:
	add_to_group("enemies")


func configure(focus: Node2D, speed: float, hit_points: int, pattern: int = MovementPattern.CHASER) -> void:
	target = focus
	move_speed = speed
	health = hit_points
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
	if global_position.distance_squared_to(target.global_position) < 625.0 and touch_timer <= 0.0:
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
	var direction := global_position.direction_to(target.global_position)
	if dash_cooldown_timer <= 0.0 and global_position.distance_to(target.global_position) <= CHARGE_TRIGGER_RANGE:
		dash_direction = direction
		dash_windup_timer = CHARGE_WINDUP_DURATION
		velocity = Vector2.ZERO
		return
	_chase_target()


func _chase_target() -> void:
	var direction := global_position.direction_to(target.global_position)
	velocity = direction * move_speed
	move_and_slide()


func take_damage(amount: int) -> void:
	health -= amount
	if health <= 0:
		defeated.emit(global_position, 1)
		queue_free()
	else:
		hit_flash_timer = 0.12
		queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 14.0, Color("412a35"))
	var body_color := Color("ce5863")
	if movement_pattern == MovementPattern.CHARGER:
		body_color = Color("e88b45")
	if hit_flash_timer > 0.0:
		body_color = Color("fff0dc")
	draw_circle(Vector2.ZERO, 11.0, body_color)
	draw_circle(Vector2(-4, -2), 1.8, Color("fff0dc"))
	draw_circle(Vector2(4, -2), 1.8, Color("fff0dc"))
	draw_line(Vector2(-3, 5), Vector2(3, 5), Color("412a35"), 1.5)
	if dash_windup_timer > 0.0:
		draw_line(Vector2.ZERO, dash_direction * 68.0, Color("ffbf72"), 4.0)
		draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 32, Color("ffbf72"), 2.0, true)
	elif is_dashing:
		draw_line(-dash_direction * 12.0, -dash_direction * 46.0, Color(1.0, 0.83, 0.58, 0.8), 4.0)
