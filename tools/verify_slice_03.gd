extends SceneTree

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const STAGE_CATALOG_SCRIPT: Script = preload("res://scripts/stage_catalog.gd")
const PROGRESSION_SCRIPT: Script = preload("res://scripts/progression_store.gd")
const ENEMY_ORB_SCRIPT: Script = preload("res://scripts/enemy_projectile.gd")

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
	# 1. Verify graduated Year 1-18 stage durations & Boss configs
	var y1: Dictionary = STAGE_CATALOG_SCRIPT.get_year_config(1)
	var y2: Dictionary = STAGE_CATALOG_SCRIPT.get_year_config(2)
	var y5: Dictionary = STAGE_CATALOG_SCRIPT.get_year_config(5)
	var y18: Dictionary = STAGE_CATALOG_SCRIPT.get_year_config(18)
	_assert_true(
		float(y1["duration"]) == 150.0 and float(y2["duration"]) == 300.0 and float(y5["duration"]) == 720.0 and float(y18["duration"]) == 1200.0,
		"Year stages use graduated durations (02:30 -> 05:00 -> 12:00 -> 20:00)"
	)

	# 2. Verify ProgressionStore dual-track talents & disk persistence round-trip
	var test_save := "user://_verify_slice_03_save.json"
	if FileAccess.file_exists(test_save):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save))
	var store: RefCounted = PROGRESSION_SCRIPT.new(true, test_save)
	store.set("essence", 10)
	var b1 := bool(store.call("upgrade_talent", "sword_might"))
	var b2 := bool(store.call("upgrade_talent", "hell_1_arm"))
	var b3 := bool(store.call("upgrade_talent", "hell_4_nebula"))
	var reloaded: RefCounted = PROGRESSION_SCRIPT.new(true, test_save)
	_assert_true(
		b1 and b2 and b3 and int(reloaded.call("get_level", "hell_4_nebula")) == 1 and int(reloaded.call("get_level", "sword_might")) == 1,
		"ProgressionStore upgrades Six Swords & Anmie Hell talents and persists across reloads"
	)
	reloaded.call("refund_all")
	_assert_true(
		int(reloaded.get("essence")) == 10 and int(reloaded.call("get_level", "hell_1_arm")) == 0,
		"ProgressionStore refund_all restores 100% spent essence"
	)
	if FileAccess.file_exists(test_save):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save))

	# 3. Boot Main with isolated in-memory ProgressionStore
	var main_node := MAIN_SCENE.instantiate()
	root.add_child(main_node)
	current_scene = main_node
	var mem_store: RefCounted = PROGRESSION_SCRIPT.new(false)
	mem_store.set("essence", 12)
	mem_store.call("upgrade_talent", "hell_1_arm")
	mem_store.call("upgrade_talent", "hell_4_nebula")
	mem_store.call("upgrade_talent", "hell_5_armor")
	main_node.set("progression", mem_store)

	main_node.call("_start_run", 1)
	var player := main_node.get("player") as PrototypePlayer
	main_node.set("spawn_timer", 999.0)
	_assert_true(
		player.max_health == 12 and player.nebula_eye_level == 1 and player.minion_count == 1,
		"Meta-talents (First Hell +HP, Fourth Hell Nebula Eye, Fifth Hell Shadow Thrall) carry into stage run"
	)
	_assert_true(
		get_nodes_in_group("terrain_pillars").size() == 6 and (main_node.get("terrain_zones") as Array).size() == 4,
		"Stage spawns 6 tactical terrain pillars and 4 featured ground zones"
	)

	# 4. Verify Terrain Pillar blocks enemy magic projectile
	var pillars := get_nodes_in_group("terrain_pillars")
	var first_pillar := pillars[0] as Node2D
	var test_orb := ENEMY_ORB_SCRIPT.new() as Node2D
	main_node.add_child(test_orb)
	test_orb.call("configure", first_pillar.global_position + Vector2(-42, 0), Vector2.RIGHT, player, 240.0, 1)
	_step_frames(main_node, 20)
	_assert_true(
		get_nodes_in_group("enemy_projectiles").is_empty(),
		"Tactical terrain pillars block and shatter incoming enemy magic orbs"
	)

	# 5. Verify Fourth Sword: Lian entangles/slows & Fourth Hell: Nebula Curse amplifies damage
	player.storm_skill_timer = 99.0
	player.attack_timer = 99.0
	player.apply_upgrade("jian_lian")
	var foe := main_node.call("_spawn_specific_enemy", PrototypeEnemy.Archetype.HEAVY_GUARD, Vector2(95.0, 0.0)) as PrototypeEnemy
	foe.health = 30
	_step_frames(main_node, 60)
	_assert_true(
		foe.entangle_timer > 0.0 and foe.nebula_curse_timer > 0.0 and foe.health < 30,
		"Fourth Sword (Lian) entangles/damages nearby enemies and Fourth Hell (Nebula Eye) brands high-HP target"
	)

	# 6. Verify Fifth Sword: Luoye intercepts incoming enemy projectiles & Sixth Sword: Moon Gate fires wide arc
	var incoming_orb := ENEMY_ORB_SCRIPT.new() as Node2D
	main_node.add_child(incoming_orb)
	incoming_orb.call("configure", player.global_position + Vector2(110, 0), Vector2.LEFT, player, 60.0, 1)
	player.apply_upgrade("jian_luoye")
	player.apply_upgrade("yue_zhi_fei")
	player.luoye_timer = 0.0
	player.moon_gate_timer = 0.0
	_step_frames(main_node, 5)
	var saw_moon_arc := false
	for p in get_nodes_in_group("projectiles"):
		if String(p.get("wave_kind")) == "moon_gate":
			saw_moon_arc = true
	_assert_true(
		get_nodes_in_group("enemy_projectiles").is_empty() and saw_moon_arc,
		"Fifth Sword (Luoye) slices enemy projectiles mid-air and Sixth Sword (Moon Gate) fires giant crescent arc"
	)

	# 7. Verify Stage Boss spawns at stage_duration, displays Boss HP bar, and awards persistent essence on kill
	var essence_before := int(mem_store.get("essence"))
	main_node.set("elapsed", 150.5)
	_step_frames(main_node, 2)
	var boss_panel := main_node.get("boss_bar_panel") as PanelContainer
	var active_boss := main_node.get("active_boss") as PrototypeEnemy
	_assert_true(
		active_boss != null and boss_panel.visible and active_boss.archetype == PrototypeEnemy.Archetype.STAGE_BOSS,
		"Reaching stage end time triggers Stage Boss battle and top Boss health bar"
	)
	active_boss.take_damage(9999, Vector2.ZERO, "moon")
	_assert_true(
		int(main_node.get("state")) == 4 and int(mem_store.get("essence")) > essence_before and bool(mem_store.call("is_year_cleared", 1)),
		"Defeating Stage Boss wins the stage, marks Year 1 cleared, and awards persistent essence crystals"
	)

	if failures.is_empty():
		print("ALL SLICE 03 VERIFICATION CHECKS PASSED.")
		quit(0)
	else:
		printerr("FAILED CHECKS: %d" % failures.size())
		quit(1)
