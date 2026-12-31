extends CharacterBody2D
class_name PrototypeEnemy

signal defeated(world_position: Vector2, experience_value: int, is_elite: bool)
signal damaged(world_position: Vector2, amount: int, source_tag: String, killed: bool)

enum Archetype {
	ASSASSIN,
	BEAST_CHARGER,
	HEAVY_GUARD,
	SPELLCASTER,
	ELITE_WARDEN,
}

# Backwards-compatible alias
enum MovementPattern {
	CHASER = 0,
	CHARGER = 1,
}

const ENEMY_ORB_SCRIPT: Script = preload("res://scripts/enemy_projectile.gd")

const SEPARATION_RADIUS: float = 28.0
const SEPARATION_STRENGTH: float = 120.0
const ARENA_HALF_WIDTH: float = 922.0
const ARENA_HALF_HEIGHT: float = 622.0

const CHARGE_TRIGGER_RANGE: float = 355.0
const CHARGE_WINDUP_DURATION: float = 0.58
const CHARGE_DURATION: float = 0.42
const CHARGE_SPEED_MULTIPLIER: float = 2.88
const CHARGE_COOLDOWN: float = 2.65

const CASTER_PREFERRED_RANGE: float = 255.0
const CASTER_CAST_WINDUP: float = 0.62
const CASTER_COOLDOWN: float = 2.75

var target: Node2D
var archetype: int = Archetype.ASSASSIN
var move_speed: float = 78.0
var max_health: int = 3
var health: int = 3
var xp_reward: int = 1
var contact_radius: float = 28.5
var knockback_resistance: float = 0.0
var visual_scale: float = 1.0

var touch_timer: float = 0.0
var knockback_velocity: Vector2 = Vector2.ZERO
var dash_cooldown_timer: float = 0.0
var dash_windup_timer: float = 0.0
var dash_duration_timer: float = 0.0
var dash_direction: Vector2 = Vector2.RIGHT
var is_dashing: bool = false

var cast_cooldown_timer: float = 1.2
var cast_windup_timer: float = 0.0
var hit_flash_timer: float = 0.0
var hit_recoil_timer: float = 0.0
var anim_phase: float = 0.0


func _ready() -> void:
	add_to_group("enemies")
	anim_phase = randf() * TAU


func configure(focus: Node2D, speed: float, hit_points: int, enemy_type: int = Archetype.ASSASSIN) -> void:
	target = focus
	archetype = enemy_type
	move_speed = speed
	max_health = maxi(hit_points, 1)
	health = max_health
	match archetype:
		Archetype.ASSASSIN:
			xp_reward = 1
			contact_radius = 28.0
			knockback_resistance = 0.0
			visual_scale = 1.0
		Archetype.BEAST_CHARGER:
			xp_reward = 2
			contact_radius = 29.0
			knockback_resistance = 0.20
			visual_scale = 1.08
			dash_cooldown_timer = randf_range(0.65, 1.35)
		Archetype.HEAVY_GUARD:
			xp_reward = 2
			contact_radius = 32.5
			knockback_resistance = 0.72
			visual_scale = 1.28
		Archetype.SPELLCASTER:
			xp_reward = 2
			contact_radius = 28.0
			knockback_resistance = 0.10
			visual_scale = 1.04
			cast_cooldown_timer = randf_range(0.8, 1.6)
		Archetype.ELITE_WARDEN:
			xp_reward = 6
			contact_radius = 36.0
			knockback_resistance = 0.80
			visual_scale = 1.58
			dash_cooldown_timer = 1.6
			cast_cooldown_timer = 2.4


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	anim_phase += delta * 7.5
	touch_timer = maxf(touch_timer - delta, 0.0)
	hit_flash_timer = maxf(hit_flash_timer - delta, 0.0)
	hit_recoil_timer = maxf(hit_recoil_timer - delta, 0.0)
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 920.0 * delta)

	match archetype:
		Archetype.BEAST_CHARGER:
			_process_charger(delta)
		Archetype.SPELLCASTER:
			_process_spellcaster(delta)
		Archetype.ELITE_WARDEN:
			_process_elite(delta)
		_:
			_chase_target()

	_clamp_to_arena()
	if _is_touching_target() and touch_timer <= 0.0:
		target.call("take_damage", 2 if archetype == Archetype.ELITE_WARDEN else 1)
		touch_timer = 0.72
	queue_redraw()


func _process_charger(delta: float) -> void:
	if dash_windup_timer > 0.0:
		dash_windup_timer = maxf(dash_windup_timer - delta, 0.0)
		velocity = knockback_velocity * 0.35
		move_and_slide()
		if dash_windup_timer <= 0.0:
			is_dashing = true
			dash_duration_timer = CHARGE_DURATION
		return

	if is_dashing:
		velocity = dash_direction * move_speed * CHARGE_SPEED_MULTIPLIER + knockback_velocity * 0.25
		move_and_slide()
		dash_duration_timer -= delta
		if dash_duration_timer <= 0.0:
			is_dashing = false
			dash_cooldown_timer = CHARGE_COOLDOWN
		return

	dash_cooldown_timer = maxf(dash_cooldown_timer - delta, 0.0)
	var distance := global_position.distance_to(target.global_position)
	if dash_cooldown_timer <= 0.0 and distance <= CHARGE_TRIGGER_RANGE and distance > 38.0:
		dash_direction = global_position.direction_to(target.global_position)
		dash_windup_timer = CHARGE_WINDUP_DURATION
		velocity = Vector2.ZERO
		return
	_chase_target()


func _process_spellcaster(delta: float) -> void:
	if cast_windup_timer > 0.0:
		cast_windup_timer = maxf(cast_windup_timer - delta, 0.0)
		velocity = knockback_velocity
		move_and_slide()
		if cast_windup_timer <= 0.0:
			_fire_orb_volley(1, 0.0)
			cast_cooldown_timer = CASTER_COOLDOWN
		return

	cast_cooldown_timer = maxf(cast_cooldown_timer - delta, 0.0)
	var dist := global_position.distance_to(target.global_position)
	if cast_cooldown_timer <= 0.0 and dist <= 380.0:
		cast_windup_timer = CASTER_CAST_WINDUP
		velocity = Vector2.ZERO
		return

	var dir := global_position.direction_to(target.global_position)
	var move_factor := 1.0
	if dist < CASTER_PREFERRED_RANGE - 35.0:
		move_factor = -0.55
	elif dist <= CASTER_PREFERRED_RANGE + 25.0:
		move_factor = 0.15
	velocity = dir * move_speed * move_factor + _compute_separation() + knockback_velocity
	move_and_slide()


func _process_elite(delta: float) -> void:
	cast_cooldown_timer = maxf(cast_cooldown_timer - delta, 0.0)
	if not is_dashing and dash_windup_timer <= 0.0 and cast_cooldown_timer <= 0.0:
		if cast_windup_timer <= 0.0:
			cast_windup_timer = 0.55
			return
	if cast_windup_timer > 0.0:
		cast_windup_timer = maxf(cast_windup_timer - delta, 0.0)
		velocity = knockback_velocity * 0.2
		move_and_slide()
		if cast_windup_timer <= 0.0:
			_fire_orb_volley(3, 0.30)
			cast_cooldown_timer = 3.8
		return
	_process_charger(delta)


func _fire_orb_volley(count: int, spread_angle: float) -> void:
	if not is_instance_valid(target) or get_parent() == null:
		return
	var base_dir := global_position.direction_to(target.global_position)
	var base_angle := base_dir.angle()
	for i in range(count):
		var offset := (float(i) - float(count - 1) * 0.5) * spread_angle
		var orb := ENEMY_ORB_SCRIPT.new() as Node2D
		get_parent().add_child(orb)
		orb.call("configure", global_position + Vector2.from_angle(base_angle + offset) * 16.0, Vector2.from_angle(base_angle + offset), target, 190.0, 1)


func _chase_target() -> void:
	var direction := global_position.direction_to(target.global_position)
	velocity = direction * move_speed + _compute_separation() + knockback_velocity
	move_and_slide()


func _compute_separation() -> Vector2:
	var push := Vector2.ZERO
	var radius := SEPARATION_RADIUS * visual_scale
	var radius_sq := radius * radius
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
			push += (offset / dist) * ((radius - dist) / radius)
	return push * SEPARATION_STRENGTH


func _clamp_to_arena() -> void:
	global_position.x = clampf(global_position.x, -ARENA_HALF_WIDTH, ARENA_HALF_WIDTH)
	global_position.y = clampf(global_position.y, -ARENA_HALF_HEIGHT, ARENA_HALF_HEIGHT)


func _is_touching_target() -> bool:
	if global_position.distance_squared_to(target.global_position) <= contact_radius * contact_radius:
		return true
	for i in range(get_slide_collision_count()):
		var collision := get_slide_collision(i)
		if collision != null and collision.get_collider() == target:
			return true
	return false


func take_damage(amount: int, knockback: Vector2 = Vector2.ZERO, source_tag: String = "anmie") -> void:
	health -= amount
	if knockback != Vector2.ZERO:
		knockback_velocity += knockback * (1.0 - knockback_resistance)
	var killed := health <= 0
	damaged.emit(global_position, amount, source_tag, killed)
	if killed:
		defeated.emit(global_position, xp_reward, archetype == Archetype.ELITE_WARDEN)
		queue_free()
	else:
		hit_flash_timer = 0.13
		hit_recoil_timer = 0.14
		queue_redraw()


func _draw() -> void:
	# 1. Telegraph indicators (drawn in unscaled local space so corridor length is exact)
	if dash_windup_timer > 0.0:
		var progress := clampf(1.0 - dash_windup_timer / CHARGE_WINDUP_DURATION, 0.0, 1.0)
		var dash_distance := move_speed * CHARGE_SPEED_MULTIPLIER * CHARGE_DURATION
		var end_point := dash_direction * dash_distance
		var fill_point := dash_direction * (dash_distance * progress)
		var side := dash_direction.orthogonal()
		draw_line(Vector2.ZERO, end_point, Color(1.0, 0.56, 0.22, 0.26), 18.0 * visual_scale)
		draw_line(Vector2.ZERO, end_point, Color(1.0, 0.76, 0.42, 0.58), 2.4)
		draw_line(Vector2.ZERO, fill_point, Color(1.0, 0.84, 0.46, 0.94), 5.5)
		draw_colored_polygon(
			PackedVector2Array([
				end_point + dash_direction * 9.0,
				end_point - dash_direction * 8.0 + side * 8.5,
				end_point - dash_direction * 8.0 - side * 8.5,
			]),
			Color(1.0, 0.78, 0.36, 0.92)
		)
	elif is_dashing:
		draw_line(-dash_direction * 10.0, -dash_direction * 54.0, Color(1.0, 0.72, 0.36, 0.72), 10.0 * visual_scale)
		draw_line(-dash_direction * 8.0, -dash_direction * 36.0, Color(1.0, 0.94, 0.78, 0.9), 3.6)

	if cast_windup_timer > 0.0:
		var cast_p := clampf(1.0 - cast_windup_timer / CASTER_CAST_WINDUP, 0.0, 1.0)
		draw_arc(Vector2.ZERO, (18.0 + cast_p * 7.0) * visual_scale, 0.0, TAU, 32, Color(0.76, 0.42, 1.0, 0.85), 2.4, true)

	# 2. Squash & stretch transform for hit-feel
	var sx := visual_scale
	var sy := visual_scale
	if hit_recoil_timer > 0.0:
		var t := hit_recoil_timer / 0.14
		sx *= 1.0 + 0.18 * t
		sy *= 1.0 - 0.14 * t

	draw_set_transform(Vector2(0, 12.0 * visual_scale), 0.0, Vector2(visual_scale, visual_scale * 0.42))
	draw_circle(Vector2.ZERO, 12.0, Color(0.02, 0.03, 0.06, 0.46))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, sy))

	var flash := hit_flash_timer > 0.0
	match archetype:
		Archetype.ASSASSIN:
			_draw_assassin(flash)
		Archetype.BEAST_CHARGER:
			_draw_beast(flash)
		Archetype.HEAVY_GUARD:
			_draw_heavy(flash)
		Archetype.SPELLCASTER:
			_draw_caster(flash)
		Archetype.ELITE_WARDEN:
			_draw_elite(flash)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 3. Overhead HP bar for multi-HP heavies, elites, or damaged enemies
	if archetype == Archetype.ELITE_WARDEN or archetype == Archetype.HEAVY_GUARD or (health < max_health and max_health >= 4):
		var bar_w := 34.0 if archetype == Archetype.ELITE_WARDEN else 24.0
		var bar_y := -24.0 * visual_scale
		var ratio := clampf(float(health) / float(max_health), 0.0, 1.0)
		draw_rect(Rect2(Vector2(-bar_w * 0.5, bar_y), Vector2(bar_w, 4.2)), Color(0.08, 0.09, 0.14, 0.88), true)
		var fill_col := Color("ff5d78") if archetype == Archetype.ELITE_WARDEN else Color("f0a85c")
		draw_rect(Rect2(Vector2(-bar_w * 0.5, bar_y), Vector2(bar_w * ratio, 4.2)), fill_col, true)


func _draw_assassin(flash: bool) -> void:
	# Hooded dark-crimson shadow killer with twin daggers
	var hood := Color("fff4ea") if flash else Color("3a1c2e")
	var inner := Color("ffffff") if flash else Color("c94a5e")
	draw_colored_polygon(
		PackedVector2Array([Vector2(0, -15), Vector2(12, 3), Vector2(8, 12), Vector2(-8, 12), Vector2(-12, 3)]),
		hood
	)
	draw_circle(Vector2(0, -1), 8.2, inner)
	draw_line(Vector2(-12, 4), Vector2(-17, 10), Color("d8e2f0"), 2.2)
	draw_line(Vector2(12, 4), Vector2(17, 10), Color("d8e2f0"), 2.2)
	draw_circle(Vector2(-3.2, -2.0), 1.6, Color("fff3d6"))
	draw_circle(Vector2(3.2, -2.0), 1.6, Color("fff3d6"))


func _draw_beast(flash: bool) -> void:
	# Horned russet feral wolf/beast
	var fur := Color("fff4e4") if flash else Color("e87e38")
	var dark_fur := Color("ffe6c8") if flash else Color("4a2518")
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -7), Vector2(-16, -18), Vector2(-2, -12)]), Color("ffd18a"))
	draw_colored_polygon(PackedVector2Array([Vector2(8, -7), Vector2(16, -18), Vector2(2, -12)]), Color("ffd18a"))
	draw_circle(Vector2.ZERO, 13.0, dark_fur)
	draw_circle(Vector2.ZERO, 10.6, fur)
	# Fangs & glowing eyes
	draw_circle(Vector2(-3.8, -2.2), 1.9, Color("fff6b8"))
	draw_circle(Vector2(3.8, -2.2), 1.9, Color("fff6b8"))
	draw_colored_polygon(PackedVector2Array([Vector2(-4, 4), Vector2(-2, 8), Vector2(0, 4)]), Color.WHITE)
	draw_colored_polygon(PackedVector2Array([Vector2(0, 4), Vector2(2, 8), Vector2(4, 4)]), Color.WHITE)


func _draw_heavy(flash: bool) -> void:
	# Ironclad heavy pursuer with broad shoulders & front shield arc
	var armor := Color("ffffff") if flash else Color("5c687d")
	var rim := Color("fff6e0") if flash else Color("9fb0ca")
	draw_circle(Vector2.ZERO, 14.0, Color("242a36"))
	draw_circle(Vector2.ZERO, 11.6, armor)
	draw_arc(Vector2.ZERO, 12.2, -PI * 0.78, -PI * 0.22, 14, rim, 3.2, true)
	# Front tower shield facing target
	var face_angle := 0.0
	if is_instance_valid(target):
		face_angle = global_position.direction_to(target.global_position).angle()
	draw_arc(Vector2.ZERO, 14.8, face_angle - 0.85, face_angle + 0.85, 16, Color("d8c08a"), 4.0, true)
	draw_line(Vector2(-4.5, -2.0), Vector2(4.5, -2.0), Color("ffcf70"), 2.2)


func _draw_caster(flash: bool) -> void:
	# Arcane spellcaster in violet robe + rune staff
	var robe := Color("fff2ff") if flash else Color("6f3ba8")
	draw_colored_polygon(
		PackedVector2Array([Vector2(0, -15), Vector2(11, 11), Vector2(-11, 11)]),
		Color("2a1642")
	)
	draw_circle(Vector2(0, -1), 9.5, robe)
	draw_circle(Vector2(-3.0, -2.5), 1.6, Color("e8b8ff"))
	draw_circle(Vector2(3.0, -2.5), 1.6, Color("e8b8ff"))
	# Staff & glowing orb
	draw_line(Vector2(10, 10), Vector2(12, -12), Color("caa06a"), 2.4)
	draw_circle(Vector2(12, -13), 4.0, Color("d580ff"))
	draw_circle(Vector2(12, -13), 1.8, Color.WHITE)


func _draw_elite(flash: bool) -> void:
	# Crimson-gold Elite Warden Commander
	var plate := Color("ffffff") if flash else Color("8f243e")
	draw_arc(Vector2.ZERO, 15.5, 0.0, TAU, 36, Color("f0c268"), 2.4, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -8), Vector2(-19, -20), Vector2(-3, -13)]), Color("f4c974"))
	draw_colored_polygon(PackedVector2Array([Vector2(10, -8), Vector2(19, -20), Vector2(3, -13)]), Color("f4c974"))
	draw_circle(Vector2.ZERO, 13.8, Color("2a0e18"))
	draw_circle(Vector2.ZERO, 11.5, plate)
	draw_circle(Vector2(-4.0, -2.2), 2.1, Color("ffe98a"))
	draw_circle(Vector2(4.0, -2.2), 2.1, Color("ffe98a"))
