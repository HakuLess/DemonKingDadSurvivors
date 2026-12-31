extends CharacterBody2D
class_name PrototypePlayer

signal health_changed(current: int, maximum: int)
signal damage_taken(amount: int, current: int, maximum: int)
signal storm_triggered(world_position: Vector2, radius: float, hit_count: int)
signal leaf_intercepted_orb(world_position: Vector2)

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
var terrain_speed_factor: float = 1.0

var attack_timer: float = 0.0
var invulnerability_timer: float = 0.0
var base_invuln_duration: float = 0.68
var hurt_flash_timer: float = 0.0
var hp_trail_ratio: float = 1.0
var regen_interval: float = 0.0
var regen_timer: float = 0.0

# Meta & Hell modifiers
var cooldown_mult: float = 1.0
var damage_mult: float = 1.0
var knockback_mult: float = 1.0
var magnet_bonus: float = 0.0
var kill_heal_threshold: int = 0
var kill_heal_counter: int = 0
var void_blade_active: bool = false

# Third Sword: Summer Storm
var storm_skill_range: float = STORM_BASE_RANGE
var storm_skill_cooldown: float = STORM_BASE_COOLDOWN
var storm_skill_damage: int = STORM_BASE_DAMAGE
var storm_skill_timer: float = 0.0
var storm_effect_timer: float = 0.0

# Second Sword: Chongming (orbiting phantom rapiers)
var chongming_blade_count: int = 0
var chongming_damage: int = 1
var chongming_spin_speed: float = 3.9
var chongming_angle: float = 0.0
var chongming_hit_cooldowns: Dictionary = {}

# Fourth Sword: Lian (entangling sword-thread domain)
var lian_level: int = 0
var lian_radius: float = 158.0
var lian_tick_timer: float = 0.0
var lian_phase: float = 0.0

# Fifth Sword: Luoye (falling leaf interceptor & precision seeker)
var luoye_level: int = 0
var luoye_timer: float = 0.0

# Sixth Sword: Yue Zhi Fei (Moon Gate giant crescent wave)
var moon_gate_level: int = 0
var moon_gate_timer: float = 0.0

# Fourth Hell: Nebula Right Eye (doom curse)
var nebula_eye_level: int = 0
var nebula_curse_timer: float = 0.0

# Fifth Hell: Black Armor & Shadow Thralls
var minion_count: int = 0
var shadow_minions: Array[Dictionary] = []

var skill_levels: Dictionary = {}
var aim_direction: Vector2 = Vector2.RIGHT
var facing_x: float = 1.0
var walk_phase: float = 0.0
var sword_swing_timer: float = 0.0


func _ready() -> void:
	add_to_group("player")
	collision_mask = 4 # Collide with Layer 3 terrain pillars
	reset_for_run()


func _physics_process(delta: float) -> void:
	if not controls_enabled:
		velocity = Vector2.ZERO
		return

	attack_timer = maxf(attack_timer - delta, 0.0)
	invulnerability_timer = maxf(invulnerability_timer - delta, 0.0)
	hurt_flash_timer = maxf(hurt_flash_timer - delta, 0.0)
	var target_hp_ratio := clampf(float(health) / float(maxi(max_health, 1)), 0.0, 1.0)
	if hp_trail_ratio > target_hp_ratio:
		hp_trail_ratio = move_toward(hp_trail_ratio, target_hp_ratio, 0.75 * delta)
	else:
		hp_trail_ratio = target_hp_ratio
	storm_skill_timer = maxf(storm_skill_timer - delta, 0.0)
	storm_effect_timer = maxf(storm_effect_timer - delta, 0.0)
	sword_swing_timer = maxf(sword_swing_timer - delta, 0.0)
	lian_phase += delta * 2.4

	if regen_interval > 0.0 and health > 0 and health < max_health:
		regen_timer += delta
		if regen_timer >= regen_interval:
			regen_timer = 0.0
			heal(1)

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

	velocity = direction * move_speed * terrain_speed_factor
	move_and_slide()
	global_position.x = clampf(global_position.x, -920.0, 920.0)
	global_position.y = clampf(global_position.y, -620.0, 620.0)

	_try_auto_attack()
	_process_chongming(delta)
	_try_summer_storm()
	_process_lian_domain(delta)
	_process_luoye(delta)
	_process_moon_gate(delta)
	_process_nebula_eye(delta)
	_process_shadow_minions(delta)
	queue_redraw()


func reset_for_run(meta_mods: Dictionary = {}) -> void:
	var flat_dmg := int(meta_mods.get("flat_damage_bonus", 0))
	cooldown_mult = float(meta_mods.get("cooldown_mult", 1.0))
	damage_mult = float(meta_mods.get("damage_mult", 1.0))
	knockback_mult = float(meta_mods.get("knockback_mult", 1.0))
	magnet_bonus = float(meta_mods.get("magnet_bonus", 0.0))
	kill_heal_threshold = int(meta_mods.get("kill_heal_threshold", 0))
	kill_heal_counter = 0
	regen_interval = float(meta_mods.get("regen_interval", 0.0))
	regen_timer = 0.0
	void_blade_active = bool(meta_mods.get("void_blade_active", false))

	max_health = BASE_MAX_HEALTH + int(meta_mods.get("bonus_hp", 0))
	move_speed = BASE_MOVE_SPEED * float(meta_mods.get("move_speed_mult", 1.0))
	attack_range = BASE_ATTACK_RANGE + float(meta_mods.get("attack_range_bonus", 0.0))
	attack_cooldown = BASE_ATTACK_COOLDOWN * cooldown_mult
	projectile_damage = BASE_PROJECTILE_DAMAGE + flat_dmg
	projectile_pierce = BASE_PROJECTILE_PIERCE + (2 if void_blade_active else 0)
	projectile_speed = BASE_PROJECTILE_SPEED
	health = max_health
	global_position = Vector2.ZERO
	move_override = Vector2.ZERO
	terrain_speed_factor = 1.0
	attack_timer = 0.0
	invulnerability_timer = 0.0
	base_invuln_duration = float(meta_mods.get("invuln_duration", 0.68))
	hurt_flash_timer = 0.0
	hp_trail_ratio = 1.0

	storm_skill_range = STORM_BASE_RANGE
	storm_skill_cooldown = STORM_BASE_COOLDOWN * cooldown_mult
	storm_skill_damage = STORM_BASE_DAMAGE + flat_dmg
	storm_skill_timer = 0.0
	storm_effect_timer = 0.0

	chongming_blade_count = 0
	chongming_damage = 1 + int(flat_dmg / 2)
	chongming_spin_speed = 3.9
	chongming_angle = 0.0
	chongming_hit_cooldowns.clear()

	lian_level = 0
	lian_radius = 158.0
	lian_tick_timer = 0.0

	luoye_level = 0
	luoye_timer = 0.0

	moon_gate_level = 0
	moon_gate_timer = 0.0

	nebula_eye_level = int(meta_mods.get("nebula_eye_level", 0))
	nebula_curse_timer = 0.8

	minion_count = int(meta_mods.get("minion_count", 0))
	_rebuild_shadow_minions()

	skill_levels = {
		"anmie_damage": 1,
		"jian_shang": 0,
		"chongming": 0,
		"storm_wider": 1,
		"storm_stronger": 1,
		"jian_lian": 0,
		"jian_luoye": 0,
		"yue_zhi_fei": 0,
		"hell_nebula": nebula_eye_level,
		"hell_minion": minion_count,
		"guardian_bread": 0,
		"snow_step": 0,
	}
	aim_direction = Vector2.RIGHT
	facing_x = 1.0
	walk_phase = 0.0
	sword_swing_timer = 0.0
	health_changed.emit(health, max_health)
	queue_redraw()


func _scaled_damage(raw_dmg: int) -> int:
	return maxi(int(round(float(raw_dmg) * damage_mult)), 1)


func get_skill_level(upgrade_id: String) -> int:
	return int(skill_levels.get(upgrade_id, 0))


func heal(amount: int) -> void:
	if health <= 0 or amount <= 0:
		return
	var prev := health
	health = mini(health + amount, max_health)
	if health != prev:
		health_changed.emit(health, max_health)


func on_enemy_killed() -> void:
	if kill_heal_threshold <= 0:
		return
	kill_heal_counter += 1
	if kill_heal_counter >= kill_heal_threshold:
		kill_heal_counter = 0
		heal(1)


func take_damage(amount: int) -> void:
	if invulnerability_timer > 0.0 or health <= 0:
		return
	var final_dmg := maxi(amount, 1)
	if minion_count > 0 and final_dmg > 1:
		final_dmg -= 1 # Fifth Hell black armor mitigation
	health = maxi(health - final_dmg, 0)
	invulnerability_timer = base_invuln_duration
	hurt_flash_timer = 0.28
	damage_taken.emit(final_dmg, health, max_health)
	health_changed.emit(health, max_health)
	queue_redraw()


func apply_upgrade(upgrade_id: String) -> void:
	skill_levels[upgrade_id] = get_skill_level(upgrade_id) + 1
	match upgrade_id:
		"jian_shang", "faster_attack":
			attack_cooldown = maxf(attack_cooldown * 0.83, 0.22)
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
			storm_skill_cooldown = maxf(storm_skill_cooldown * 0.93, 2.5)
		"storm_stronger":
			storm_skill_damage += 2
		"jian_lian":
			lian_level += 1
			if lian_level > 1:
				lian_radius += 22.0
		"jian_luoye":
			luoye_level += 1
			luoye_timer = minf(luoye_timer, 0.3)
		"yue_zhi_fei":
			moon_gate_level += 1
			moon_gate_timer = minf(moon_gate_timer, 0.4)
		"hell_nebula":
			nebula_eye_level += 1
			nebula_curse_timer = minf(nebula_curse_timer, 0.3)
		"hell_minion":
			minion_count = mini(minion_count + 1, 4)
			_rebuild_shadow_minions()
		"guardian_bread", "more_health":
			max_health += 3
			health = mini(health + 3, max_health)
			health_changed.emit(health, max_health)
		"snow_step", "faster_move":
			move_speed *= 1.13
	queue_redraw()


func _rebuild_shadow_minions() -> void:
	while shadow_minions.size() < minion_count:
		var idx := shadow_minions.size()
		var offset := Vector2.from_angle(TAU * float(idx) / 3.0) * 44.0
		shadow_minions.append({
			"pos": global_position + offset,
			"cd": 0.0,
		})
	if shadow_minions.size() > minion_count:
		shadow_minions.resize(minion_count)


func _find_nearest_enemy(max_dist: float) -> Node2D:
	var best: Node2D = null
	var best_sq := max_dist * max_dist
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate):
			continue
		var enemy := candidate as Node2D
		if enemy == null:
			continue
		var d2 := global_position.distance_squared_to(enemy.global_position)
		if d2 < best_sq:
			best_sq = d2
			best = enemy
	return best


func _try_auto_attack() -> void:
	if attack_timer > 0.0:
		return
	var target := _find_nearest_enemy(attack_range)
	if target == null:
		return
	aim_direction = global_position.direction_to(target.global_position)
	if absf(aim_direction.x) > 0.1:
		facing_x = signf(aim_direction.x)
	sword_swing_timer = 0.22
	var projectile := PROJECTILE_SCENE.instantiate() as PrototypeProjectile
	get_parent().add_child(projectile)
	var kind := "void_anmie" if void_blade_active else "anmie"
	projectile.configure(
		global_position + aim_direction * 14.0,
		target,
		_scaled_damage(projectile_damage),
		projectile_pierce,
		projectile_speed,
		kind,
		155.0 * knockback_mult
	)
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

	var blades := _get_chongming_positions()
	var dmg := _scaled_damage(chongming_damage)
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate):
			continue
		var enemy := candidate as Node2D
		if enemy == null:
			continue
		var id := enemy.get_instance_id()
		if chongming_hit_cooldowns.has(id):
			continue
		var extra_r := maxf(float(enemy.get("hit_radius")) - 11.0, 0.0) if enemy.get("hit_radius") != null else 0.0
		var hit_sq := (CHONGMING_HIT_RADIUS + extra_r) * (CHONGMING_HIT_RADIUS + extra_r)
		for blade_world in blades:
			if blade_world.distance_squared_to(enemy.global_position) <= hit_sq:
				var push_dir := global_position.direction_to(enemy.global_position)
				enemy.call("take_damage", dmg, push_dir * 95.0 * knockback_mult, "chongming")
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
	var dmg := _scaled_damage(storm_skill_damage)
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate):
			continue
		var enemy := candidate as Node2D
		if enemy == null:
			continue
		var extra_r := maxf(float(enemy.get("hit_radius")) - 11.0, 0.0) if enemy.get("hit_radius") != null else 0.0
		var eff_range := storm_skill_range + extra_r
		if global_position.distance_squared_to(enemy.global_position) > eff_range * eff_range:
			continue
		var radial_dir := global_position.direction_to(enemy.global_position)
		if radial_dir.length_squared() < 0.001:
			radial_dir = Vector2.RIGHT
		enemy.call("take_damage", dmg, radial_dir * STORM_BASE_KNOCKBACK * knockback_mult, "storm")
		hit_count += 1

	if hit_count <= 0:
		return
	storm_skill_timer = storm_skill_cooldown
	storm_effect_timer = STORM_EFFECT_DURATION
	storm_triggered.emit(global_position, storm_skill_range, hit_count)


func _process_lian_domain(delta: float) -> void:
	if lian_level <= 0:
		return
	var slow_factor := clampf(0.62 - float(lian_level - 1) * 0.06, 0.42, 0.62)
	lian_tick_timer -= delta
	var deal_tick := lian_tick_timer <= 0.0
	if deal_tick:
		lian_tick_timer = 0.56 * cooldown_mult
	var tick_dmg := _scaled_damage(1 + int(lian_level / 2))
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate):
			continue
		var enemy := candidate as Node2D
		if enemy == null:
			continue
		var extra_r := maxf(float(enemy.get("hit_radius")) - 11.0, 0.0) if enemy.get("hit_radius") != null else 0.0
		var eff_r := lian_radius + extra_r
		if global_position.distance_squared_to(enemy.global_position) <= eff_r * eff_r:
			enemy.call("apply_entangle", 0.25, slow_factor)
			if deal_tick:
				enemy.call("take_damage", tick_dmg, Vector2.ZERO, "lian")


func _process_luoye(delta: float) -> void:
	if luoye_level <= 0:
		return
	luoye_timer -= delta
	if luoye_timer > 0.0:
		return

	var acted := false
	# 1. Intercept nearby hostile projectiles ("切断暴风的落叶")
	var intercept_limit := 1 + luoye_level
	var intercepted := 0
	var guard_sq := 220.0 * 220.0
	for orb in get_tree().get_nodes_in_group("enemy_projectiles"):
		if not is_instance_valid(orb):
			continue
		var node := orb as Node2D
		if node != null and global_position.distance_squared_to(node.global_position) <= guard_sq:
			leaf_intercepted_orb.emit(node.global_position)
			node.remove_from_group("enemy_projectiles")
			node.queue_free()
			intercepted += 1
			acted = true
			if intercepted >= intercept_limit:
				break

	# 2. Launch seeking Falling Leaf blade toward highest-HP enemy in range
	var best_target: Node2D = null
	var best_hp := -1
	var seek_sq := (attack_range + 40.0) * (attack_range + 40.0)
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate):
			continue
		var enemy := candidate as Node2D
		if enemy == null or global_position.distance_squared_to(enemy.global_position) > seek_sq:
			continue
		var hp_val := int(enemy.get("health"))
		if hp_val > best_hp:
			best_hp = hp_val
			best_target = enemy

	if best_target != null and get_parent() != null:
		var leaf_count := 1 + int(luoye_level / 2)
		var leaf_dmg := _scaled_damage(projectile_damage + 1 + luoye_level)
		for i in range(leaf_count):
			var leaf := PROJECTILE_SCENE.instantiate() as PrototypeProjectile
			get_parent().add_child(leaf)
			var spread := Vector2.from_angle(float(i) * 0.5) * 10.0
			leaf.configure(global_position + spread, best_target, leaf_dmg, 2, 680.0, "falling_leaf", 130.0)
		acted = true

	if acted:
		luoye_timer = maxf(2.2 * cooldown_mult - float(luoye_level - 1) * 0.22, 0.95)


func _process_moon_gate(delta: float) -> void:
	if moon_gate_level <= 0:
		return
	moon_gate_timer -= delta
	if moon_gate_timer > 0.0:
		return
	var target := _find_nearest_enemy(attack_range + 80.0)
	if target == null or get_parent() == null:
		return
	var dir := global_position.direction_to(target.global_position)
	var arc := PROJECTILE_SCENE.instantiate() as PrototypeProjectile
	get_parent().add_child(arc)
	var dmg := _scaled_damage(4 + moon_gate_level * 3)
	arc.configure_directional(global_position + dir * 18.0, dir, dmg, 99, 440.0, "moon_gate", 265.0 * knockback_mult)
	moon_gate_timer = maxf(5.5 * cooldown_mult - float(moon_gate_level - 1) * 0.45, 2.6)


func _process_nebula_eye(delta: float) -> void:
	if nebula_eye_level <= 0:
		return
	nebula_curse_timer -= delta
	if nebula_curse_timer > 0.0:
		return
	var best_enemy: Node2D = null
	var best_hp := -1
	var r_sq := 430.0 * 430.0
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate):
			continue
		var enemy := candidate as Node2D
		if enemy == null or global_position.distance_squared_to(enemy.global_position) > r_sq:
			continue
		if float(enemy.get("nebula_curse_timer")) > 0.2:
			continue
		var hp_val := int(enemy.get("health"))
		if hp_val > best_hp:
			best_hp = hp_val
			best_enemy = enemy
	if best_enemy != null:
		best_enemy.call("apply_nebula_curse", 6.5, _scaled_damage(4 + nebula_eye_level * 2))
		nebula_curse_timer = maxf(3.3 * cooldown_mult - float(nebula_eye_level - 1) * 0.4, 1.4)


func _process_shadow_minions(delta: float) -> void:
	if shadow_minions.is_empty():
		return
	var bite_dmg := _scaled_damage(2 + minion_count)
	for i in range(shadow_minions.size()):
		var m: Dictionary = shadow_minions[i]
		var mpos: Vector2 = m["pos"]
		var mcd := maxf(float(m["cd"]) - delta, 0.0)
		var target: Node2D = null
		var best_sq := 320.0 * 320.0
		for candidate in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(candidate):
				continue
			var enemy := candidate as Node2D
			if enemy == null:
				continue
			var d2 := mpos.distance_squared_to(enemy.global_position)
			if d2 < best_sq:
				best_sq = d2
				target = enemy
		if target != null:
			mpos = mpos.move_toward(target.global_position, 225.0 * delta)
			if mcd <= 0.0 and mpos.distance_squared_to(target.global_position) <= 24.0 * 24.0:
				var dir := global_position.direction_to(target.global_position)
				target.call("take_damage", bite_dmg, dir * 110.0, "anmie")
				mcd = 0.55 * cooldown_mult
		else:
			var rest_pos := global_position + Vector2.from_angle(walk_phase * 0.35 + TAU * float(i) / float(maxi(shadow_minions.size(), 1))) * 46.0
			mpos = mpos.move_toward(rest_pos, 210.0 * delta)
		m["pos"] = mpos
		m["cd"] = mcd
		shadow_minions[i] = m


func _draw() -> void:
	# 0. Fourth Sword: Lian entangling sword-thread domain
	if lian_level > 0:
		draw_circle(Vector2.ZERO, lian_radius, Color(0.76, 0.28, 0.68, 0.06))
		draw_arc(Vector2.ZERO, lian_radius, 0.0, TAU, 64, Color(0.94, 0.52, 0.86, 0.28), 1.6, true)
		for i in range(6):
			var a1 := lian_phase + TAU * float(i) / 6.0
			var a2 := a1 + 2.25
			draw_line(Vector2.from_angle(a1) * lian_radius, Vector2.from_angle(a2) * lian_radius, Color(0.92, 0.48, 0.86, 0.16), 1.2)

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
			draw_colored_polygon(PackedVector2Array([pos + tangent * 13.0, pos - tangent * 7.0 + normal * 3.0, pos - tangent * 7.0 - normal * 3.0]), Color("a6fff0"))
			draw_line(pos - tangent * 7.0, pos - tangent * 12.0, Color("3bc9b0"), 2.0)

	# 4. Fifth Hell: Shadow Thralls (drawn in player's local space)
	for m in shadow_minions:
		var local_m: Vector2 = Vector2(m["pos"]) - global_position
		draw_circle(local_m, 9.0, Color(0.14, 0.08, 0.22, 0.88))
		draw_colored_polygon(PackedVector2Array([local_m + Vector2(-6, -4), local_m + Vector2(-10, -12), local_m + Vector2(-2, -8)]), Color("9b6bff"))
		draw_colored_polygon(PackedVector2Array([local_m + Vector2(6, -4), local_m + Vector2(10, -12), local_m + Vector2(2, -8)]), Color("9b6bff"))
		draw_circle(local_m + Vector2(-2.6, -1.0), 1.4, Color("ff3b6b"))
		draw_circle(local_m + Vector2(2.6, -1.0), 1.4, Color("ff3b6b"))

	# 5. Protagonist Baichi + Baby Bread + Magic Sword Anmie
	var flash := invulnerability_timer > 0.0 and int(invulnerability_timer * 20.0) % 2 == 0
	var bob := sin(walk_phase) * 1.4 if velocity.length_squared() > 4.0 else 0.0

	draw_set_transform(Vector2(0, 14), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 14.0, Color(0.03, 0.04, 0.07, 0.52))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var cloak_color := Color("f6e4ff") if flash else (Color("171326") if minion_count > 0 else Color("1d2231"))
	var cloak_trim := Color("ffffff") if flash else (Color("8d5cff") if minion_count > 0 else Color("343d56"))
	var flare := clampf(-velocity.x * 0.02, -4.0, 4.0)
	draw_colored_polygon(
		PackedVector2Array([Vector2(-8, -3 + bob), Vector2(8, -3 + bob), Vector2(13 + flare, 13 + bob), Vector2(3 + flare, 11 + bob), Vector2(-2 + flare, 14 + bob), Vector2(-13 + flare, 12 + bob)]),
		cloak_color
	)
	draw_line(Vector2(-8, -2 + bob), Vector2(-12 + flare, 12 + bob), cloak_trim, 1.6)
	draw_line(Vector2(8, -2 + bob), Vector2(12 + flare, 13 + bob), cloak_trim, 1.6)

	var baby_pos := Vector2(-8.5 * facing_x, -3.5 + bob * 0.8)
	draw_circle(baby_pos + Vector2(0, 3.5), 5.8, Color("f3e7d3"))
	draw_circle(baby_pos, 4.6, Color("ffe5d4"))
	draw_arc(baby_pos + Vector2(0, -0.8), 4.8, PI * 0.92, TAU * 1.04, 12, Color("f59ab5"), 3.2, true)
	draw_circle(baby_pos + Vector2(-1.4, 0.4), 1.0, Color("49d17d"))
	draw_circle(baby_pos + Vector2(1.4, 0.4), 1.0, Color("49d17d"))

	draw_circle(Vector2(0, -6.5 + bob), 7.8, Color("f0ded0") if not flash else Color.WHITE)
	draw_line(Vector2(-7.5, -1.5 + bob), Vector2(7.5, -1.5 + bob), Color("3c2330"), 3.0)

	var hair_col := Color("141722")
	draw_arc(Vector2(0, -8.2 + bob), 8.2, PI * 0.88, TAU * 1.06, 16, hair_col, 4.8, true)
	draw_colored_polygon(
		PackedVector2Array([Vector2(-7.5, -10 + bob), Vector2(-3.5, -4.5 + bob), Vector2(-0.5, -9.5 + bob), Vector2(3.0, -4.8 + bob), Vector2(7.5, -10 + bob), Vector2(0, -15.5 + bob)]),
		hair_col
	)

	var eye_shift := facing_x * 1.1
	draw_line(Vector2(-4.2 + eye_shift, -5.2 + bob), Vector2(-1.6 + eye_shift, -5.0 + bob), Color("233047"), 1.8)
	if nebula_eye_level > 0:
		# Fourth Hell: Nebula Right Eye glowing crimson-magenta
		draw_circle(Vector2(2.9 + eye_shift, -5.1 + bob), 2.3, Color("ff2e6e"))
		draw_circle(Vector2(2.9 + eye_shift, -5.1 + bob), 1.0, Color("ffb8ff"))
	else:
		draw_line(Vector2(1.6 + eye_shift, -5.0 + bob), Vector2(4.2 + eye_shift, -5.2 + bob), Color("233047"), 1.8)

	var swing_offset := sin((1.0 - sword_swing_timer / 0.22) * PI) * 0.85 if sword_swing_timer > 0.0 else 0.0
	var sword_angle := aim_direction.angle() + swing_offset
	var sword_dir := Vector2.from_angle(sword_angle)
	var sword_n := sword_dir.orthogonal()
	var hilt_base := Vector2(8.5 * facing_x, 1.5 + bob)
	var guard_pos := hilt_base + sword_dir * 5.0
	var blade_len := 26.0 if void_blade_active else 22.0
	var blade_tip := guard_pos + sword_dir * blade_len
	draw_line(hilt_base - sword_dir * 3.0, guard_pos, Color("3c3244"), 2.8)
	draw_colored_polygon(PackedVector2Array([blade_tip, guard_pos + sword_n * 4.0, guard_pos - sword_n * 4.0]), Color("13131c"))
	draw_line(blade_tip, guard_pos + sword_n * 4.0, Color("ff2e6e") if void_blade_active else Color("eb3652"), 1.8)
	draw_line(guard_pos - sword_n * 6.0, guard_pos + sword_n * 6.0, Color("b99156"), 2.4)
	draw_circle(guard_pos, 2.6, Color("ff2948"))

	# 6. Under-foot World-Space Health Bar + Hurt Decay Chunk
	if controls_enabled or health < max_health:
		if hurt_flash_timer > 0.0:
			var ring_a := clampf(hurt_flash_timer / 0.28, 0.0, 1.0)
			draw_arc(Vector2.ZERO, 20.0 + (1.0 - ring_a) * 10.0, 0.0, TAU, 32, Color(1.0, 0.22, 0.36, ring_a * 0.78), 2.6, true)
		var bar_w := 42.0
		var bar_h := 5.2
		var bar_pos := Vector2(-bar_w * 0.5, 21.0)
		var hp_ratio := clampf(float(health) / float(maxi(max_health, 1)), 0.0, 1.0)
		draw_rect(Rect2(bar_pos - Vector2(1, 1), Vector2(bar_w + 2, bar_h + 2)), Color(0.05, 0.06, 0.10, 0.92), true)
		if hp_trail_ratio > hp_ratio:
			draw_rect(Rect2(bar_pos, Vector2(bar_w * hp_trail_ratio, bar_h)), Color(1.0, 0.88, 0.88, 0.88), true)
		var hp_col := Color("59e6a4")
		if hp_ratio <= 0.32:
			hp_col = Color("ff3b5c")
		elif hp_ratio <= 0.62:
			hp_col = Color("ffb84d")
		draw_rect(Rect2(bar_pos, Vector2(bar_w * hp_ratio, bar_h)), hp_col, true)
