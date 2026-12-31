extends SceneTree

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy.tscn")

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run_all")


func _assert_true(condition: bool, label: String) -> void:
	if condition:
		print("[PASS] %s" % label)
	else:
		print("[FAIL] %s" % label)
		failures.append(label)


func _step_frames(main_node: Node, count: int, delta: float = 1.0 / 60.0) -> void:
	for _i in range(count):
		main_node.call("_process", delta)
		for node in get_nodes_in_group("player"):
			if is_instance_valid(node) and not paused:
				node.call("_physics_process", delta)
		for node in get_nodes_in_group("enemies"):
			if is_instance_valid(node) and not paused:
				node.call("_physics_process", delta)
		for node in get_nodes_in_group("projectiles"):
			if is_instance_valid(node) and not paused:
				node.call("_physics_process", delta)


func _run_all() -> void:
	var main_node := MAIN_SCENE.instantiate()
	root.add_child(main_node)
	current_scene = main_node

	main_node.call("_start_run")
	var player := main_node.get("player") as PrototypePlayer
	_assert_true(player != null and player.controls_enabled, "Start run enables player controls")

	# 1. Verify no empty swing when no enemies are nearby
	main_node.set("spawn_timer", 999.0)
	_step_frames(main_node, 30)
	_assert_true(
		is_zero_approx(player.storm_skill_timer) and is_zero_approx(player.storm_effect_timer),
		"Summer Storm does not empty-swing or consume cooldown without nearby enemies"
	)

	# 2. Verify Summer Storm multi-target hit inside range & ignores outside range
	var inside_a := ENEMY_SCENE.instantiate() as PrototypeEnemy
	var inside_b := ENEMY_SCENE.instantiate() as PrototypeEnemy
	var outside_c := ENEMY_SCENE.instantiate() as PrototypeEnemy
	main_node.add_child(inside_a)
	main_node.add_child(inside_b)
	main_node.add_child(outside_c)
	inside_a.global_position = Vector2(70, 0)
	inside_b.global_position = Vector2(-60, 55)
	outside_c.global_position = Vector2(240, 0)
	inside_a.configure(player, 0.0, 2, PrototypeEnemy.MovementPattern.CHASER)
	inside_b.configure(player, 0.0, 2, PrototypeEnemy.MovementPattern.CHASER)
	outside_c.configure(player, 0.0, 2, PrototypeEnemy.MovementPattern.CHASER)

	_step_frames(main_node, 2)
	_assert_true(
		inside_a.health == 1 and inside_b.health == 1 and outside_c.health == 2 and player.storm_skill_timer > 4.0,
		"Summer Storm damages all enemies in 132px range, ignores out-of-range enemy, and enters cooldown"
	)
	_assert_true(
		get_nodes_in_group("projectiles").size() >= 1,
		"Default auto-projectile fires alongside Summer Storm"
	)

	# 3. Verify stationary player contact damage fix
	main_node.call("_clear_run_objects")
	main_node.set("spawn_timer", 999.0)
	player.reset_for_run()
	player.controls_enabled = true
	player.storm_skill_timer = 99.0
	player.attack_timer = 99.0
	var biter := ENEMY_SCENE.instantiate() as PrototypeEnemy
	main_node.add_child(biter)
	biter.global_position = Vector2(55, 0)
	biter.configure(player, 90.0, 3, PrototypeEnemy.MovementPattern.CHASER)
	for _i in range(60):
		biter.move_and_slide()
		biter.call("_physics_process", 1.0 / 60.0)
		player.call("_physics_process", 1.0 / 60.0)
	_assert_true(
		player.health < player.max_health,
		"Stationary player reliably takes contact damage when enemy reaches melee contact"
	)

	# 4. Verify Charger telegraph -> dash -> cooldown recovery cycle
	main_node.call("_clear_run_objects")
	player.reset_for_run()
	player.controls_enabled = true
	player.storm_skill_timer = 99.0
	player.attack_timer = 99.0
	player.global_position = Vector2(-200, 0)
	var charger := ENEMY_SCENE.instantiate() as PrototypeEnemy
	main_node.add_child(charger)
	charger.global_position = Vector2(60, 0)
	charger.configure(player, 80.0, 5, PrototypeEnemy.MovementPattern.CHARGER)
	charger.dash_cooldown_timer = 0.0

	var saw_windup := false
	var saw_dash := false
	var recovered_to_chase := false
	for _i in range(120):
		charger.call("_physics_process", 1.0 / 60.0)
		if charger.dash_windup_timer > 0.0:
			saw_windup = true
		if saw_windup and charger.is_dashing:
			saw_dash = true
		if saw_dash and not charger.is_dashing and charger.dash_cooldown_timer > 1.0:
			recovered_to_chase = true
			break
	_assert_true(
		saw_windup and saw_dash and recovered_to_chase,
		"Charger completes telegraph windup -> locked directional dash -> cooldown chase recovery"
	)

	# 5. Verify upgrades apply and full reset restores initial values on restart
	player.apply_upgrade("storm_wider")
	player.apply_upgrade("storm_stronger")
	player.apply_upgrade("stronger_attack")
	player.apply_upgrade("more_health")
	_assert_true(
		is_equal_approx(player.storm_skill_range, 156.0) and player.storm_skill_damage == 2 and player.projectile_damage == 2 and player.max_health == 10,
		"Upgrades modify Summer Storm range/damage and core stats"
	)
	main_node.call("_start_run")
	_assert_true(
		is_equal_approx(player.storm_skill_range, 132.0) and player.storm_skill_damage == 1 and player.projectile_damage == 1 and player.max_health == 8 and is_zero_approx(player.storm_skill_timer),
		"Restarting run resets Summer Storm upgrades, cooldown, and core player stats"
	)

	if failures.is_empty():
		print("ALL SLICE 01 VERIFICATION CHECKS PASSED.")
		quit(0)
	else:
		printerr("FAILED CHECKS: %d" % failures.size())
		quit(1)
