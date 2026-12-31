extends CharacterBody2D
class_name PrototypePlayer

signal health_changed(current: int, maximum: int)

const PROJECTILE_SCENE: PackedScene = preload("res://scenes/projectile.tscn")

const STORM_BASE_RANGE: float = 132.0
const STORM_BASE_COOLDOWN: float = 4.8
const STORM_BASE_DAMAGE: int = 1
const STORM_EFFECT_DURATION: float = 0.34

@export var move_speed: float = 245.0
@export var attack_range: float = 430.0
@export var attack_cooldown: float = 0.72
@export var projectile_damage: int = 1
@export var max_health: int = 8

var health: int = 8
var controls_enabled: bool = false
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
	var direction := Vector2.ZERO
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
	health = max_health
	global_position = Vector2.ZERO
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
	get_tree().current_scene.add_child(projectile)
	projectile.configure(global_position, target, projectile_damage)
	attack_timer = attack_cooldown


func _try_summer_storm() -> void:
	if storm_skill_timer > 0.0:
		return

	var hit_anything := false
	var range_squared := storm_skill_range * storm_skill_range
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate):
			continue
		var enemy := candidate as Node2D
		if enemy == null or global_position.distance_squared_to(enemy.global_position) > range_squared:
			continue
		enemy.call("take_damage", storm_skill_damage)
		hit_anything = true

	if not hit_anything:
		return
	storm_skill_timer = storm_skill_cooldown
	storm_effect_timer = STORM_EFFECT_DURATION


func _draw() -> void:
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
	if storm_effect_timer > 0.0:
		var progress := 1.0 - storm_effect_timer / STORM_EFFECT_DURATION
		var radius := lerpf(24.0, storm_skill_range, progress)
		var effect_color := Color(0.72, 0.88, 1.0, 1.0 - progress * 0.65)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, effect_color, 3.0, true)
		for slash_index in range(8):
			var angle := TAU * float(slash_index) / 8.0 + progress * 0.55
			var direction := Vector2.RIGHT.rotated(angle)
			draw_line(direction * 18.0, direction * radius, effect_color, 2.0)
