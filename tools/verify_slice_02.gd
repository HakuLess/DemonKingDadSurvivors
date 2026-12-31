extends SceneTree

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy.tscn")
const STAGE_CATALOG_SCRIPT: Script = preload("res://scripts/stage_catalog.gd")
const SKILL_ICON_SCRIPT: Script = preload("res://scripts/skill_icon.gd")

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
		if not paused:
			for group_name in ["player", "enemies", "projectiles", "enemy_projectiles"]:
				for node in get_nodes_in_group(group_name):
					if is_instance_valid(node):
						node.call("_physics_process", delta)


func _run_all() -> void:
	# 1. Verify Year 1-18 Stage Catalog structure
	var years: Array = STAGE_CATALOG_SCRIPT.get_years()
	var y1: Dictionary = STAGE_CATALOG_SCRIPT.get_year_config(1)
	var y2: Dictionary = STAGE_CATALOG_SCRIPT.get_year_config(2)
	var y5: Dictionary = STAGE_CATALOG_SCRIPT.get_year_config(5)
	var y18: Dictionary = STAGE_CATALOG_SCRIPT.get_year_config(18)
	_assert_true(years.size() == 18, "StageCatalog provides all 18 chronicle years (Year 1 to Year 18)")
	_assert_true(
		bool(y1["playable"]) and bool(y2["playable"]) and not bool(y5["playable"]) and bool(y18["playable"]),
		"Playable years (1, 2, 18) and pending lore years (3-17) are accurately flagged"
	)

	var main_node := MAIN_SCENE.instantiate()
	root.add_child(main_node)
	current_scene = main_node

	# 2. Verify selecting Year 2 starts Year 2 sand configuration
	main_node.call("_select_year", 2)
	main_node.call("_start_run", 2)
	var stage_cfg: Dictionary = main_node.get("current_stage")
	_assert_true(int(stage_cfg["year"]) == 2 and String(stage_cfg["weather"]) == "sand", "Chronicle selector switches and starts Year 2 sand stage")

	# Switch back to Year 1 snow stage for combat checks
	main_node.call("_start_run", 1)
	var player := main_node.get("player") as PrototypePlayer
	main_node.set("spawn_timer", 999.0)

	# 3. Verify Horizontal 3-Card Upgrade UI with SkillIcon instances
	var forced_cards: Array[String] = ["chongming", "jian_shang", "anmie_damage"]
	main_node.call("_open_upgrade", forced_cards)
	var overlay_card := main_node.get("overlay_card") as VBoxContainer
	var found_hbox: HBoxContainer = null
	for child in overlay_card.get_children():
		if child is HBoxContainer:
			found_hbox = child as HBoxContainer
			break
	var icon_count := 0
	if found_hbox != null:
		for card in found_hbox.get_children():
			for sub in card.find_children("*", "Control", true, false):
				if sub.get_script() == SKILL_ICON_SCRIPT:
					icon_count += 1
	_assert_true(
		found_hbox != null and found_hbox.get_child_count() == 3 and icon_count == 3,
		"Level-up UI builds horizontal HBoxContainer with 3 cards and 3 bespoke SkillIcon nodes"
	)

	# Choose Second Sword: Chongming and verify orbiting blades activate & damage nearby enemies
	main_node.call("_choose_upgrade", "chongming")
	_assert_true(player.chongming_blade_count == 2 and not paused, "Choosing Second Sword: Chongming summons 2 orbiting phantom blades")

	var test_dummy := ENEMY_SCENE.instantiate() as PrototypeEnemy
	main_node.add_child(test_dummy)
	test_dummy.global_position = Vector2(76.0, 0.0)
	test_dummy.configure(player, 0.0, 6, PrototypeEnemy.Archetype.ASSASSIN)
	player.storm_skill_timer = 99.0
	player.attack_timer = 99.0
	_step_frames(main_node, 45)
	_assert_true(test_dummy.health < 6, "Orbiting Chongming blades slice enemies along their 76px orbit")

	# 4. Verify Third Sword: Summer Storm radial knockback & floating damage numbers
	main_node.call("_clear_run_objects")
	main_node.set("spawn_timer", 999.0)
	player.storm_skill_timer = 0.0
	player.chongming_blade_count = 0
	player.attack_timer = 99.0
	var light_foe := main_node.call("_spawn_specific_enemy", PrototypeEnemy.Archetype.ASSASSIN, Vector2(65.0, 0.0)) as PrototypeEnemy
	var heavy_foe := main_node.call("_spawn_specific_enemy", PrototypeEnemy.Archetype.HEAVY_GUARD, Vector2(-65.0, 0.0)) as PrototypeEnemy
	light_foe.move_speed = 0.0
	heavy_foe.move_speed = 0.0
	light_foe.health = 10
	heavy_foe.health = 14
	_step_frames(main_node, 6)
	var ft_list: Array = main_node.get("floating_texts")
	_assert_true(
		light_foe.global_position.x > 70.0 and absf(heavy_foe.global_position.x) < light_foe.global_position.x and ft_list.size() >= 2,
		"Summer Storm deals AoE damage, applies stronger knockback to light foes than heavy guards, and spawns floating damage numbers"
	)

	# 5. Verify Spellcaster fires enemy magic projectile orb
	main_node.call("_clear_run_objects")
	player.storm_skill_timer = 99.0
	player.attack_timer = 99.0
	player.chongming_blade_count = 0
	var caster := ENEMY_SCENE.instantiate() as PrototypeEnemy
	main_node.add_child(caster)
	caster.global_position = Vector2(230.0, 0.0)
	caster.configure(player, 65.0, 5, PrototypeEnemy.Archetype.SPELLCASTER)
	caster.cast_cooldown_timer = 0.05
	_step_frames(main_node, 65)
	_assert_true(
		get_nodes_in_group("enemy_projectiles").size() >= 1,
		"Spellcaster channels and fires dodgeable arcane orb projectile"
	)

	# 6. Verify full reset clears orbiting blades, enemy projectiles, and skill levels
	main_node.call("_start_run", 1)
	_assert_true(
		player.chongming_blade_count == 0 and get_nodes_in_group("enemy_projectiles").is_empty() and player.get_skill_level("chongming") == 0,
		"Restarting run cleanly resets Chongming blades, enemy projectiles, and skill levels"
	)

	if failures.is_empty():
		print("ALL SLICE 02 VERIFICATION CHECKS PASSED.")
		quit(0)
	else:
		printerr("FAILED CHECKS: %d" % failures.size())
		quit(1)
