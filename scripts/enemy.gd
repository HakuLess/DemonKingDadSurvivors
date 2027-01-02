extends CharacterBody2D
class_name PrototypeEnemy

signal defeated(world_position: Vector2, experience_value: int, is_elite: bool)
signal damaged(world_position: Vector2, amount: int, source_tag: String, killed: bool)
signal curse_exploded(world_position: Vector2, blast_damage: int)
signal boss_health_changed(current: int, maximum: int, boss_name: String)
signal boss_enraged(boss_name: String)

enum Archetype {
	ASSASSIN,
	BEAST_CHARGER,
	HEAVY_GUARD,
	SPELLCASTER,
	ELITE_WARDEN,
	STAGE_BOSS,
}

enum MovementPattern {
	CHASER = 0,
	CHARGER = 1,
}

const ENEMY_ORB_SCRIPT: Script = preload("res://scripts/enemy_projectile.gd")

const SEPARATION_RADIUS: float = 28.0
const SEPARATION_STRENGTH: float = 124.0
const ARENA_HALF_WIDTH: float = 922.0
const ARENA_HALF_HEIGHT: float = 622.0

const CHARGE_TRIGGER_RANGE: float = 365.0
const CHARGE_WINDUP_DURATION: float = 0.58
const CHARGE_DURATION: float = 0.42
const CHARGE_SPEED_MULTIPLIER: float = 2.88
const CHARGE_COOLDOWN: float = 2.65

const CASTER_PREFERRED_RANGE: float = 255.0
const CASTER_CAST_WINDUP: float = 0.62
const CASTER_COOLDOWN: float = 2.75

var target: Node2D
var archetype: int = Archetype.ASSASSIN
var boss_title: String = ""
var boss_pattern: String = "frost_warden"
var boss_color: Color = Color("58c8ff")
var boss_volley_index: int = 0
var boss_phase_two: bool = false

var move_speed: float = 78.0
var max_health: int = 3
var health: int = 3
var xp_reward: int = 1
var contact_radius: float = 26.0
var hit_radius: float = 12.0
var damage_scale: float = 1.0
var knockback_resistance: float = 0.0
var visual_scale: float = 1.0
var terrain_speed_factor: float = 1.0

var collider_kind: String = "circle_default"
var orient_collider_to_motion: bool = false
var facing_angle: float = 0.0

var touch_timer: float = 0.0
var knockback_velocity: Vector2 = Vector2.ZERO
var dash_cooldown_timer: float = 0.0
var dash_windup_timer: float = 0.0
var dash_duration_timer: float = 0.0
var dash_direction: Vector2 = Vector2.RIGHT
var is_dashing: bool = false

var cast_cooldown_timer: float = 1.2
var cast_windup_timer: float = 0.0
var entangle_timer: float = 0.0
var entangle_slow: float = 1.0
var nebula_curse_timer: float = 0.0
var nebula_blast_damage: int = 5

var hit_flash_timer: float = 0.0
var hit_recoil_timer: float = 0.0
var impact_squash_timer: float = 0.0
var last_hit_dir: Vector2 = Vector2.RIGHT
var anim_phase: float = 0.0


func _ready() -> void:
	add_to_group("enemies")
	collision_mask = 5 # Layer 1 (Player) + Layer 3 (Terrain pillars)
	anim_phase = randf() * TAU


func configure(focus: Node2D, speed: float, hit_points: int, enemy_type: int = Archetype.ASSASSIN, dmg_mult: float = 1.0) -> void:
	target = focus
	archetype = enemy_type
	move_speed = speed
	max_health = maxi(hit_points, 1)
	health = max_health
	damage_scale = maxf(dmg_mult, 0.25)
	boss_phase_two = false
	if is_instance_valid(target):
		facing_angle = global_position.direction_to(target.global_position).angle()

	match archetype:
		Archetype.ASSASSIN:
			xp_reward = 1
			contact_radius = 25.5
			hit_radius = 11.0
			knockback_resistance = 0.0
			visual_scale = 1.0
		Archetype.BEAST_CHARGER:
			xp_reward = 2
			contact_radius = 28.5
			hit_radius = 16.0
			knockback_resistance = 0.22
			visual_scale = 1.08
			dash_cooldown_timer = randf_range(0.65, 1.35)
		Archetype.HEAVY_GUARD:
			xp_reward = 2
			contact_radius = 32.5
			hit_radius = 18.5
			knockback_resistance = 0.76
			visual_scale = 1.24
		Archetype.SPELLCASTER:
			xp_reward = 2
			contact_radius = 25.5
			hit_radius = 11.5
			knockback_resistance = 0.10
			visual_scale = 1.04
			cast_cooldown_timer = randf_range(0.8, 1.6)
		Archetype.ELITE_WARDEN:
			xp_reward = 6
			contact_radius = 36.5
			hit_radius = 22.0
			knockback_resistance = 0.80
			visual_scale = 1.52
			dash_cooldown_timer = 1.6
			cast_cooldown_timer = 2.4

	_apply_archetype_collider()
	queue_redraw()


func configure_as_boss(focus: Node2D, boss_cfg: Dictionary, hp_mult: float = 1.0, dmg_mult: float = 1.0, spd_mult: float = 1.0) -> void:
	target = focus
	archetype = Archetype.STAGE_BOSS
	add_to_group("stage_boss")
	boss_title = String(boss_cfg.get("name", "关底首领"))
	boss_pattern = String(boss_cfg.get("pattern", "frost_warden"))
	boss_color = boss_cfg.get("color", Color("58c8ff"))
	move_speed = float(boss_cfg.get("speed", 74.0)) * spd_mult
	var scaled_hp := int(round(float(boss_cfg.get("hp", 140)) * hp_mult))
	max_health = maxi(scaled_hp, 20)
	health = max_health
	damage_scale = maxf(dmg_mult, 0.25)
	boss_phase_two = false
	boss_volley_index = 0
	xp_reward = 14
	knockback_resistance = 0.90
	dash_cooldown_timer = 1.5
	cast_cooldown_timer = 1.1
	if is_instance_valid(target):
		facing_angle = global_position.direction_to(target.global_position).angle()

	_apply_archetype_collider()
	boss_health_changed.emit(health, max_health, boss_title)
	queue_redraw()


func _apply_archetype_collider() -> void:
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col == null:
		col = CollisionShape2D.new()
		col.name = "CollisionShape2D"
		add_child(col)

	orient_collider_to_motion = false
	col.position = Vector2.ZERO
	col.rotation = 0.0

	if archetype == Archetype.STAGE_BOSS:
		match boss_pattern:
			"frost_warden":
				var cap := CapsuleShape2D.new()
				cap.radius = 24.0
				cap.height = 66.0
				col.shape = cap
				collider_kind = "capsule_boss_frost"
				hit_radius = 28.0
				contact_radius = 42.0
				visual_scale = 1.92
			"black_drake":
				var cap := CapsuleShape2D.new()
				cap.radius = 24.0
				cap.height = 82.0
				col.shape = cap
				orient_collider_to_motion = true
				col.rotation = facing_angle + PI * 0.5
				collider_kind = "capsule_boss_drake"
				hit_radius = 34.0
				contact_radius = 46.0
				visual_scale = 1.98
			"wailing_colossus":
				var rect := RectangleShape2D.new()
				rect.size = Vector2(64.0, 68.0)
				col.shape = rect
				collider_kind = "rect_boss_colossus"
				hit_radius = 35.0
				contact_radius = 48.0
				visual_scale = 2.05
			"golden_blademaster":
				var cap := CapsuleShape2D.new()
				cap.radius = 21.0
				cap.height = 62.0
				col.shape = cap
				collider_kind = "capsule_boss_king"
				hit_radius = 26.0
				contact_radius = 40.0
				visual_scale = 1.88
			_:
				var circ := CircleShape2D.new()
				circ.radius = 34.0
				col.shape = circ
				collider_kind = "circle_boss_arbiter"
				hit_radius = 34.0
				contact_radius = 49.0
				visual_scale = 2.08
		return

	match archetype:
		Archetype.ASSASSIN:
			var cap := CapsuleShape2D.new()
			cap.radius = 9.0
			cap.height = 26.0
			col.shape = cap
			collider_kind = "capsule_slim_assassin"
		Archetype.BEAST_CHARGER:
			var cap := CapsuleShape2D.new()
			cap.radius = 10.5
			cap.height = 36.0
			col.shape = cap
			orient_collider_to_motion = true
			col.rotation = facing_angle + PI * 0.5
			collider_kind = "capsule_horizontal_beast"
		Archetype.HEAVY_GUARD:
			var rect := RectangleShape2D.new()
			rect.size = Vector2(30.0, 34.0)
			col.shape = rect
			collider_kind = "rect_heavy_shield"
		Archetype.SPELLCASTER:
			var circ := CircleShape2D.new()
			circ.radius = 11.5
			col.shape = circ
			collider_kind = "circle_arcane_caster"
		Archetype.ELITE_WARDEN:
			var cap := CapsuleShape2D.new()
			cap.radius = 18.0
			cap.height = 50.0
			col.shape = cap
			collider_kind = "capsule_elite_warden"


func get_collider_summary() -> Dictionary:
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	var shape_class := ""
	if col != null and col.shape != null:
		shape_class = col.shape.get_class()
	return {
		"collider_kind": collider_kind,
		"shape_class": shape_class,
		"hit_radius": hit_radius,
		"contact_radius": contact_radius,
		"oriented": orient_collider_to_motion,
	}


func apply_entangle(duration: float, slow_ratio: float) -> void:
	entangle_timer = maxf(entangle_timer, duration)
	entangle_slow = minf(slow_ratio, 0.85)


func apply_nebula_curse(duration: float, blast_dmg: int) -> void:
	nebula_curse_timer = maxf(nebula_curse_timer, duration)
	nebula_blast_damage = blast_dmg


func _effective_move_speed() -> float:
	var slow := entangle_slow if entangle_timer > 0.0 else 1.0
	if archetype == Archetype.STAGE_BOSS:
		slow = lerpf(1.0, slow, 0.45)
	return move_speed * slow * terrain_speed_factor


func _sync_facing_and_collider(dir: Vector2) -> void:
	if dir.length_squared() > 0.001:
		facing_angle = dir.angle()
	if orient_collider_to_motion:
		var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
		if col != null:
			col.rotation = facing_angle + PI * 0.5


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	anim_phase += delta * (9.5 if boss_phase_two else 7.5)
	touch_timer = maxf(touch_timer - delta, 0.0)
	hit_flash_timer = maxf(hit_flash_timer - delta, 0.0)
	hit_recoil_timer = maxf(hit_recoil_timer - delta, 0.0)
	impact_squash_timer = maxf(impact_squash_timer - delta, 0.0)
	entangle_timer = maxf(entangle_timer - delta, 0.0)
	nebula_curse_timer = maxf(nebula_curse_timer - delta, 0.0)
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 920.0 * delta)

	match archetype:
		Archetype.BEAST_CHARGER:
			_process_charger(delta)
		Archetype.SPELLCASTER:
			_process_spellcaster(delta)
		Archetype.ELITE_WARDEN:
			_process_elite(delta)
		Archetype.STAGE_BOSS:
			_process_stage_boss(delta)
		_:
			_chase_target()

	_clamp_to_arena()
	if _is_touching_target() and touch_timer <= 0.0:
		var base_contact := 1
		if archetype == Archetype.STAGE_BOSS:
			base_contact = 3 if boss_phase_two else 2
		elif archetype == Archetype.ELITE_WARDEN:
			base_contact = 2
		elif archetype == Archetype.BEAST_CHARGER and is_dashing:
			base_contact = 2
		var contact_dmg := maxi(int(round(float(base_contact) * damage_scale)), 1)
		target.call("take_damage", contact_dmg)
		touch_timer = 0.72
	queue_redraw()


func _process_charger(delta: float) -> void:
	if dash_windup_timer > 0.0:
		dash_windup_timer = maxf(dash_windup_timer - delta, 0.0)
		_sync_facing_and_collider(dash_direction)
		velocity = knockback_velocity * 0.35
		move_and_slide()
		if dash_windup_timer <= 0.0:
			is_dashing = true
			dash_duration_timer = CHARGE_DURATION
		return

	if is_dashing:
		_sync_facing_and_collider(dash_direction)
		var mult := CHARGE_SPEED_MULTIPLIER * (1.12 if boss_phase_two else 1.0)
		velocity = dash_direction * move_speed * mult + knockback_velocity * 0.25
		move_and_slide()
		dash_duration_timer -= delta
		if dash_duration_timer <= 0.0:
			is_dashing = false
			dash_cooldown_timer = CHARGE_COOLDOWN * (0.78 if boss_phase_two else 1.0)
		return

	dash_cooldown_timer = maxf(dash_cooldown_timer - delta, 0.0)
	var distance := global_position.distance_to(target.global_position)
	if dash_cooldown_timer <= 0.0 and distance <= CHARGE_TRIGGER_RANGE and distance > 38.0:
		dash_direction = global_position.direction_to(target.global_position)
		_sync_facing_and_collider(dash_direction)
		dash_windup_timer = CHARGE_WINDUP_DURATION * (0.82 if boss_phase_two else 1.0)
		velocity = Vector2.ZERO
		return
	_chase_target()


func _process_spellcaster(delta: float) -> void:
	var to_target := global_position.direction_to(target.global_position)
	_sync_facing_and_collider(to_target)
	if cast_windup_timer > 0.0:
		cast_windup_timer = maxf(cast_windup_timer - delta, 0.0)
		velocity = knockback_velocity
		move_and_slide()
		if cast_windup_timer <= 0.0:
			_fire_orb_volley(1, 0.0, Color("b968ff"), 185.0)
			cast_cooldown_timer = CASTER_COOLDOWN
		return

	cast_cooldown_timer = maxf(cast_cooldown_timer - delta, 0.0)
	var dist := global_position.distance_to(target.global_position)
	if cast_cooldown_timer <= 0.0 and dist <= 380.0:
		cast_windup_timer = CASTER_CAST_WINDUP
		velocity = Vector2.ZERO
		return

	var move_factor := 1.0
	if dist < CASTER_PREFERRED_RANGE - 35.0:
		move_factor = -0.55
	elif dist <= CASTER_PREFERRED_RANGE + 25.0:
		move_factor = 0.15
	velocity = to_target * _effective_move_speed() * move_factor + _compute_separation() + knockback_velocity
	move_and_slide()


func _process_elite(delta: float) -> void:
	cast_cooldown_timer = maxf(cast_cooldown_timer - delta, 0.0)
	if not is_dashing and dash_windup_timer <= 0.0 and cast_cooldown_timer <= 0.0:
		if cast_windup_timer <= 0.0:
			cast_windup_timer = 0.55
			return
	if cast_windup_timer > 0.0:
		cast_windup_timer = maxf(cast_windup_timer - delta, 0.0)
		_sync_facing_and_collider(global_position.direction_to(target.global_position))
		velocity = knockback_velocity * 0.2
		move_and_slide()
		if cast_windup_timer <= 0.0:
			_fire_orb_volley(3, 0.30, Color("e066ff"), 195.0)
			cast_cooldown_timer = 3.8
		return
	_process_charger(delta)


func _process_stage_boss(delta: float) -> void:
	cast_cooldown_timer = maxf(cast_cooldown_timer - delta, 0.0)
	if not is_dashing and dash_windup_timer <= 0.0 and cast_cooldown_timer <= 0.0:
		if cast_windup_timer <= 0.0:
			cast_windup_timer = 0.50 if boss_phase_two else 0.62
			return
	if cast_windup_timer > 0.0:
		cast_windup_timer = maxf(cast_windup_timer - delta, 0.0)
		_sync_facing_and_collider(global_position.direction_to(target.global_position))
		velocity = knockback_velocity * 0.15
		move_and_slide()
		if cast_windup_timer <= 0.0:
			_execute_boss_barrage()
			cast_cooldown_timer = 2.15 if boss_phase_two else 2.85
		return
	_process_charger(delta)


func _execute_boss_barrage() -> void:
	boss_volley_index += 1
	match boss_pattern:
		"frost_warden":
			if boss_phase_two:
				_fire_radial_ring(10, float(boss_volley_index) * 0.26, Color("8ae2ff"), 195.0)
				_fire_orb_volley(5, 0.21, Color("d8f7ff"), 230.0)
			elif boss_volley_index % 2 == 1:
				_fire_radial_ring(8, float(boss_volley_index) * 0.25, boss_color, 185.0)
			else:
				_fire_orb_volley(4, 0.24, boss_color, 215.0)
		"black_drake":
			if boss_phase_two:
				_fire_orb_volley(7, 0.19, Color("ff5b2e"), 235.0)
				_fire_radial_ring(6, float(boss_volley_index) * 0.4, Color("ffb24a"), 170.0)
			else:
				_fire_orb_volley(5, 0.22, Color("ff783c"), 220.0)
		"wailing_colossus":
			_fire_radial_ring(12 if boss_phase_two else 10, float(boss_volley_index) * 0.32, Color("c875ff"), 178.0)
			if boss_phase_two:
				_fire_orb_volley(4, 0.28, Color("ff6ec7"), 205.0)
		"golden_blademaster":
			_fire_orb_volley(8 if boss_phase_two else 6, 0.17, Color("ffd45e"), 242.0)
			if boss_phase_two:
				_fire_radial_ring(8, float(boss_volley_index) * 0.35, Color("fff0a8"), 195.0)
		_:
			_fire_radial_ring(14 if boss_phase_two else 10, float(boss_volley_index) * 0.28, Color("ff4772"), 208.0)
			_fire_orb_volley(5 if boss_phase_two else 3, 0.18, Color("ff94b2"), 238.0)


func _scaled_orb_damage() -> int:
	var base := 1
	if archetype == Archetype.STAGE_BOSS and boss_phase_two and damage_scale >= 1.3:
		base = 2
	return maxi(int(round(float(base) * damage_scale)), 1)


func _fire_orb_volley(count: int, spread_angle: float, col: Color, spd: float) -> void:
	if not is_instance_valid(target) or get_parent() == null:
		return
	var orb_dmg := _scaled_orb_damage()
	var base_angle := global_position.direction_to(target.global_position).angle()
	for i in range(count):
		var offset := (float(i) - float(count - 1) * 0.5) * spread_angle
		var orb := ENEMY_ORB_SCRIPT.new() as Node2D
		get_parent().add_child(orb)
		var dir := Vector2.from_angle(base_angle + offset)
		orb.call("configure", global_position + dir * 20.0, dir, target, spd, orb_dmg, col)


func _fire_radial_ring(count: int, phase_offset: float, col: Color, spd: float) -> void:
	if not is_instance_valid(target) or get_parent() == null:
		return
	var orb_dmg := _scaled_orb_damage()
	for i in range(count):
		var dir := Vector2.from_angle(phase_offset + TAU * float(i) / float(count))
		var orb := ENEMY_ORB_SCRIPT.new() as Node2D
		get_parent().add_child(orb)
		orb.call("configure", global_position + dir * 22.0, dir, target, spd, orb_dmg, col)


func _chase_target() -> void:
	var direction := global_position.direction_to(target.global_position)
	_sync_facing_and_collider(direction)
	velocity = direction * _effective_move_speed() + _compute_separation() + knockback_velocity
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
	var final_dmg := amount
	if nebula_curse_timer > 0.0:
		final_dmg = maxi(int(round(float(amount) * 1.45)), amount + 1)
	health = maxi(health - final_dmg, 0)
	if knockback != Vector2.ZERO:
		last_hit_dir = knockback.normalized()
		knockback_velocity += knockback * (1.0 - knockback_resistance)
	elif is_instance_valid(target):
		var away := target.global_position.direction_to(global_position)
		if away.length_squared() > 0.001:
			last_hit_dir = away
	hit_flash_timer = 0.13
	hit_recoil_timer = 0.16
	impact_squash_timer = 0.16
	var killed := health <= 0
	if archetype == Archetype.STAGE_BOSS:
		if not killed and not boss_phase_two and health <= int(max_health / 2):
			boss_phase_two = true
			move_speed *= 1.18
			cast_cooldown_timer = minf(cast_cooldown_timer, 0.45)
			boss_enraged.emit(boss_title)
		boss_health_changed.emit(health, max_health, boss_title)
	damaged.emit(global_position, final_dmg, source_tag, killed)
	if killed:
		if nebula_curse_timer > 0.0 and source_tag != "curse_blast":
			curse_exploded.emit(global_position, nebula_blast_damage)
		var is_big := archetype == Archetype.ELITE_WARDEN or archetype == Archetype.STAGE_BOSS
		defeated.emit(global_position, xp_reward, is_big)
		remove_from_group("enemies")
		remove_from_group("stage_boss")
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	if dash_windup_timer > 0.0:
		var windup_max := CHARGE_WINDUP_DURATION * (0.82 if boss_phase_two else 1.0)
		var progress := clampf(1.0 - dash_windup_timer / maxf(windup_max, 0.1), 0.0, 1.0)
		var dash_distance := move_speed * CHARGE_SPEED_MULTIPLIER * CHARGE_DURATION + 24.0
		var end_point := dash_direction * dash_distance
		var fill_point := dash_direction * (dash_distance * progress)
		var side := dash_direction.orthogonal()
		var half_w := 13.5 * visual_scale
		# Crisp Steam-grade crimson danger telegraph lane + side rails + advancing fill bar
		draw_colored_polygon(
			PackedVector2Array([
				side * half_w,
				end_point + side * half_w,
				end_point - side * half_w,
				-side * half_w,
			]),
			Color(0.96, 0.16, 0.28, 0.19)
		)
		draw_colored_polygon(
			PackedVector2Array([
				side * half_w,
				fill_point + side * half_w,
				fill_point - side * half_w,
				-side * half_w,
			]),
			Color(1.0, 0.28, 0.42, 0.34)
		)
		draw_line(side * half_w, end_point + side * half_w, Color(1.0, 0.38, 0.50, 0.85), 2.0)
		draw_line(-side * half_w, end_point - side * half_w, Color(1.0, 0.38, 0.50, 0.85), 2.0)
		draw_line(Vector2.ZERO, fill_point, Color(1.0, 0.88, 0.54, 0.94), 3.6)
		draw_colored_polygon(
			PackedVector2Array([end_point + dash_direction * 13.0, end_point - dash_direction * 8.0 + side * half_w * 0.82, end_point - dash_direction * 8.0 - side * half_w * 0.82]),
			Color(1.0, 0.38, 0.48, 0.94)
		)
	elif is_dashing:
		draw_line(-dash_direction * 10.0, -dash_direction * 62.0, Color(1.0, 0.34, 0.44, 0.76), 12.0 * visual_scale)
		draw_line(-dash_direction * 8.0, -dash_direction * 40.0, Color(1.0, 0.94, 0.78, 0.94), 4.0)

	if cast_windup_timer > 0.0:
		var cast_p := clampf(1.0 - cast_windup_timer / CASTER_CAST_WINDUP, 0.0, 1.0)
		var ring_col := boss_color if archetype == Archetype.STAGE_BOSS else Color(0.86, 0.42, 1.0, 0.90)
		var max_r := 26.0 * visual_scale
		draw_circle(Vector2.ZERO, max_r * cast_p, Color(ring_col.r, ring_col.g, ring_col.b, 0.16))
		draw_arc(Vector2.ZERO, max_r, 0.0, TAU, 36, Color(ring_col.r, ring_col.g, ring_col.b, 0.65), 2.2, true)
		draw_arc(Vector2.ZERO, maxf(6.0, max_r * cast_p), 0.0, TAU, 32, Color(1.0, 0.90, 0.74, 0.92), 2.6, true)

	if entangle_timer > 0.0:
		draw_arc(Vector2.ZERO, 15.5 * visual_scale, anim_phase, anim_phase + 4.5, 18, Color(0.96, 0.54, 0.88, 0.86), 2.2, true)

	if nebula_curse_timer > 0.0:
		draw_arc(Vector2.ZERO, 19.5 * visual_scale, -anim_phase, -anim_phase + TAU, 24, Color(0.95, 0.24, 0.58, 0.68), 2.0, true)
		var eye_y := -29.0 * visual_scale
		draw_circle(Vector2(0, eye_y), 4.6, Color("ff2e6e"))
		draw_circle(Vector2(0, eye_y), 1.8, Color("ffb8ff"))

	if archetype == Archetype.STAGE_BOSS and boss_phase_two:
		var rage_pulse := 1.0 + sin(anim_phase * 1.4) * 0.08
		draw_circle(Vector2.ZERO, 22.0 * visual_scale * rage_pulse, Color(1.0, 0.20, 0.34, 0.16))
		draw_arc(Vector2.ZERO, 22.5 * visual_scale * rage_pulse, -anim_phase, -anim_phase + 4.8, 28, Color("ff4468"), 2.8, true)

	var sx := visual_scale
	var sy := visual_scale
	var recoil_offset := Vector2.ZERO
	if impact_squash_timer > 0.0:
		var t := impact_squash_timer / 0.16
		sx *= 1.0 + 0.25 * t
		sy *= 1.0 - 0.19 * t
		recoil_offset = last_hit_dir * (3.6 * t)

	# Ground shadow tailored to collider footprint
	var shadow_w := visual_scale * (1.42 if orient_collider_to_motion else (1.22 if collider_kind.begins_with("rect") else 0.96))
	draw_set_transform(Vector2(0, 13.0 * visual_scale), 0.0, Vector2(shadow_w, visual_scale * 0.42))
	draw_circle(Vector2.ZERO, 12.5, Color(0.02, 0.03, 0.06, 0.48))
	draw_set_transform(recoil_offset, 0.0, Vector2(sx, sy))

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
		Archetype.STAGE_BOSS:
			_draw_stage_boss(flash)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if archetype == Archetype.ELITE_WARDEN or archetype == Archetype.HEAVY_GUARD or (archetype != Archetype.STAGE_BOSS and health < max_health and max_health >= 4):
		var bar_w := 38.0 if archetype == Archetype.ELITE_WARDEN else 26.0
		var bar_y := -25.0 * visual_scale
		var ratio := clampf(float(health) / float(max_health), 0.0, 1.0)
		draw_rect(Rect2(Vector2(-bar_w * 0.5, bar_y), Vector2(bar_w, 4.5)), Color(0.07, 0.08, 0.13, 0.90), true)
		var fill_col := Color("ff5d78") if archetype == Archetype.ELITE_WARDEN else Color("f0a85c")
		draw_rect(Rect2(Vector2(-bar_w * 0.5, bar_y), Vector2(bar_w * ratio, 4.5)), fill_col, true)


func _draw_assassin(flash: bool) -> void:
	# 隐流/十锁暗杀者：竖向瘦削身形、深紫燕尾残破披风、绯红面巾与寒光反手双刃
	var cloak := Color.WHITE if flash else Color("2b1629")
	var scarf := Color.WHITE if flash else Color("c93b54")
	var skin := Color.WHITE if flash else Color("d8c4bc")
	var sway := sin(anim_phase) * 2.0
	var dir := Vector2.from_angle(facing_angle)
	var side := dir.orthogonal()

	# Swallow-tail ragged cloak
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-7, -3),
			Vector2(7, -3),
			Vector2(10 + sway, 14),
			Vector2(3 + sway * 0.5, 9),
			Vector2(0, 13),
			Vector2(-3 + sway * 0.5, 9),
			Vector2(-10 + sway, 14),
		]),
		cloak
	)
	# Slim torso & crimson assassin scarf
	draw_colored_polygon(PackedVector2Array([Vector2(-6, -4), Vector2(6, -4), Vector2(5, 7), Vector2(-5, 7)]), Color("3e2238") if not flash else Color.WHITE)
	draw_line(Vector2(-6.5, -2.5), Vector2(6.5, -2.5), scarf, 3.2)
	draw_line(Vector2(-4, -2), Vector2(-11 + sway, 3), scarf, 2.2)

	# Hooded head
	draw_circle(Vector2(0, -7.5), 6.5, skin)
	draw_colored_polygon(
		PackedVector2Array([Vector2(0, -16.5), Vector2(8, -7), Vector2(6.5, -3), Vector2(-6.5, -3), Vector2(-8, -7)]),
		cloak
	)
	draw_rect(Rect2(Vector2(-5.2, -7.0), Vector2(10.4, 4.2)), scarf, true)
	# Cold glowing assassin eyes
	draw_line(Vector2(-4.0, -8.2), Vector2(-1.3, -7.7), Color("ffe9a6"), 1.8)
	draw_line(Vector2(4.0, -8.2), Vector2(1.3, -7.7), Color("ffe9a6"), 1.8)

	# Twin curved daggers oriented toward target
	var l_hand := side * -8.0 + Vector2(0, 1)
	var r_hand := side * 8.0 + Vector2(0, 1)
	draw_colored_polygon(PackedVector2Array([l_hand, l_hand + dir * 11.5 - side * 1.5, l_hand + dir * 4.0 - side * 3.8]), Color("e4eefc"))
	draw_colored_polygon(PackedVector2Array([r_hand, r_hand + dir * 11.5 + side * 1.5, r_hand + dir * 4.0 + side * 3.8]), Color("e4eefc"))


func _draw_beast(flash: bool) -> void:
	# 荒原魔狼：顺朝向伸展的横向修长狼躯（对应横向胶囊碰撞体）、背鬃、奔跑四爪与獠牙狼吻
	var fur := Color.WHITE if flash else Color("a84b24")
	var dark_mane := Color.WHITE if flash else Color("3b1a12")
	var highlight := Color.WHITE if flash else Color("e68a45")
	var stride := sin(anim_phase * 1.4) * 3.4

	var flip_y := -1.0 if cos(facing_angle) < 0.0 else 1.0
	draw_set_transform(Vector2.ZERO, facing_angle, Vector2(1.0, flip_y))

	# Running paws & tail along elongated horizontal body (-18..+18)
	draw_line(Vector2(-12, 5), Vector2(-19 - stride, 9), dark_mane, 3.0)
	draw_line(Vector2(-10, -5), Vector2(-16 + stride, -8), dark_mane, 3.0)
	draw_line(Vector2(9, 5), Vector2(15 + stride, 9), dark_mane, 3.2)
	draw_line(Vector2(9, -5), Vector2(14 - stride, -8), dark_mane, 3.2)
	# Jagged tail
	draw_colored_polygon(PackedVector2Array([Vector2(-14, 0), Vector2(-24, -4 + stride * 0.4), Vector2(-21, 3)]), dark_mane)

	# Elongated torso & spiky shoulder mane
	draw_colored_polygon(
		PackedVector2Array([Vector2(-16, -6.5), Vector2(8, -8.5), Vector2(15, -4.5), Vector2(15, 4.5), Vector2(8, 8.5), Vector2(-16, 6.5)]),
		fur
	)
	draw_colored_polygon(
		PackedVector2Array([Vector2(-8, -8), Vector2(6, -10.5), Vector2(11, 0), Vector2(6, 10.5), Vector2(-8, 8), Vector2(-12, 0)]),
		dark_mane
	)
	draw_colored_polygon(PackedVector2Array([Vector2(-4, -6), Vector2(8, -6.5), Vector2(10, 0), Vector2(8, 6.5), Vector2(-4, 6)]), highlight)

	# Wolf head, ears, snout & fangs at +X front
	draw_colored_polygon(PackedVector2Array([Vector2(8, -6), Vector2(5, -13), Vector2(13, -7)]), dark_mane)
	draw_colored_polygon(PackedVector2Array([Vector2(8, 6), Vector2(5, 13), Vector2(13, 7)]), dark_mane)
	draw_colored_polygon(PackedVector2Array([Vector2(9, -6.5), Vector2(21, -3.2), Vector2(22, 0), Vector2(21, 3.2), Vector2(9, 6.5)]), fur)
	draw_line(Vector2(16, -3.2), Vector2(21, -2.2), Color.WHITE, 1.8)
	draw_line(Vector2(16, 3.2), Vector2(21, 2.2), Color.WHITE, 1.8)
	draw_circle(Vector2(13.5, -2.8), 1.9, Color("ff2e4c"))
	draw_circle(Vector2(13.5, 2.8), 1.9, Color("ff2e4c"))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2(visual_scale, visual_scale))


func _draw_heavy(flash: bool) -> void:
	# 雄鹿帝国重盾铁卫：方正宽厚板甲（对应 30x34 矩形碰撞体）、铆钉肩甲、T字铁盔与前举纹章巨型塔盾
	var steel := Color.WHITE if flash else Color("56637a")
	var dark_iron := Color.WHITE if flash else Color("232a38")
	var trim := Color.WHITE if flash else Color("d6b56e")

	# Broad squared plate torso & pauldrons
	draw_rect(Rect2(Vector2(-13.5, -12.0), Vector2(27.0, 25.0)), dark_iron, true)
	draw_rect(Rect2(Vector2(-11.5, -10.0), Vector2(23.0, 21.0)), steel, true)
	draw_rect(Rect2(Vector2(-15.5, -10.5), Vector2(6.5, 12.0)), trim.darkened(0.25), true)
	draw_rect(Rect2(Vector2(9.0, -10.5), Vector2(6.5, 12.0)), trim.darkened(0.25), true)

	# Great helm with glowing T-visor
	draw_rect(Rect2(Vector2(-7.5, -16.5), Vector2(15.0, 12.5)), steel.lightened(0.10), true)
	draw_line(Vector2(-7.5, -16.5), Vector2(7.5, -16.5), trim, 2.2)
	draw_line(Vector2(-4.8, -11.0), Vector2(4.8, -11.0), Color("ffd46b"), 2.2)
	draw_line(Vector2(0.0, -11.0), Vector2(0.0, -6.2), Color("ffd46b"), 2.0)

	# Directional Tower Shield held toward player
	var dir := Vector2.from_angle(facing_angle)
	var side := dir.orthogonal()
	var sh_center := dir * 13.5
	var p1 := sh_center + side * -12.5 - dir * 2.5
	var p2 := sh_center + side * -10.0 + dir * 4.0
	var p3 := sh_center + side * 10.0 + dir * 4.0
	var p4 := sh_center + side * 12.5 - dir * 2.5
	draw_colored_polygon(PackedVector2Array([p1, p2, p3, p4]), dark_iron)
	draw_polyline(PackedVector2Array([p1, p2, p3, p4, p1]), trim, 2.4, true)
	draw_circle(sh_center + dir * 1.5, 3.0, trim)


func _draw_caster(flash: bool) -> void:
	# 黑袍秘术咒师：悬浮旋转法阵底环、黑紫秘术尖帽长袍、骸骨魔杖与幽紫魂火
	var robe := Color.WHITE if flash else Color("4d257a")
	var cloak := Color.WHITE if flash else Color("221138")
	var glow := Color.WHITE if flash else Color("d782ff")
	var float_y := sin(anim_phase * 0.8) * 1.8

	draw_arc(Vector2(0, 6), 12.5, anim_phase * 0.6, anim_phase * 0.6 + 4.6, 20, Color(0.82, 0.45, 1.0, 0.42), 1.6, true)
	draw_colored_polygon(
		PackedVector2Array([Vector2(0, -15 + float_y), Vector2(11.5, 11 + float_y), Vector2(4, 9 + float_y), Vector2(0, 12.5 + float_y), Vector2(-4, 9 + float_y), Vector2(-11.5, 11 + float_y)]),
		cloak
	)
	draw_colored_polygon(PackedVector2Array([Vector2(-7, -4 + float_y), Vector2(7, -4 + float_y), Vector2(9, 9 + float_y), Vector2(-9, 9 + float_y)]), robe)
	# Hood &pointed crown
	draw_circle(Vector2(0, -7.5 + float_y), 6.5, cloak)
	draw_colored_polygon(PackedVector2Array([Vector2(-6, -10 + float_y), Vector2(0, -19 + float_y), Vector2(6, -10 + float_y)]), robe)
	draw_circle(Vector2(-2.6, -7.2 + float_y), 1.6, glow)
	draw_circle(Vector2(2.6, -7.2 + float_y), 1.6, glow)

	# Floating skull/crystal staff
	draw_line(Vector2(10.5, 9.5 + float_y), Vector2(13.0, -13.0 + float_y), Color("c49b66"), 2.4)
	draw_circle(Vector2(13.0, -14.5 + float_y), 4.4, glow)
	draw_circle(Vector2(13.0, -14.5 + float_y), 2.0, Color.WHITE)


func _draw_elite(flash: bool) -> void:
	# 十锁悬赏统领：高大重装鬼面角盔、猩红金边披风、双手斩马巨刃
	var crimson := Color.WHITE if flash else Color("8a1e38")
	var dark_plate := Color.WHITE if flash else Color("231019")
	var gold := Color.WHITE if flash else Color("f2c66d")
	var sway := sin(anim_phase * 0.9) * 2.2

	draw_arc(Vector2.ZERO, 16.5, -anim_phase * 0.4, -anim_phase * 0.4 + 5.0, 28, Color(0.95, 0.78, 0.42, 0.55), 2.0, true)
	# Flowing commander cape
	draw_colored_polygon(
		PackedVector2Array([Vector2(-11, -6), Vector2(11, -6), Vector2(15 + sway, 16), Vector2(0, 13), Vector2(-15 + sway, 16)]),
		crimson
	)
	# Heavy armored chest & horned demon-mask helm
	draw_colored_polygon(PackedVector2Array([Vector2(-11, -8), Vector2(11, -8), Vector2(9, 10), Vector2(-9, 10)]), dark_plate)
	draw_line(Vector2(-11, -8), Vector2(11, -8), gold, 2.4)
	draw_line(Vector2(0, -8), Vector2(0, 8), gold, 1.8)

	draw_colored_polygon(PackedVector2Array([Vector2(-7, -11), Vector2(-17, -22), Vector2(-3, -15)]), gold)
	draw_colored_polygon(PackedVector2Array([Vector2(7, -11), Vector2(17, -22), Vector2(3, -15)]), gold)
	draw_circle(Vector2(0, -11), 7.8, dark_plate)
	draw_circle(Vector2(-3.2, -11.0), 2.0, Color("ffe98a"))
	draw_circle(Vector2(3.2, -11.0), 2.0, Color("ffe98a"))

	# Great zanbato heavy blade
	var dir := Vector2.from_angle(facing_angle)
	var side := dir.orthogonal()
	var hilt := side * 9.0
	draw_line(hilt - dir * 4.0, hilt + dir * 21.0, Color("e8f0ff"), 3.6)
	draw_line(hilt - side * 4.0, hilt + side * 4.0, gold, 2.6)


func _draw_stage_boss(flash: bool) -> void:
	match boss_pattern:
		"frost_warden":
			_draw_boss_frost_warden(flash)
		"black_drake":
			_draw_boss_black_drake(flash)
		"wailing_colossus":
			_draw_boss_wailing_colossus(flash)
		"golden_blademaster":
			_draw_boss_golden_blademaster(flash)
		_:
			_draw_boss_doomsday_arbiter(flash)


func _draw_boss_frost_warden(flash: bool) -> void:
	# 第1年首领：冰封追猎统领·霜骸（寒晶棱甲、五簇扇形冰棘背刺、冰冠铁面、冰魄巨枪）
	var ice := Color.WHITE if flash else Color("66d4ff")
	var deep := Color.WHITE if flash else Color("172b42")
	var frost_white := Color("e6f9ff")

	draw_arc(Vector2.ZERO, 19.5, anim_phase * 0.35, anim_phase * 0.35 + TAU, 36, Color(ice.r, ice.g, ice.b, 0.52), 2.2, true)
	# 5 Crystalline back-spikes
	for i in range(-2, 3):
		var a := -PI * 0.5 + float(i) * 0.38
		var tip := Vector2.from_angle(a) * (24.0 if i == 0 else 20.5)
		var b_l := Vector2.from_angle(a - 0.18) * 10.0
		var b_r := Vector2.from_angle(a + 0.18) * 10.0
		draw_colored_polygon(PackedVector2Array([b_l, tip, b_r]), ice if abs(i) % 2 == 0 else frost_white)

	# Tall armored knight silhouette (matches tall capsule)
	draw_colored_polygon(PackedVector2Array([Vector2(-12, -8), Vector2(12, -8), Vector2(9, 15), Vector2(0, 18), Vector2(-9, 15)]), deep)
	draw_colored_polygon(PackedVector2Array([Vector2(-15, -10), Vector2(-8, -13), Vector2(-8, -3), Vector2(-15, -4)]), ice.darkened(0.2))
	draw_colored_polygon(PackedVector2Array([Vector2(15, -10), Vector2(8, -13), Vector2(8, -3), Vector2(15, -4)]), ice.darkened(0.2))
	draw_colored_polygon(PackedVector2Array([Vector2(0, -6), Vector2(5, 2), Vector2(0, 11), Vector2(-5, 2)]), ice)

	# Frost crown helm
	draw_circle(Vector2(0, -12), 7.5, deep)
	draw_colored_polygon(PackedVector2Array([Vector2(-7, -15), Vector2(-5, -24), Vector2(0, -18), Vector2(5, -24), Vector2(7, -15)]), frost_white)
	draw_circle(Vector2(-2.8, -12.0), 1.9, frost_white)
	draw_circle(Vector2(2.8, -12.0), 1.9, frost_white)

	# Ice Lance aimed toward target
	var dir := Vector2.from_angle(facing_angle)
	var side := dir.orthogonal()
	var base := side * 10.0
	draw_line(base - dir * 8.0, base + dir * 20.0, frost_white, 2.8)
	draw_colored_polygon(PackedVector2Array([base + dir * 28.0, base + dir * 16.0 + side * 4.2, base + dir * 16.0 - side * 4.2]), ice)


func _draw_boss_black_drake(flash: bool) -> void:
	# 第2年首领：黑龙窟凶兽·暗鳞（横向宽幅熔鳞黑龙躯干、拍动双翼、棘尾与烈焰龙首）
	var scale_dark := Color.WHITE if flash else Color("281816")
	var magma := Color.WHITE if flash else Color("ff7838")
	var wing_col := Color.WHITE if flash else Color("4a2019")
	var flap := sin(anim_phase * 1.1) * 4.2

	var flip_y := -1.0 if cos(facing_angle) < 0.0 else 1.0
	draw_set_transform(Vector2.ZERO, facing_angle, Vector2(1.0, flip_y))

	# Sweeping dragon wings
	draw_colored_polygon(PackedVector2Array([Vector2(-2, -6), Vector2(-12, -26 - flap), Vector2(4, -22 - flap), Vector2(8, -7)]), wing_col)
	draw_colored_polygon(PackedVector2Array([Vector2(-2, 6), Vector2(-12, 26 + flap), Vector2(4, 22 + flap), Vector2(8, 7)]), wing_col)
	draw_line(Vector2(-2, -6), Vector2(-12, -26 - flap), magma, 2.0)
	draw_line(Vector2(-2, 6), Vector2(-12, 26 + flap), magma, 2.0)

	# Heavy spiked tail & elongated drake body (-22..+22)
	draw_colored_polygon(PackedVector2Array([Vector2(-13, -4), Vector2(-27, -2 + flap * 0.4), Vector2(-13, 4)]), scale_dark)
	draw_colored_polygon(
		PackedVector2Array([Vector2(-16, -9), Vector2(9, -11), Vector2(16, -6), Vector2(16, 6), Vector2(9, 11), Vector2(-16, 9)]),
		scale_dark
	)
	# Glowing magma dorsal cracks
	for x_off in [-10.0, -3.0, 4.0]:
		draw_line(Vector2(x_off, -6.5), Vector2(x_off + 3.0, 6.5), magma, 2.0)

	# Horned Dragon Head
	draw_colored_polygon(PackedVector2Array([Vector2(11, -7), Vector2(3, -15), Vector2(15, -8)]), Color("ffd08a"))
	draw_colored_polygon(PackedVector2Array([Vector2(11, 7), Vector2(3, 15), Vector2(15, 8)]), Color("ffd08a"))
	draw_colored_polygon(PackedVector2Array([Vector2(12, -8), Vector2(25, -4), Vector2(26, 0), Vector2(25, 4), Vector2(12, 8)]), scale_dark)
	draw_circle(Vector2(17.5, -3.5), 2.2, magma)
	draw_circle(Vector2(17.5, 3.5), 2.2, magma)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2(visual_scale, visual_scale))


func _draw_boss_wailing_colossus(flash: bool) -> void:
	# 第3年首领：神弃守卫·哀嚎魔像（64x68 巨型方形断碑石躯、紫黑怨魂裂纹与胸口竖瞳符文核心）
	var monolith := Color.WHITE if flash else Color("2b2338")
	var stone_edge := Color.WHITE if flash else Color("53456b")
	var soul := Color.WHITE if flash else Color("c96eff")

	# Massive rectangular stone body + Asymmetric monolith fists
	draw_rect(Rect2(Vector2(-16, -17), Vector2(32, 34)), monolith, true)
	draw_rect(Rect2(Vector2(-16, -17), Vector2(32, 34)), stone_edge, false, 2.6)
	draw_rect(Rect2(Vector2(-22, -11), Vector2(7, 23)), stone_edge.darkened(0.15), true)
	draw_rect(Rect2(Vector2(15, -11), Vector2(7, 23)), stone_edge.darkened(0.15), true)

	# Broken tablet crown & glowing soul fissures
	draw_colored_polygon(PackedVector2Array([Vector2(-12, -17), Vector2(-8, -24), Vector2(-1, -19), Vector2(7, -25), Vector2(12, -17)]), stone_edge)
	draw_line(Vector2(-13, -12), Vector2(-5, -3), soul, 2.0)
	draw_line(Vector2(13, -10), Vector2(5, -2), soul, 2.0)
	draw_line(Vector2(-11, 12), Vector2(-4, 4), soul, 2.0)
	draw_line(Vector2(11, 12), Vector2(4, 4), soul, 2.0)

	# Wailing vertical rune-eye core in chest
	draw_circle(Vector2(0, 0), 7.2, Color("160c24"))
	draw_circle(Vector2(0, 0), 5.4, soul)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -4.5), Vector2(1.8, 0), Vector2(0, 4.5), Vector2(-1.8, 0)]), Color.WHITE)


func _draw_boss_golden_blademaster(flash: bool) -> void:
	# 第5年首领：黄金剑卫·王之武者（黄金圣铠、白金披风、背后悬浮六柄黄金剑翼与王者巨剑）
	var gold := Color.WHITE if flash else Color("ffd25a")
	var bronze := Color.WHITE if flash else Color("8c621e")
	var cape := Color.WHITE if flash else Color("f2efe6")

	# 6 Floating Golden Sword-Wings fanned behind
	for i in range(6):
		var side_sign := -1.0 if i < 3 else 1.0
		var idx := i % 3
		var a := -PI * 0.5 + side_sign * (0.48 + float(idx) * 0.34) + sin(anim_phase + float(i)) * 0.05
		var p_in := Vector2.from_angle(a) * 11.0
		var p_out := Vector2.from_angle(a) * 25.0
		draw_line(p_in, p_out, gold, 3.0)
		draw_circle(p_in, 2.0, Color.WHITE)

	# White-gold royal cape & tall sovereign armor
	draw_colored_polygon(PackedVector2Array([Vector2(-11, -7), Vector2(11, -7), Vector2(14, 17), Vector2(-14, 17)]), cape.darkened(0.15))
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -8), Vector2(10, -8), Vector2(8, 13), Vector2(-8, 13)]), bronze)
	draw_colored_polygon(PackedVector2Array([Vector2(-6, -6), Vector2(6, -6), Vector2(4, 11), Vector2(-4, 11)]), gold)

	# Royal Visor & Crown
	draw_circle(Vector2(0, -12), 7.0, bronze)
	draw_colored_polygon(PackedVector2Array([Vector2(-7, -14), Vector2(-5, -22), Vector2(0, -17), Vector2(5, -22), Vector2(7, -14)]), gold)
	draw_line(Vector2(-4.2, -12.0), Vector2(4.2, -12.0), Color.WHITE, 2.2)

	# Sovereign Golden Greatsword
	var dir := Vector2.from_angle(facing_angle)
	var side := dir.orthogonal()
	var g_pos := dir * 8.0 + side * 8.0
	draw_colored_polygon(PackedVector2Array([g_pos + dir * 24.0, g_pos + side * 3.8, g_pos - side * 3.8]), gold)
	draw_line(g_pos - side * 6.0, g_pos + side * 6.0, Color.WHITE, 2.4)


func _draw_boss_doomsday_arbiter(flash: bool) -> void:
	# 第18年首领：宿命化身·终焉裁决者（巨型三重逆转神魔法环、六翼黑炎圣金光羽与终焉之眼）
	var crimson := Color.WHITE if flash else Color("ff3d68")
	var obsidian := Color.WHITE if flash else Color("160b18")
	var divine_gold := Color.WHITE if flash else Color("ffe08c")

	draw_arc(Vector2.ZERO, 21.5, anim_phase * 0.5, anim_phase * 0.5 + 4.8, 32, crimson, 2.4, true)
	draw_arc(Vector2.ZERO, 17.5, -anim_phase * 0.7, -anim_phase * 0.7 + 4.5, 28, divine_gold, 1.8, true)

	# Six Seraph-Demon Wings
	for pair_idx in range(3):
		var y_off := -7.0 + float(pair_idx) * 6.5
		var span := 25.0 - float(pair_idx) * 2.5
		var col := crimson if pair_idx % 2 == 0 else divine_gold
		draw_colored_polygon(PackedVector2Array([Vector2(-7, y_off), Vector2(-span, y_off - 8.0), Vector2(-span + 5.0, y_off + 2.0)]), col.darkened(0.15))
		draw_colored_polygon(PackedVector2Array([Vector2(7, y_off), Vector2(span, y_off - 8.0), Vector2(span - 5.0, y_off + 2.0)]), col.darkened(0.15))

	# Central hooded avatar & Eye of Destiny
	draw_circle(Vector2.ZERO, 12.5, obsidian)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -21), Vector2(9, -9), Vector2(7, 13), Vector2(0, 17), Vector2(-7, 13), Vector2(-9, -9)]), obsidian)
	draw_circle(Vector2(0, -3), 5.5, crimson)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -7.5), Vector2(2.0, -3.0), Vector2(0, 1.5), Vector2(-2.0, -3.0)]), Color.WHITE)
