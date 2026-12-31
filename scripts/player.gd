extends CharacterBody2D
class_name PrototypePlayer

signal health_changed(current: int, maximum: int)
signal storm_triggered(world_position: Vector2, radius: float, hit_count: int)

const PROJECTILE_SCENE: PackedScene = preload("res://scenes/projectile.tscn")

const BASE_MOVE_SPEED: float = 248.0
const BASE_ATTACK_RANGE: float = 445.0
const BASE_ATTACK_COOLDOWN: float = 0.70
const BASE_PROJECTILE_DAMAGE: int = 2
const BASE_PROJECTILE_PIERCE: int = 1
const BASE_PROJECTILE_SPEED: float = 610.0
const BASE_MAX_HEALTH: int = 10

const STORM_BASE_RANGE: float = 136.0
const STORM_BASE_COOLDOWN: float = 4.6
const STORM_BASE_DAMAGE: int = 3
const STORM_BASE_KNOCKBACK: float = 310.0
const STORM_EFFECT_DURATION: float = 0.42

const CHONGMING_ORBIT_RADIUS: float = 76.0
const CHONGMING_HIT_RADIUS: float = 21.0
const CHONGMING_TICK_COOLDOWN: float = 0.36

@export var move_speed: float = BASE_MOVE_SPEED
@export var attack_range: float = BASE_ATTACK_RANGE
@export var attack_cooldown: float = BASE_ATTACK_COOLDOWN
@export var projectile_damage: int = BASE_PROJECTILE_DAMAGE
@export var max_health: int = BASE_MAX_HEALTH

var projectile_pierce: int = BASE_PROJECTILE_PIERCE
var projectile_speed: float = BASE_PROJECTILE_SPEED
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

# Second Sword: Chongming (orbiting phantom blades)
var chongming_blade_count: int = 0
var chongming_damage: int = 1
var chongming_spin_speed: float = 3.9
var chongming_angle: float = 0.0
var chongming_hit_cooldowns: Dictionary = {}

# Novel visual state & upgrade levels
var skill_levels: Dictionary = {}
var aim_direction: Vector2 = Vector2.RIGHT
var facing_x: float = 1.0
var walk_phase: float = 0.0
var sword_swing_timer: float = 0.0


func _ready() -> void:
	add_to_group("player")
	reset_for_run()


func _physics_process(delta: float) -> void:
	if not controls_enabled:
		velocity = Vector2.ZERO
		return

	attack_timer = maxf(attack_timer - delta, 0.0)
	invulnerability_timer = maxf(invulnerability_timer - delta, 0.0)
	storm_skill_timer = maxf(storm_skill_timer - delta, 0.0)
	storm_effect_timer = maxf(storm_effect_timer - delta, 0.0)
	sword_swing_timer = maxf(sword_swing_timer - delta, 0.0)

	var direction := move_override
	if direction == Vector2.ZERO:
		direction.x = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		direction.y = float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	if direction.length_squared() > 1.0:
		direction = direction.normalized()

	if absf(direction.x) > 0.05:
		facing_x = signf(direction.x)
	if direction.length_squared() > 0.01:
		walk_phase += delta * 11.0

	velocity = direction * move_speed
	move_and_slide()
	global_position.x = clampf(global_position.x, -920.0, 920.0)
	global_position.y = clampf(global_position.y, -620.0, 620.0)
	_try_auto_attack()
	_process_chongming(delta)
	_try_summer_storm()
	queue_redraw()


func reset_for_run() -> void:
	max_health = BASE_MAX_HEALTH
	move_speed = BASE_MOVE_SPEED
	attack_range = BASE_ATTACK_RANGE
	attack_cooldown = BASE_ATTACK_COOLDOWN
	projectile_damage = BASE_PROJECTILE_DAMAGE
	projectile_pierce = BASE_PROJECTILE_PIERCE
	projectile_speed = BASE_PROJECTILE_SPEED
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
	chongming_blade_count = 0
	chongming_damage = 1
	chongming_spin_speed = 3.9
	chongming_angle = 0.0
	chongming_hit_cooldowns.clear()
	skill_levels = {
		"anmie_damage": 1,
		"jian_shang": 0,
		"chongming": 0,
		"storm_wider": 1,
		"storm_stronger": 1,
		"guardian_bread": 0,
		"snow_step": 0,
	}
	aim_direction = Vector2.RIGHT
	facing_x = 1.0
	walk_phase = 0.0
	sword_swing_timer = 0.0
	health_changed.emit(health, max_health)
	queue_redraw()


func get_skill_level(upgrade_id: String) -> int:
	return int(skill_levels.get(upgrade_id, 0))


func take_damage(amount: int) -> void:
	if invulnerability_timer > 0.0 or health <= 0:
		return
	health = maxi(health - amount, 0)
	invulnerability_timer = 0.68
	health_changed.emit(health, max_health)
	queue_redraw()


func apply_upgrade(upgrade_id: String) -> void:
	skill_levels[upgrade_id] = get_skill_level(upgrade_id) + 1
	match upgrade_id:
		"jian_shang", "faster_attack":
			attack_cooldown = maxf(attack_cooldown * 0.83, 0.24)
			projectile_speed += 45.0
			if get_skill_level("jian_shang") % 2 == 1:
				projectile_pierce += 1
		"anmie_damage", "stronger_attack":
			projectile_damage += 1
		"chongming":
			if chongming_blade_count == 0:
				chongming_blade_count = 2
			else:
				chongming_blade_count = mini(chongming_blade_count + 1, 6)
				chongming_spin_speed += 0.45
				if get_skill_level("chongming") >= 3:
					chongming_damage += 1
		"storm_wider":
			storm_skill_range += 26.0
			storm_skill_cooldown = maxf(storm_skill_cooldown * 0.94, 2.8)
		"storm_stronger":
			storm_skill_damage += 2
		"guardian_bread", "more_health":
			max_health += 3
			health = mini(health + 3, max_health)
			health_changed.emit(health, max_health)
		"snow_step", "faster_move":
			move_speed *= 1.13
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
	aim_direction = global_position.direction_to(target.global_position)
	if absf(aim_direction.x) > 0.1:
		facing_x = signf(aim_direction.x)
	sword_swing_timer = 0.22
	var projectile := PROJECTILE_SCENE.instantiate() as PrototypeProjectile
	get_parent().add_child(projectile)
	projectile.configure(global_position + aim_direction * 14.0, target, projectile_damage, projectile_pierce, projectile_speed)
	attack_timer = attack_cooldown


func _process_chongming(delta: float) -> void:
	if chongming_blade_count <= 0:
		return
	chongming_angle = fmod(chongming_angle + chongming_spin_speed * delta, TAU)

	var expired: Array = []
	for key in chongming_hit_cooldowns.keys():
		var left := float(chongming_hit_cooldowns[key]) - delta
		if left <= 0.0:
			expired.append(key)
		else:
			chongming_hit_cooldowns[key] = left
	for key in expired:
		chongming_hit_cooldowns.erase(key)

	var hit_sq := CHONGMING_HIT_RADIUS * CHONGMING_HIT_RADIUS
	var blades := _get_chongming_positions()
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate):
			continue
		var enemy := candidate as Node2D
		if enemy == null:
			continue
		var id := enemy.get_instance_id()
		if chongming_hit_cooldowns.has(id):
			continue
		for blade_world in blades:
			if blade_world.distance_squared_to(enemy.global_position) <= hit_sq:
				var push_dir := global_position.direction_to(enemy.global_position)
				enemy.call("take_damage", chongming_damage, push_dir * 95.0, "chongming")
				chongming_hit_cooldowns[id] = CHONGMING_TICK_COOLDOWN
				break


func _get_chongming_positions() -> Array[Vector2]:
	var result: Array[Vector2] = []
	var pulse := sin(chongming_angle * 2.0) * 6.0
	for i in range(chongming_blade_count):
		var a := chongming_angle + TAU * float(i) / float(chongming_blade_count)
		result.append(global_position + Vector2.from_angle(a) * (CHONGMING_ORBIT_RADIUS + pulse))
	return result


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
		var radial_dir := global_position.direction_to(enemy.global_position)
		if radial_dir.length_squared() < 0.001:
			radial_dir = Vector2.RIGHT
		enemy.call("take_damage", storm_skill_damage, radial_dir * STORM_BASE_KNOCKBACK, "storm")
		hit_count += 1

	if hit_count <= 0:
		return
	storm_skill_timer = storm_skill_cooldown
	storm_effect_timer = STORM_EFFECT_DURATION
	storm_triggered.emit(global_position, storm_skill_range, hit_count)


func _draw() -> void:
	# 1. Summer Storm readiness boundary
	if controls_enabled and storm_skill_timer <= 0.0:
		draw_arc(Vector2.ZERO, storm_skill_range, 0.0, TAU, 60, Color(0.54, 0.84, 1.0, 0.14), 1.5, true)

	# 2. Third Sword: Summer Storm cyclone burst
	if storm_effect_timer > 0.0:
		var progress := clampf(1.0 - storm_effect_timer / STORM_EFFECT_DURATION, 0.0, 1.0)
		var radius := lerpf(28.0, storm_skill_range, ease(progress, 0.38))
		var alpha := 1.0 - progress * 0.72
		draw_circle(Vector2.ZERO, radius, Color(0.42, 0.78, 1.0, (1.0 - progress) * 0.20))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 60, Color(0.75, 0.94, 1.0, alpha), 3.8, true)
		draw_arc(Vector2.ZERO, maxf(radius * 0.68, 22.0), 0.0, TAU, 48, Color(0.38, 0.78, 1.0, alpha * 0.75), 2.4, true)
		for slash_index in range(10):
			var spin := TAU * float(slash_index) / 10.0 + progress * 1.35
			draw_arc(Vector2.ZERO, lerpf(24.0, radius * 0.94, float(slash_index % 3) * 0.32 + 0.34), spin, spin + 0.75, 12, Color(0.88, 0.97, 1.0, alpha), 2.6, true)

	# 3. Second Sword: Chongming orbiting phantom rapiers
	if chongming_blade_count > 0:
		var pulse := sin(chongming_angle * 2.0) * 6.0
		var r := CHONGMING_ORBIT_RADIUS + pulse
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(0.45, 0.95, 0.85, 0.14), 1.2, true)
		for i in range(chongming_blade_count):
			var a := chongming_angle + TAU * float(i) / float(chongming_blade_count)
			var pos := Vector2.from_angle(a) * r
			var tangent := Vector2.from_angle(a + PI * 0.5)
			var normal := tangent.orthogonal()
			draw_arc(Vector2.ZERO, r, a - 0.52, a, 10, Color(0.46, 0.96, 0.86, 0.48), 3.0, true)
			draw_colored_polygon(
				PackedVector2Array([
					pos + tangent * 13.0,
					pos - tangent * 7.0 + normal * 3.0,
					pos - tangent * 7.0 - normal * 3.0,
				]),
				Color("a6fff0")
			)
			draw_line(pos - tangent * 7.0, pos - tangent * 12.0, Color("3bc9b0"), 2.0)

	# 4. Protagonist Baichi + Baby Bread + Magic Sword Anmie
	var flash := invulnerability_timer > 0.0 and int(invulnerability_timer * 20.0) % 2 == 0
	var bob := sin(walk_phase) * 1.4 if velocity.length_squared() > 4.0 else 0.0

	# Ground shadow
	draw_set_transform(Vector2(0, 14), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 14.0, Color(0.03, 0.04, 0.07, 0.52))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Tattered dark cloak body
	var cloak_color := Color("f6e4ff") if flash else Color("1d2231")
	var cloak_trim := Color("ffffff") if flash else Color("343d56")
	var flare := clampf(-velocity.x * 0.02, -4.0, 4.0)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-8, -3 + bob),
			Vector2(8, -3 + bob),
			Vector2(13 + flare, 13 + bob),
			Vector2(3 + flare, 11 + bob),
			Vector2(-2 + flare, 14 + bob),
			Vector2(-13 + flare, 12 + bob),
		]),
		cloak_color
	)
	draw_line(Vector2(-8, -2 + bob), Vector2(-12 + flare, 12 + bob), cloak_trim, 1.6)
	draw_line(Vector2(8, -2 + bob), Vector2(12 + flare, 13 + bob), cloak_trim, 1.6)

	# Baby Bread (Xiao Mianbao) in swaddle on back/shoulder (pink hair, green eyes)
	var baby_pos := Vector2(-8.5 * facing_x, -3.5 + bob * 0.8)
	draw_circle(baby_pos + Vector2(0, 3.5), 5.8, Color("f3e7d3"))
	draw_circle(baby_pos, 4.6, Color("ffe5d4"))
	draw_arc(baby_pos + Vector2(0, -0.8), 4.8, PI * 0.92, TAU * 1.04, 12, Color("f59ab5"), 3.2, true)
	draw_circle(baby_pos + Vector2(-1.4, 0.4), 1.0, Color("49d17d"))
	draw_circle(baby_pos + Vector2(1.4, 0.4), 1.0, Color("49d17d"))

	# Baichi scarf/collar & pale face
	draw_circle(Vector2(0, -6.5 + bob), 7.8, Color("f0ded0") if not flash else Color.WHITE)
	draw_line(Vector2(-7.5, -1.5 + bob), Vector2(7.5, -1.5 + bob), Color("3c2330"), 3.0)

	# Tousled dark hair & bangs
	var hair_col := Color("141722")
	draw_arc(Vector2(0, -8.2 + bob), 8.2, PI * 0.88, TAU * 1.06, 16, hair_col, 4.8, true)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-7.5, -10 + bob),
			Vector2(-3.5, -4.5 + bob),
			Vector2(-0.5, -9.5 + bob),
			Vector2(3.0, -4.8 + bob),
			Vector2(7.5, -10 + bob),
			Vector2(0, -15.5 + bob),
		]),
		hair_col
	)

	# Cold calm eyes
	var eye_shift := facing_x * 1.1
	draw_line(Vector2(-4.2 + eye_shift, -5.2 + bob), Vector2(-1.6 + eye_shift, -5.0 + bob), Color("233047"), 1.8)
	draw_line(Vector2(1.6 + eye_shift, -5.0 + bob), Vector2(4.2 + eye_shift, -5.2 + bob), Color("233047"), 1.8)

	# Magic Sword Anmie (dark greatsword + crimson blood eye on guard)
	var swing_offset := sin((1.0 - sword_swing_timer / 0.22) * PI) * 0.85 if sword_swing_timer > 0.0 else 0.0
	var sword_angle := aim_direction.angle() + swing_offset
	var sword_dir := Vector2.from_angle(sword_angle)
	var sword_n := sword_dir.orthogonal()
	var hilt_base := Vector2(8.5 * facing_x, 1.5 + bob)
	var guard_pos := hilt_base + sword_dir * 5.0
	var blade_tip := guard_pos + sword_dir * 22.0
	draw_line(hilt_base - sword_dir * 3.0, guard_pos, Color("3c3244"), 2.8)
	draw_colored_polygon(
		PackedVector2Array([
			blade_tip,
			guard_pos + sword_n * 3.6,
			guard_pos - sword_n * 3.6,
		]),
		Color("13131c")
	)
	draw_line(blade_tip, guard_pos + sword_n * 3.6, Color("eb3652"), 1.5)
	draw_line(guard_pos - sword_n * 6.0, guard_pos + sword_n * 6.0, Color("b99156"), 2.4)
	draw_circle(guard_pos, 2.5, Color("ff2948"))
