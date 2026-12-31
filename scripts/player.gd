extends CharacterBody2D
class_name PrototypePlayer

signal health_changed(current: int, maximum: int)
signal storm_triggered(world_position: Vector2, radius: float, hit_count: int)

const PROJECTILE_SCENE: PackedScene = preload("res://scenes/projectile.tscn")

const BASE_MOVE_SPEED: float = 245.0
const BASE_ATTACK_RANGE: float = 430.0
const BASE_ATTACK_COOLDOWN: float = 0.72
const BASE_PROJECTILE_DAMAGE: int = 1
const BASE_MAX_HEALTH: int = 8

const STORM_BASE_RANGE: float = 132.0
const STORM_BASE_COOLDOWN: float = 4.8
const STORM_BASE_DAMAGE: int = 1
const STORM_EFFECT_DURATION: float = 0.38

@export var move_speed: float = BASE_MOVE_SPEED
@export var attack_range: float = BASE_ATTACK_RANGE
@export var attack_cooldown: float = BASE_ATTACK_COOLDOWN
@export var projectile_damage: int = BASE_PROJECTILE_DAMAGE
@export var max_health: int = BASE_MAX_HEALTH

var health: int = BASE_MAX_HEALTH
var controls_enabled: bool = false
var move_override: Vector2 = Vector2.ZERO
var attack_timer: float = 0.0
var invulnerability_timer: float = 0.0
var storm_skill_range: float = STORM_BASE_RANGE
var storm_skill_cooldown: float = STORM_BASE_COOLDOWN
var storm_skill_damage: int = STORM_BASE_DAMAGE
var storm_skill_timer: float = 0.0
var storm_effect_timer: float = 0.0


func _ready() -> void:
	add_to_group("player")
	health = max_health


func _physics_process(delta: float) -> void:
	if not controls_enabled:
		velocity = Vector2.ZERO
		return

	attack_timer = maxf(attack_timer - delta, 0.0)
	invulnerability_timer = maxf(invulnerability_timer - delta, 0.0)
	storm_skill_timer = maxf(storm_skill_timer - delta, 0.0)
	storm_effect_timer = maxf(storm_effect_timer - delta, 0.0)

	var direction := move_override
	if direction == Vector2.ZERO:
		direction.x = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		direction.y = float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	if direction.length_squared() > 1.0:
		direction = direction.normalized()

	velocity = direction * move_speed
	move_and_slide()
	global_position.x = clampf(global_position.x, -920.0, 920.0)
	global_position.y = clampf(global_position.y, -620.0, 620.0)
	_try_auto_attack()
	_try_summer_storm()
	queue_redraw()


func reset_for_run() -> void:
	max_health = BASE_MAX_HEALTH
	move_speed = BASE_MOVE_SPEED
	attack_range = BASE_ATTACK_RANGE
	attack_cooldown = BASE_ATTACK_COOLDOWN
	projectile_damage = BASE_PROJECTILE_DAMAGE
	health = max_health
	global_position = Vector2.ZERO
	move_override = Vector2.ZERO
	attack_timer = 0.0
	invulnerability_timer = 0.0
	storm_skill_range = STORM_BASE_RANGE
	storm_skill_cooldown = STORM_BASE_COOLDOWN
	storm_skill_damage = STORM_BASE_DAMAGE
	storm_skill_timer = 0.0
	storm_effect_timer = 0.0
	health_changed.emit(health, max_health)
	queue_redraw()


func take_damage(amount: int) -> void:
	if invulnerability_timer > 0.0 or health <= 0:
		return
	health = maxi(health - amount, 0)
	invulnerability_timer = 0.65
	health_changed.emit(health, max_health)
	queue_redraw()


func apply_upgrade(upgrade_id: String) -> void:
	match upgrade_id:
		"faster_attack":
			attack_cooldown = maxf(attack_cooldown * 0.84, 0.28)
		"stronger_attack":
			projectile_damage += 1
		"storm_wider":
			storm_skill_range += 24.0
		"storm_stronger":
			storm_skill_damage += 1
		"more_health":
			max_health += 2
			health = mini(health + 2, max_health)
			health_changed.emit(health, max_health)
		"faster_move":
			move_speed *= 1.12
	queue_redraw()


func _try_auto_attack() -> void:
	if attack_timer > 0.0:
		return
	var target: Node2D = null
	var best_distance_squared := attack_range * attack_range
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate):
			continue
		var enemy := candidate as Node2D
		if enemy == null:
			continue
		var distance_squared := global_position.distance_squared_to(enemy.global_position)
		if distance_squared < best_distance_squared:
			best_distance_squared = distance_squared
			target = enemy

	if target == null:
		return
	var projectile := PROJECTILE_SCENE.instantiate() as PrototypeProjectile
	get_parent().add_child(projectile)
	projectile.configure(global_position, target, projectile_damage)
	attack_timer = attack_cooldown


func _try_summer_storm() -> void:
	if storm_skill_timer > 0.0:
		return

	var hit_count := 0
	var range_squared := storm_skill_range * storm_skill_range
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate):
			continue
		var enemy := candidate as Node2D
		if enemy == null or global_position.distance_squared_to(enemy.global_position) > range_squared:
			continue
		enemy.call("take_damage", storm_skill_damage)
		hit_count += 1

	if hit_count <= 0:
		return
	storm_skill_timer = storm_skill_cooldown
	storm_effect_timer = STORM_EFFECT_DURATION
	storm_triggered.emit(global_position, storm_skill_range, hit_count)


func _draw() -> void:
	if controls_enabled and storm_skill_timer <= 0.0:
		draw_arc(Vector2.ZERO, storm_skill_range, 0.0, TAU, 56, Color(0.62, 0.86, 1.0, 0.16), 1.5, true)

	if storm_effect_timer > 0.0:
		var progress := clampf(1.0 - storm_effect_timer / STORM_EFFECT_DURATION, 0.0, 1.0)
		var radius := lerpf(26.0, storm_skill_range, ease(progress, 0.45))
		var alpha := 1.0 - progress * 0.72
		draw_circle(Vector2.ZERO, radius, Color(0.56, 0.82, 1.0, (1.0 - progress) * 0.18))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 56, Color(0.76, 0.92, 1.0, alpha), 3.6, true)
		draw_arc(Vector2.ZERO, maxf(radius * 0.72, 18.0), 0.0, TAU, 48, Color(0.92, 0.98, 1.0, alpha * 0.65), 1.8, true)
		for slash_index in range(8):
			var base_angle := TAU * float(slash_index) / 8.0 + progress * 0.75
			var inner := Vector2.RIGHT.rotated(base_angle - 0.16) * 20.0
			var outer := Vector2.RIGHT.rotated(base_angle + 0.14) * radius
			draw_line(inner, outer, Color(0.85, 0.95, 1.0, alpha), 2.4)

	var body_color := Color("8c62c9")
	if invulnerability_timer > 0.0 and int(invulnerability_timer * 18.0) % 2 == 0:
		body_color = Color("f3d8ff")
	draw_circle(Vector2.ZERO, 15.0, Color("241d35"))
	draw_circle(Vector2.ZERO, 12.0, body_color)
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -7), Vector2(-17, -19), Vector2(-4, -14)]), Color("d5b86f"))
	draw_colored_polygon(PackedVector2Array([Vector2(10, -7), Vector2(17, -19), Vector2(4, -14)]), Color("d5b86f"))
	draw_circle(Vector2(-4, -2), 1.8, Color.WHITE)
	draw_circle(Vector2(4, -2), 1.8, Color.WHITE)
	draw_line(Vector2(-3, 5), Vector2(3, 5), Color("241d35"), 1.5)
