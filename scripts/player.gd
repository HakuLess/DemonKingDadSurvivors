extends CharacterBody2D
class_name PrototypePlayer

signal health_changed(current: int, maximum: int)
signal damage_taken(amount: int, current: int, maximum: int)
signal storm_triggered(world_position: Vector2, radius: float, hit_count: int)
signal leaf_intercepted_orb(world_position: Vector2)
signal sword_fired(kind: String)
signal dash_executed(world_position: Vector2, direction: Vector2)
signal perfect_dodge_triggered(world_position: Vector2, hit_count: int)
signal evolution_awakened(evo_id: String)
signal eclipse_blast_requested(world_position: Vector2, blast_damage: int)

const PROJECTILE_SCENE: PackedScene = preload("res://scenes/projectile.tscn")

const DASH_DURATION: float = 0.16
const DASH_SPEED: float = 830.0
const DASH_BASE_COOLDOWN: float = 2.45
const DASH_INVULN_DURATION: float = 0.28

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

# Active Snow-Step Dash & Perfect-Dodge Counter ("刹那见切")
var dash_timer: float = 0.0
var dash_cooldown_timer: float = 0.0
var dash_direction: Vector2 = Vector2.RIGHT
var perfect_dodge_checked: bool = false
var perfect_dodge_count: int = 0
var dash_ghosts: Array[Dictionary] = []
var speed_boost_timer: float = 0.0

# Dual-Track Synergy Evolutions (六剑 × 暗灭 双途共鸣奥义)
var evo_eclipse_active: bool = false
var evo_blood_web_active: bool = false
var evo_black_tempest_active: bool = false

var skill_levels: Dictionary = {}
var current_year: int = 1
var aim_direction: Vector2 = Vector2.RIGHT
var facing_x: float = 1.0
var walk_phase: float = 0.0
var idle_breath_phase: float = 0.0
var sword_swing_timer: float = 0.0
var swing_side: float = 1.0
var cloak_lag: Vector2 = Vector2.ZERO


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
	dash_cooldown_timer = maxf(dash_cooldown_timer - delta, 0.0)
	speed_boost_timer = maxf(speed_boost_timer - delta, 0.0)
	lian_phase += delta * (4.8 if evo_blood_web_active else 2.4)
	idle_breath_phase += delta * 2.8

	if not dash_ghosts.is_empty():
		var next_gh: Array[Dictionary] = []
		for gh in dash_ghosts:
			var gt := float(gh["timer"]) - delta
			if gt > 0.0:
				gh["timer"] = gt
				next_gh.append(gh)
		dash_ghosts = next_gh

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

	if dash_timer > 0.0:
		dash_timer = maxf(dash_timer - delta, 0.0)
		velocity = dash_direction * DASH_SPEED
		if dash_ghosts.is_empty() or Vector2(dash_ghosts[dash_ghosts.size() - 1]["pos"]).distance_squared_to(global_position) >= 24.0 * 24.0:
			dash_ghosts.append({
				"pos": global_position,
				"facing": facing_x,
				"timer": 0.22,
				"duration": 0.22,
			})
		_check_perfect_dodge()
	else:
		if absf(direction.x) > 0.05:
			facing_x = signf(direction.x)
		if direction.length_squared() > 0.01:
			walk_phase += delta * 11.0
		var boost_mult := 1.24 if speed_boost_timer > 0.0 else 1.0
		velocity = direction * move_speed * terrain_speed_factor * boost_mult

	var target_lag := (-velocity * 0.036).limit_length(13.5)
	cloak_lag = cloak_lag.lerp(target_lag, minf(delta * 10.5, 1.0))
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

	dash_timer = 0.0
	dash_cooldown_timer = 0.0
	dash_direction = Vector2.RIGHT
	perfect_dodge_checked = false
	perfect_dodge_count = 0
	dash_ghosts.clear()
	speed_boost_timer = 0.0

	evo_eclipse_active = false
	evo_blood_web_active = false
	evo_black_tempest_active = false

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
		"evo_eclipse": 0,
		"evo_blood_web": 0,
		"evo_black_tempest": 0,
	}
	aim_direction = Vector2.RIGHT
	facing_x = 1.0
	walk_phase = 0.0
	idle_breath_phase = 0.0
	sword_swing_timer = 0.0
	swing_side = 1.0
	cloak_lag = Vector2.ZERO
	health_changed.emit(health, max_health)
	queue_redraw()


func set_stage_year(year_num: int) -> void:
	current_year = maxi(year_num, 1)
	queue_redraw()


func get_companion_visual_mode() -> String:
	return "spirit_ward" if current_year >= 5 else "baby_swaddle"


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
		"evo_eclipse":
			evo_eclipse_active = true
			moon_gate_level = maxi(moon_gate_level, 2)
			nebula_eye_level = maxi(nebula_eye_level, 2)
			moon_gate_timer = 0.15
			evolution_awakened.emit("evo_eclipse")
		"evo_blood_web":
			evo_blood_web_active = true
			lian_level = maxi(lian_level, 2)
			chongming_blade_count = maxi(chongming_blade_count, 5)
			chongming_spin_speed += 2.2
			lian_radius = maxf(lian_radius, 178.0)
			evolution_awakened.emit("evo_blood_web")
		"evo_black_tempest":
			evo_black_tempest_active = true
			luoye_level = maxi(luoye_level, 2)
			storm_skill_range += 28.0
			storm_skill_timer = 0.12
			evolution_awakened.emit("evo_black_tempest")
	queue_redraw()


func get_dash_max_cooldown() -> float:
	return maxf(DASH_BASE_COOLDOWN * cooldown_mult * pow(0.90, float(get_skill_level("snow_step"))), 1.05)


func try_dash(override_dir: Vector2 = Vector2.ZERO) -> bool:
	if not controls_enabled or dash_cooldown_timer > 0.0 or dash_timer > 0.0 or health <= 0:
		return false
	var dir := override_dir
	if dir.length_squared() < 0.01:
		dir = move_override
	if dir.length_squared() < 0.01:
		dir.x = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		dir.y = float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	if dir.length_squared() < 0.01:
		dir = aim_direction if aim_direction.length_squared() > 0.01 else Vector2(facing_x, 0.0)
	dash_direction = dir.normalized()
	if absf(dash_direction.x) > 0.08:
		facing_x = signf(dash_direction.x)
	dash_timer = DASH_DURATION
	dash_cooldown_timer = get_dash_max_cooldown()
	invulnerability_timer = maxf(invulnerability_timer, DASH_INVULN_DURATION)
	perfect_dodge_checked = false
	dash_ghosts.append({
		"pos": global_position,
		"facing": facing_x,
		"timer": 0.24,
		"duration": 0.24,
	})
	dash_executed.emit(global_position, dash_direction)
	_check_perfect_dodge()
	queue_redraw()
	return true


func _check_perfect_dodge() -> void:
	if perfect_dodge_checked:
		return
	var triggered := false
	for orb in get_tree().get_nodes_in_group("enemy_projectiles"):
		if not is_instance_valid(orb):
			continue
		var onode := orb as Node2D
		if onode != null and global_position.distance_squared_to(onode.global_position) <= 58.0 * 58.0:
			triggered = true
			break
	if not triggered:
		for candidate in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(candidate):
				continue
			var enemy := candidate as Node2D
			if enemy == null:
				continue
			var d2 := global_position.distance_squared_to(enemy.global_position)
			var threatening := bool(enemy.get("is_dashing")) or float(enemy.get("dash_windup_timer")) > 0.0 or float(enemy.get("cast_windup_timer")) > 0.0
			var thresh := 76.0 if threatening else 46.0
			if d2 <= thresh * thresh:
				triggered = true
				break
	if not triggered:
		return

	perfect_dodge_checked = true
	perfect_dodge_count += 1
	dash_cooldown_timer *= 0.48
	invulnerability_timer = maxf(invulnerability_timer, 0.42)
	sword_swing_timer = 0.24
	swing_side = -swing_side

	# Slice nearby hostile projectiles & unleash crimson counter-ring
	var clear_sq := 108.0 * 108.0
	for orb in get_tree().get_nodes_in_group("enemy_projectiles"):
		if not is_instance_valid(orb):
			continue
		var onode := orb as Node2D
		if onode != null and global_position.distance_squared_to(onode.global_position) <= clear_sq:
			leaf_intercepted_orb.emit(onode.global_position)
			onode.remove_from_group("enemy_projectiles")
			onode.queue_free()

	var counter_dmg := _scaled_damage(projectile_damage * 2 + 4)
	var hit_cnt := 0
	var counter_sq := 142.0 * 142.0
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate):
			continue
		var enemy := candidate as Node2D
		if enemy == null or global_position.distance_squared_to(enemy.global_position) > counter_sq:
			continue
		var push := global_position.direction_to(enemy.global_position)
		if push.length_squared() < 0.001:
			push = dash_direction
		enemy.call("take_damage", counter_dmg, push * 260.0 * knockback_mult, "perfect_dodge")
		hit_cnt += 1

	perfect_dodge_triggered.emit(global_position, hit_cnt)


func is_evolution_unlocked(evo_id: String) -> bool:
	match evo_id:
		"evo_eclipse":
			return evo_eclipse_active
		"evo_blood_web":
			return evo_blood_web_active
		"evo_black_tempest":
			return evo_black_tempest_active
	return false


func can_unlock_evolution(evo_id: String) -> bool:
	if is_evolution_unlocked(evo_id):
		return false
	match evo_id:
		"evo_eclipse":
			return moon_gate_level >= 2 and nebula_eye_level >= 2
		"evo_blood_web":
			return lian_level >= 2 and get_skill_level("chongming") >= 2
		"evo_black_tempest":
			var storm_sum := get_skill_level("storm_wider") + get_skill_level("storm_stronger")
			return storm_sum >= 3 and luoye_level >= 2
	return false


func get_ready_evolutions() -> Array[String]:
	var ready_list: Array[String] = []
	for eid in ["evo_eclipse", "evo_blood_web", "evo_black_tempest"]:
		if can_unlock_evolution(eid):
			ready_list.append(eid)
	return ready_list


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
	swing_side = -swing_side
	sword_swing_timer = 0.24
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
	sword_fired.emit(kind)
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
				var hit_dmg := dmg
				if evo_blood_web_active and float(enemy.get("entangle_timer")) > 0.0:
					hit_dmg += _scaled_damage(3)
				enemy.call("take_damage", hit_dmg, push_dir * 95.0 * knockback_mult, "chongming")
				chongming_hit_cooldowns[id] = CHONGMING_TICK_COOLDOWN * (0.68 if evo_blood_web_active else 1.0)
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
	var dmg := _scaled_damage(storm_skill_damage + (4 if evo_black_tempest_active else 0))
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
	if evo_black_tempest_active:
		var wipe_sq := (storm_skill_range + 55.0) * (storm_skill_range + 55.0)
		for orb in get_tree().get_nodes_in_group("enemy_projectiles"):
			if not is_instance_valid(orb):
				continue
			var onode := orb as Node2D
			if onode != null and global_position.distance_squared_to(onode.global_position) <= wipe_sq:
				leaf_intercepted_orb.emit(onode.global_position)
				onode.remove_from_group("enemy_projectiles")
				onode.queue_free()
		if get_parent() != null:
			var enemies := get_tree().get_nodes_in_group("enemies")
			for i in range(6):
				var leaf := PROJECTILE_SCENE.instantiate() as PrototypeProjectile
				get_parent().add_child(leaf)
				var ang := TAU * float(i) / 6.0 + walk_phase * 0.25
				var tgt: Node2D = enemies[i % enemies.size()] as Node2D if not enemies.is_empty() else null
				if tgt != null:
					leaf.configure(global_position + Vector2.from_angle(ang) * 16.0, tgt, _scaled_damage(projectile_damage + 4), 3, 730.0, "black_leaf", 165.0)
				else:
					leaf.configure_directional(global_position, Vector2.from_angle(ang), _scaled_damage(projectile_damage + 4), 3, 730.0, "black_leaf", 165.0)

	storm_skill_timer = storm_skill_cooldown
	storm_effect_timer = STORM_EFFECT_DURATION
	storm_triggered.emit(global_position, storm_skill_range, hit_count)


func _process_lian_domain(delta: float) -> void:
	if lian_level <= 0:
		return
	var slow_factor := clampf(0.62 - float(lian_level - 1) * 0.06 - (0.10 if evo_blood_web_active else 0.0), 0.34, 0.62)
	lian_tick_timer -= delta
	var deal_tick := lian_tick_timer <= 0.0
	if deal_tick:
		lian_tick_timer = (0.34 if evo_blood_web_active else 0.56) * cooldown_mult
	var tick_dmg := _scaled_damage(1 + int(lian_level / 2) + (2 if evo_blood_web_active else 0))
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
	var target := _find_nearest_enemy(attack_range + 100.0)
	if target == null or get_parent() == null:
		return
	var dir := global_position.direction_to(target.global_position)
	var arc := PROJECTILE_SCENE.instantiate() as PrototypeProjectile
	get_parent().add_child(arc)
	var kind := "eclipse_gate" if evo_eclipse_active else "moon_gate"
	var raw_d := (8 + moon_gate_level * 4 + nebula_eye_level * 2) if evo_eclipse_active else (4 + moon_gate_level * 3)
	var dmg := _scaled_damage(raw_d)
	arc.configure_directional(global_position + dir * 18.0, dir, dmg, 99, 430.0 if evo_eclipse_active else 440.0, kind, 285.0 * knockback_mult)
	if evo_eclipse_active:
		arc.eclipse_detonated.connect(_on_projectile_eclipse_detonated)
	sword_fired.emit(kind)
	moon_gate_timer = maxf((4.6 if evo_eclipse_active else 5.5) * cooldown_mult - float(moon_gate_level - 1) * 0.45, 2.2)


func _on_projectile_eclipse_detonated(world_pos: Vector2, blast_dmg: int) -> void:
	eclipse_blast_requested.emit(world_pos, blast_dmg)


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
	# -1. Snow-Step Dash Afterimage Ghosts
	for gh in dash_ghosts:
		var g_local := Vector2(gh["pos"]) - global_position
		var ga := clampf(float(gh["timer"]) / float(gh["duration"]), 0.0, 1.0) * 0.48
		var gf := float(gh["facing"])
		draw_colored_polygon(
			PackedVector2Array([
				g_local + Vector2(-9.0, -16.0),
				g_local + Vector2(9.0, -16.0),
				g_local + Vector2(14.0 - gf * 3.0, 16.0),
				g_local + Vector2(-14.0 - gf * 3.0, 16.0),
			]),
			Color(0.32, 0.72, 1.0, ga)
		)
		draw_line(g_local + Vector2(-6.0, -4.5), g_local + Vector2(-16.0 * gf, 4.0), Color(1.0, 0.24, 0.46, ga * 1.15), 3.0)

	# 0. Fourth Sword: Lian entangling sword-thread domain (evolves into Blood-Hell Saw Web)
	if lian_level > 0:
		var web_fill := Color(0.88, 0.14, 0.42, 0.10) if evo_blood_web_active else Color(0.76, 0.28, 0.68, 0.06)
		var web_rim := Color(1.0, 0.30, 0.56, 0.48) if evo_blood_web_active else Color(0.94, 0.52, 0.86, 0.28)
		draw_circle(Vector2.ZERO, lian_radius, web_fill)
		draw_arc(Vector2.ZERO, lian_radius, 0.0, TAU, 64, web_rim, 2.4 if evo_blood_web_active else 1.6, true)
		var strand_cnt := 10 if evo_blood_web_active else 6
		for i in range(strand_cnt):
			var a1 := lian_phase + TAU * float(i) / float(strand_cnt)
			var a2 := a1 + (2.55 if evo_blood_web_active else 2.25)
			draw_line(Vector2.from_angle(a1) * lian_radius, Vector2.from_angle(a2) * lian_radius, Color(web_rim.r, web_rim.g, web_rim.b, 0.28 if evo_blood_web_active else 0.16), 1.6 if evo_blood_web_active else 1.2)

	# 1. Summer Storm readiness boundary
	if controls_enabled and storm_skill_timer <= 0.0:
		var ready_col := Color(1.0, 0.34, 0.62, 0.20) if evo_black_tempest_active else Color(0.54, 0.84, 1.0, 0.14)
		draw_arc(Vector2.ZERO, storm_skill_range, 0.0, TAU, 60, ready_col, 1.6, true)

	# 2. Third Sword: Summer Storm cyclone burst (evolves into Black-Tempest Realm)
	if storm_effect_timer > 0.0:
		var progress := clampf(1.0 - storm_effect_timer / STORM_EFFECT_DURATION, 0.0, 1.0)
		var radius := lerpf(28.0, storm_skill_range, ease(progress, 0.38))
		var alpha := 1.0 - progress * 0.72
		var core_c := Color(0.88, 0.16, 0.48, (1.0 - progress) * 0.26) if evo_black_tempest_active else Color(0.42, 0.78, 1.0, (1.0 - progress) * 0.20)
		var rim_c := Color(1.0, 0.34, 0.64, alpha) if evo_black_tempest_active else Color(0.75, 0.94, 1.0, alpha)
		var sub_c := Color(0.72, 0.98, 0.52, alpha * 0.85) if evo_black_tempest_active else Color(0.38, 0.78, 1.0, alpha * 0.75)
		draw_circle(Vector2.ZERO, radius, core_c)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 60, rim_c, 4.2, true)
		draw_arc(Vector2.ZERO, maxf(radius * 0.68, 22.0), 0.0, TAU, 48, sub_c, 2.6, true)
		for slash_index in range(12 if evo_black_tempest_active else 10):
			var spin := TAU * float(slash_index) / (12.0 if evo_black_tempest_active else 10.0) + progress * 1.55
			draw_arc(Vector2.ZERO, lerpf(24.0, radius * 0.94, float(slash_index % 3) * 0.32 + 0.34), spin, spin + 0.82, 12, rim_c.lightened(0.25), 2.8, true)

	# 3. Second Sword: Chongming orbiting phantom rapiers
	if chongming_blade_count > 0:
		var pulse := sin(chongming_angle * 2.0) * 6.0
		var r := CHONGMING_ORBIT_RADIUS + pulse
		var ring_c := Color(1.0, 0.34, 0.58, 0.28) if evo_blood_web_active else Color(0.45, 0.95, 0.85, 0.14)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, ring_c, 1.6, true)
		for i in range(chongming_blade_count):
			var a := chongming_angle + TAU * float(i) / float(chongming_blade_count)
			var pos := Vector2.from_angle(a) * r
			var tangent := Vector2.from_angle(a + PI * 0.5)
			var normal := tangent.orthogonal()
			if evo_blood_web_active:
				var next_a := chongming_angle + TAU * float((i + 1) % chongming_blade_count) / float(chongming_blade_count)
				draw_line(pos, Vector2.from_angle(next_a) * r, Color(1.0, 0.28, 0.56, 0.45), 1.6)
				draw_line(pos, Vector2.from_angle(a + 0.45) * lian_radius, Color(1.0, 0.38, 0.68, 0.32), 1.3)
			var wake_c := Color(1.0, 0.38, 0.64, 0.68) if evo_blood_web_active else Color(0.46, 0.96, 0.86, 0.48)
			var blade_c := Color("ffe29a") if evo_blood_web_active else Color("a6fff0")
			draw_arc(Vector2.ZERO, r, a - 0.58, a, 10, wake_c, 3.4, true)
			draw_colored_polygon(PackedVector2Array([pos + tangent * 14.0, pos - tangent * 7.0 + normal * 3.4, pos - tangent * 7.0 - normal * 3.4]), blade_c)
			draw_line(pos - tangent * 7.0, pos - tangent * 12.0, Color("ff3b6b") if evo_blood_web_active else Color("3bc9b0"), 2.0)

	# 4. Fifth Hell: Shadow Thralls (drawn in player's local space)
	for m in shadow_minions:
		var local_m: Vector2 = Vector2(m["pos"]) - global_position
		draw_circle(local_m, 9.0, Color(0.14, 0.08, 0.22, 0.88))
		draw_colored_polygon(PackedVector2Array([local_m + Vector2(-6, -4), local_m + Vector2(-10, -12), local_m + Vector2(-2, -8)]), Color("9b6bff"))
		draw_colored_polygon(PackedVector2Array([local_m + Vector2(6, -4), local_m + Vector2(10, -12), local_m + Vector2(2, -8)]), Color("9b6bff"))
		draw_circle(local_m + Vector2(-2.6, -1.0), 1.4, Color("ff3b6b"))
		draw_circle(local_m + Vector2(2.6, -1.0), 1.4, Color("ff3b6b"))

	# 5. Protagonist Baichi (46x54 Action-RPG Tactician) + Year-Aware Little Bread + Dynamic Anmie Slash
	var flash := invulnerability_timer > 0.0 and int(invulnerability_timer * 20.0) % 2 == 0
	var moving := velocity.length_squared() > 9.0
	var bob := sin(walk_phase * 2.0) * 1.6 if moving else sin(idle_breath_phase) * 0.7

	# Elliptical ground shadow + High-Hell demonic aura under feet
	draw_set_transform(Vector2(0, 19.0), 0.0, Vector2(1.0, 0.44))
	draw_circle(Vector2.ZERO, 16.5, Color(0.02, 0.03, 0.06, 0.56))
	if void_blade_active or minion_count > 0:
		var aura_col := Color(0.95, 0.18, 0.44, 0.24) if void_blade_active else Color(0.62, 0.34, 1.0, 0.22)
		draw_arc(Vector2.ZERO, 21.0 + sin(idle_breath_phase * 1.8) * 1.8, 0.0, TAU, 32, aura_col, 2.8, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var cloak_dark := Color.WHITE if flash else (Color("151024") if minion_count > 0 else Color("171d2c"))
	var cloak_mid := Color.WHITE if flash else (Color("211938") if minion_count > 0 else Color("232c40"))
	var cloak_edge := Color.WHITE if flash else (Color("9b6bff") if minion_count > 0 else Color("465473"))
	var scarf_col := Color.WHITE if flash else Color("b82943")
	var skin_col := Color.WHITE if flash else Color("f0dcd0")
	var hair_col := Color.WHITE if flash else Color("121622")
	var hair_hi := Color.WHITE if flash else Color("35435e")

	# Back Layer: 3-ribbon velocity-trailing ragged dark cloak
	var sway_x := cloak_lag.x + sin(idle_breath_phase * 1.3) * 1.4 - facing_x * 2.2
	var sway_y := clampf(cloak_lag.y * 0.45, -3.5, 4.5)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-9.5, -5.0 + bob),
			Vector2(9.5, -5.0 + bob),
			Vector2(15.5 + sway_x * 0.85, 14.5 + bob + sway_y),
			Vector2(9.0 + sway_x, 11.5 + bob + sway_y),
			Vector2(5.0 + sway_x * 1.1, 17.5 + bob + sway_y),
			Vector2(0.0 + sway_x * 1.15, 13.0 + bob + sway_y),
			Vector2(-5.5 + sway_x * 1.1, 18.0 + bob + sway_y),
			Vector2(-10.0 + sway_x, 12.0 + bob + sway_y),
			Vector2(-16.0 + sway_x * 0.9, 15.5 + bob + sway_y),
		]),
		cloak_dark
	)
	draw_polyline(
		PackedVector2Array([
			Vector2(-9.5, -4.5 + bob),
			Vector2(-15.8 + sway_x * 0.9, 15.2 + bob + sway_y),
			Vector2(-5.5 + sway_x * 1.1, 17.8 + bob + sway_y),
			Vector2(0.0 + sway_x * 1.15, 13.0 + bob + sway_y),
			Vector2(5.0 + sway_x * 1.1, 17.3 + bob + sway_y),
			Vector2(15.2 + sway_x * 0.85, 14.3 + bob + sway_y),
			Vector2(9.5, -4.5 + bob),
		]),
		cloak_edge,
		1.5,
		true
	)

	# Articulated striding legs & strapped combat boots
	var stride := sin(walk_phase) * 5.2 if moving else 0.0
	var lift_l := maxf(0.0, -cos(walk_phase)) * 2.4 if moving else 0.0
	var lift_r := maxf(0.0, cos(walk_phase)) * 2.4 if moving else 0.0
	var boot_col := Color.WHITE if flash else Color("2a232b")
	var strap_col := Color.WHITE if flash else Color("755d4e")
	var hip_l := Vector2(-4.2, 8.0 + bob)
	var hip_r := Vector2(4.2, 8.0 + bob)
	var foot_l := Vector2(-4.8 - stride, 18.2 - lift_l)
	var foot_r := Vector2(4.8 + stride, 18.2 - lift_r)
	draw_line(hip_l, foot_l, Color("141824") if not flash else Color.WHITE, 4.2)
	draw_line(hip_r, foot_r, Color("141824") if not flash else Color.WHITE, 4.2)
	draw_rect(Rect2(foot_l + Vector2(-2.8, -3.2), Vector2(6.2, 4.2)), boot_col, true)
	draw_rect(Rect2(foot_r + Vector2(-2.6, -3.2), Vector2(6.2, 4.2)), boot_col, true)
	draw_line(foot_l + Vector2(-2.4, -2.2), foot_l + Vector2(2.6, -2.2), strap_col, 1.4)
	draw_line(foot_r + Vector2(-2.2, -2.2), foot_r + Vector2(2.8, -2.2), strap_col, 1.4)

	# Fitted dark combat tunic, diagonal chest strap & belt buckle
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-8.2, -5.5 + bob),
			Vector2(8.2, -5.5 + bob),
			Vector2(7.2, 9.5 + bob),
			Vector2(-7.2, 9.5 + bob),
		]),
		cloak_mid
	)
	draw_line(Vector2(-6.8, -4.8 + bob), Vector2(5.8, 7.6 + bob), strap_col, 2.0)
	draw_line(Vector2(-7.2, 7.8 + bob), Vector2(7.2, 7.8 + bob), Color("3d312c") if not flash else Color.WHITE, 2.4)
	draw_rect(Rect2(Vector2(-1.8, 6.6 + bob), Vector2(3.6, 2.4)), Color("d4b06a") if not flash else Color.WHITE, true)

	# Fifth Hell: Demonic black-armor shoulder pauldrons
	if minion_count > 0:
		for s_dir in [-1.0, 1.0]:
			draw_colored_polygon(
				PackedVector2Array([
					Vector2(s_dir * 6.5, -6.2 + bob),
					Vector2(s_dir * 14.5, -9.2 + bob),
					Vector2(s_dir * 12.2, -1.5 + bob),
				]),
				Color("2a163d") if not flash else Color.WHITE
			)
			draw_line(Vector2(s_dir * 6.5, -6.2 + bob), Vector2(s_dir * 14.5, -9.2 + bob), Color("b17aff"), 1.6)

	# Year-Aware Little Bread Companion:
	# Years 1..4 -> Baby Bread in warm fur-trimmed swaddle on Baichi's back
	# Years 5..18 -> Teen Bread's Creation-Staff emerald spirit ward floating beside Baichi
	if current_year < 5:
		var baby_pos := Vector2(-9.6 * facing_x, -4.8 + bob * 0.82)
		draw_line(Vector2(-6.0 * facing_x, -4.5 + bob), Vector2(4.5 * facing_x, 4.0 + bob), Color("d9ccb8") if not flash else Color.WHITE, 1.8)
		draw_circle(baby_pos + Vector2(0, 4.2), 6.6, Color("f2e4ce") if not flash else Color.WHITE)
		draw_arc(baby_pos + Vector2(0, 2.2), 6.4, PI * 0.85, TAU * 1.05, 14, Color("fff7eb"), 2.4, true)
		draw_circle(baby_pos, 5.0, Color("ffe5d6") if not flash else Color.WHITE)
		draw_arc(baby_pos + Vector2(0, -0.8), 5.2, PI * 0.90, TAU * 1.06, 14, Color("f698b6"), 3.4, true)
		draw_arc(baby_pos + Vector2(1.2, -6.4), 2.8, PI * 0.5, PI * 1.65, 8, Color("f698b6"), 1.6, true)
		draw_circle(baby_pos + Vector2(-1.6, 0.4), 1.15, Color("3ed47e"))
		draw_circle(baby_pos + Vector2(1.6, 0.4), 1.15, Color("3ed47e"))
	else:
		var wisp_bob := sin(idle_breath_phase * 2.1) * 3.0
		var wisp_pos := Vector2(-15.5 * facing_x + cloak_lag.x * 0.35, -13.5 + wisp_bob)
		var tail_end := wisp_pos + Vector2(cloak_lag.x * 0.9 - facing_x * 6.0, 9.0 + cloak_lag.y * 0.4)
		draw_line(wisp_pos + Vector2(-2.0, 2.0), tail_end, Color(0.98, 0.64, 0.78, 0.68), 2.2)
		draw_line(wisp_pos + Vector2(2.0, 2.0), tail_end + Vector2(3.5, 2.0), Color(0.32, 0.92, 0.64, 0.58), 1.8)
		draw_circle(wisp_pos, 7.6, Color(0.26, 0.90, 0.58, 0.18))
		draw_arc(wisp_pos, 6.8, idle_breath_phase, idle_breath_phase + 4.4, 18, Color(1.0, 0.86, 0.54, 0.75), 1.5, true)
		draw_colored_polygon(
			PackedVector2Array([
				wisp_pos + Vector2(0, -5.8),
				wisp_pos + Vector2(4.4, 0),
				wisp_pos + Vector2(0, 5.8),
				wisp_pos + Vector2(-4.4, 0),
			]),
			Color("42e88e")
		)
		draw_circle(wisp_pos, 2.0, Color("eafff3"))

	# Flowing crimson scarf & high collar
	var scarf_tail := Vector2(-11.0 * facing_x + sway_x * 0.95, 3.5 + bob + sway_y * 0.6)
	draw_line(Vector2(-3.5 * facing_x, -4.2 + bob), scarf_tail, scarf_col.darkened(0.14), 3.2)
	draw_line(Vector2(-2.0 * facing_x, -3.5 + bob), scarf_tail + Vector2(-2.5 * facing_x, 3.5), scarf_col, 2.2)
	draw_line(Vector2(-7.8, -4.6 + bob), Vector2(7.8, -4.6 + bob), scarf_col, 3.6)

	# Youthful sharp face & layered spiky raven-black hair
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-7.6, -15.5 + bob),
			Vector2(7.6, -15.5 + bob),
			Vector2(7.0, -7.8 + bob),
			Vector2(0.0, -4.6 + bob),
			Vector2(-7.0, -7.8 + bob),
		]),
		skin_col
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-9.6, -11.5 + bob),
			Vector2(-8.8, -19.2 + bob),
			Vector2(-3.0, -22.6 + bob),
			Vector2(3.2, -22.6 + bob),
			Vector2(9.0, -19.0 + bob),
			Vector2(9.8, -11.2 + bob),
			Vector2(7.4, -7.2 + bob),
			Vector2(6.4, -12.6 + bob),
			Vector2(3.2, -8.8 + bob),
			Vector2(0.4, -13.2 + bob),
			Vector2(-2.6, -8.6 + bob),
			Vector2(-6.2, -12.6 + bob),
			Vector2(-7.6, -7.2 + bob),
		]),
		hair_col
	)
	draw_arc(Vector2(0, -15.8 + bob), 6.8, PI * 1.12, PI * 1.86, 12, hair_hi, 1.6, true)

	# Crisp eyes + Fourth-Hell Crimson Nebula Eye trail
	var eye_shift := facing_x * 1.3
	draw_line(Vector2(-4.6 + eye_shift, -9.8 + bob), Vector2(-1.7 + eye_shift, -9.5 + bob), Color("26364f"), 1.9)
	if nebula_eye_level > 0:
		var neb_pos := Vector2(3.1 + eye_shift, -9.7 + bob)
		if moving:
			draw_line(neb_pos, neb_pos + cloak_lag * 0.85, Color(1.0, 0.20, 0.48, 0.62), 2.2)
		draw_circle(neb_pos, 2.7, Color("ff2466"))
		draw_circle(neb_pos, 1.15, Color("ffd4ff"))
	else:
		draw_line(Vector2(1.7 + eye_shift, -9.5 + bob), Vector2(4.6 + eye_shift, -9.8 + bob), Color("26364f"), 1.9)

	# Chained sword-arm + Magic Sword Anmie + Alternating Crescent Slash Arc
	var swing_p := clampf(1.0 - sword_swing_timer / 0.24, 0.0, 1.0) if sword_swing_timer > 0.0 else 1.0
	var swing_arc_offset := 0.0
	if sword_swing_timer > 0.0:
		swing_arc_offset = swing_side * lerpf(-1.18, 1.02, ease(swing_p, 0.42))
	var sword_angle := aim_direction.angle() + swing_arc_offset
	var sword_dir := Vector2.from_angle(sword_angle)
	var sword_n := sword_dir.orthogonal()
	var shoulder_pos := Vector2(6.5 * facing_x, -2.2 + bob)
	var hilt_base := shoulder_pos + sword_dir * 4.8
	var guard_pos := hilt_base + sword_dir * 5.2
	var blade_len := 32.0 if void_blade_active else 26.5
	var blade_tip := guard_pos + sword_dir * blade_len

	# Dynamic Anmie crescent slash wake during swing
	if sword_swing_timer > 0.0:
		var slash_a := (1.0 - swing_p) * 0.92
		var base_ang := aim_direction.angle()
		var a_start := base_ang - 1.15
		var a_end := base_ang + 1.05
		var arc_r := blade_len + 7.5
		var outer_col := Color(0.72, 0.10, 0.42, slash_a * 0.55) if void_blade_active else Color(0.14, 0.04, 0.09, slash_a * 0.72)
		var mid_col := Color(1.0, 0.22, 0.56, slash_a * 0.92) if void_blade_active else Color(0.95, 0.20, 0.34, slash_a * 0.90)
		draw_arc(shoulder_pos, arc_r, a_start, a_end, 22, outer_col, 9.5, true)
		draw_arc(shoulder_pos, arc_r + 1.5, a_start + 0.12, a_end - 0.12, 20, mid_col, 4.4, true)
		draw_arc(shoulder_pos, arc_r + 2.5, a_start + 0.32, a_end - 0.32, 16, Color(1.0, 0.88, 0.93, slash_a * 0.88), 1.8, true)

	# Chained forearm & Anmie obsidian blood-eye greatsword
	draw_line(shoulder_pos, hilt_base, Color("262b3d") if not flash else Color.WHITE, 3.6)
	draw_line(shoulder_pos + sword_n * 1.6, guard_pos - sword_n * 1.8, Color("8d97ab"), 1.3)
	draw_line(hilt_base - sword_dir * 3.2, guard_pos, Color("3c3244"), 3.0)
	draw_colored_polygon(
		PackedVector2Array([
			blade_tip,
			guard_pos + sword_dir * (blade_len * 0.70) + sword_n * 5.0,
			guard_pos + sword_n * 4.4,
			guard_pos - sword_n * 4.4,
			guard_pos + sword_dir * (blade_len * 0.70) - sword_n * 5.0,
		]),
		Color("12111a") if not flash else Color.WHITE
	)
	var vein_col := Color("ff2e6e") if void_blade_active else Color("f03250")
	draw_line(guard_pos, blade_tip, vein_col, 2.0)
	draw_line(blade_tip, guard_pos + sword_dir * (blade_len * 0.70) + sword_n * 5.0, Color(1.0, 0.72, 0.80, 0.75), 1.2)
	draw_line(guard_pos - sword_n * 7.0, guard_pos + sword_n * 7.0, Color("c49a58"), 2.8)
	draw_circle(guard_pos, 3.1, Color("ff2247"))
	draw_line(guard_pos - sword_dir * 1.6, guard_pos + sword_dir * 1.6, Color("14040a"), 1.2)

	# 6. Under-foot World-Space Health Bar + Hurt Decay Chunk
	if controls_enabled or health < max_health:
		if hurt_flash_timer > 0.0:
			var ring_a := clampf(hurt_flash_timer / 0.28, 0.0, 1.0)
			draw_arc(Vector2.ZERO, 20.0 + (1.0 - ring_a) * 10.0, 0.0, TAU, 32, Color(1.0, 0.22, 0.36, ring_a * 0.78), 2.6, true)
		var bar_w := 44.0
		var bar_h := 5.2
		var bar_pos := Vector2(-bar_w * 0.5, 25.5)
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
		# Under-foot Snow-Step Dash Cooldown Indicator
		var dash_max := get_dash_max_cooldown()
		var dash_ratio := clampf(1.0 - dash_cooldown_timer / maxf(dash_max, 0.1), 0.0, 1.0)
		var dbar_pos := Vector2(-bar_w * 0.5, 32.5)
		draw_rect(Rect2(dbar_pos - Vector2(1, 0.5), Vector2(bar_w + 2, 3.6)), Color(0.04, 0.06, 0.11, 0.86), true)
		var d_col := Color("7ef6ff") if dash_ratio >= 0.999 else Color("3b8cb8")
		draw_rect(Rect2(dbar_pos, Vector2(bar_w * dash_ratio, 2.6)), d_col, true)
