extends SceneTree

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const PROGRESSION_SCRIPT: Script = preload("res://scripts/progression_store.gd")
const CHARACTER_CATALOG_SCRIPT: Script = preload("res://scripts/character_catalog.gd")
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
		var sm: Node = main_node.get("sound_manager")
		if sm != null and sm.has_method("_process"):
			sm.call("_process", delta)
		main_node.call("_process", delta)
		if not paused:
			for group_name in ["player", "enemies", "projectiles", "enemy_projectiles", "terrain_pillars"]:
				for node in get_nodes_in_group(group_name):
					if is_instance_valid(node):
						if node.has_method("_process"):
							node.call("_process", delta)
						if node.has_method("_physics_process"):
							node.call("_physics_process", delta)


func _run_all() -> void:
	# 1. Verify all 12 480x640 RGBA portraits including newly integrated painter Frost Warden & Black Drake
	var portrait_keys := [
		"baichi", "baichi_nebula", "baichi_hurt",
		"bread_baby", "bread_girl", "hallelujah", "kanpa", "king_warrior",
		"frost_warden", "black_drake", "wailing_colossus", "doomsday_arbiter",
	]
	var pngs_ok := true
	for key in portrait_keys:
		var abs_path := ProjectSettings.globalize_path("res://assets/portraits/%s.png" % key)
		var img := Image.load_from_file(abs_path)
		if img == null or img.is_empty() or img.get_width() != 480 or img.get_height() != 640:
			pngs_ok = false
			break
		if img.get_pixel(2, 2).a > 0.03 or img.get_pixel(477, 2).a > 0.03 or img.get_pixel(240, 360).a < 0.88:
			pngs_ok = false
			break
	var fw_prof: Dictionary = CHARACTER_CATALOG_SCRIPT.get_character("frost_warden")
	var bd_prof: Dictionary = CHARACTER_CATALOG_SCRIPT.get_character("black_drake")
	var painter_cnt := 0
	for p_var in CHARACTER_CATALOG_SCRIPT.get_all_characters():
		var p: Dictionary = p_var
		if String(p.get("portrait_source", "")) == "painter":
			painter_cnt += 1
	_assert_true(
		pngs_ok and painter_cnt == 8 and String(fw_prof["portrait_source"]) == "painter" and String(bd_prof["portrait_source"]) == "painter",
		"All 12 480x640 RGBA portraits pass alpha cutout check and 8/10 roster characters (including Frost Warden & Black Drake) are now Wind-Fantasy painter originals"
	)

	var main_node := MAIN_SCENE.instantiate()
	root.add_child(main_node)
	current_scene = main_node
	var mem_store: RefCounted = PROGRESSION_SCRIPT.new(false)
	main_node.set("progression", mem_store)

	var sm: Node = main_node.get("sound_manager")
	if sm != null:
		sm.call("begin_timeline_recording")

	# 2. Verify Active Snow-Step Dash + Perfect-Dodge Counter ("刹那见切")
	main_node.call("_start_run", 1, false)
	main_node.set("spawn_timer", 999.0)
	var player := main_node.get("player") as PrototypePlayer
	player.global_position = Vector2.ZERO

	# Spawn threatening charger in windup + incoming enemy orb right next to dash path
	var charger := main_node.call("_spawn_specific_enemy", PrototypeEnemy.Archetype.BEAST_CHARGER, Vector2(54, 0)) as PrototypeEnemy
	charger.max_health = 40
	charger.health = 40
	charger.dash_windup_timer = 0.45
	charger.dash_direction = Vector2.LEFT

	var hostile_orb := ENEMY_ORB_SCRIPT.new() as Node2D
	main_node.add_child(hostile_orb)
	hostile_orb.call("configure", Vector2(28, 8), Vector2.LEFT, player, 180.0, 1, Color("ff5c7c"))

	var pre_hp := charger.health
	var dashed := player.try_dash(Vector2.RIGHT)
	_step_frames(main_node, 16)
	await process_frame

	var orb_sliced := (not is_instance_valid(hostile_orb)) or hostile_orb.is_queued_for_deletion()
	var dodge_ok := (
		dashed
		and player.perfect_dodge_count >= 1
		and player.dash_ghosts.size() >= 1
		and orb_sliced
		and charger.health < pre_hp
		and player.dash_cooldown_timer < player.get_dash_max_cooldown() * 0.65
	)
	_assert_true(
		dodge_ok,
		"Active Snow-Step Dash displaces protagonist with afterimages and triggers Perfect-Dodge Counter (slices enemy orbs, counter-damages charger, refunds ~50% cooldown)"
	)

	# 3. Verify 3 Dual-Track Synergy Evolutions + Golden Evolution Card Priority + Reroll System + Build Dock
	main_node.call("_start_run", 2, false)
	main_node.set("spawn_timer", 999.0)
	player.apply_upgrade("yue_zhi_fei")
	player.apply_upgrade("yue_zhi_fei")
	player.apply_upgrade("hell_nebula")
	player.apply_upgrade("hell_nebula")
	var eclipse_ready := player.can_unlock_evolution("evo_eclipse")
	main_node.call("_open_upgrade")
	var choices_before: Array = (main_node.get("current_upgrade_choices") as Array).duplicate()
	var has_gold_evo_card := choices_before.has("evo_eclipse")
	var rerolls_before := int(main_node.get("rerolls_left"))
	main_node.call("_reroll_upgrade_choices")
	var rerolls_after := int(main_node.get("rerolls_left"))
	main_node.call("_choose_upgrade", "evo_eclipse")

	# Also verify the other 2 evolutions unlock cleanly and spawn eclipse_gate projectile
	player.apply_upgrade("jian_lian")
	player.apply_upgrade("jian_lian")
	player.apply_upgrade("chongming")
	player.apply_upgrade("chongming")
	var blood_web_ready := player.can_unlock_evolution("evo_blood_web")
	player.apply_upgrade("evo_blood_web")

	player.apply_upgrade("storm_wider")
	player.apply_upgrade("jian_luoye")
	player.apply_upgrade("jian_luoye")
	var tempest_ready := player.can_unlock_evolution("evo_black_tempest")
	player.apply_upgrade("evo_black_tempest")

	var dummy_target := main_node.call("_spawn_specific_enemy", PrototypeEnemy.Archetype.HEAVY_GUARD, Vector2(180, 0)) as PrototypeEnemy
	dummy_target.max_health = 90
	dummy_target.health = 90
	player.moon_gate_timer = 0.01
	_step_frames(main_node, 8)
	var found_eclipse_proj := false
	for p in get_nodes_in_group("projectiles"):
		if is_instance_valid(p) and String(p.get("wave_kind")) == "eclipse_gate":
			found_eclipse_proj = true
			break
	var dock_row := main_node.get("build_dock_row") as HBoxContainer
	_assert_true(
		eclipse_ready
		and has_gold_evo_card
		and rerolls_after == rerolls_before - 1
		and blood_web_ready
		and tempest_ready
		and player.evo_eclipse_active
		and player.evo_blood_web_active
		and player.evo_black_tempest_active
		and found_eclipse_proj
		and dock_row != null
		and dock_row.get_child_count() >= 5,
		"All 3 Dual-Track Synergy Evolutions (Void Eclipse, Blood-Hell Web, Black Tempest), upgrade card prioritization, Reroll [R], and Build Dock work cleanly"
	)

	# 4. Verify Battlefield Micro-Objectives: Elite Relic Chest + Full-Map Magnet + Chain Trial Shrine
	main_node.call("_start_run", 1, false)
	main_node.set("spawn_timer", 999.0)
	player.global_position = Vector2.ZERO
	var far_orb := preload("res://scripts/experience_orb.gd").new() as PrototypeExperienceOrb
	far_orb.amount = 2
	far_orb.global_position = Vector2(620, 410)
	main_node.add_child(far_orb)

	var elite := main_node.call("_spawn_specific_enemy", PrototypeEnemy.Archetype.ELITE_WARDEN, Vector2(110, 0)) as PrototypeEnemy
	elite.take_damage(9999, Vector2.RIGHT, "anmie")
	var chests_spawned := (main_node.get("relic_chests") as Array).size() == 1
	player.global_position = Vector2(110, 0)
	_step_frames(main_node, 4)
	var chest_opened_ok := int(main_node.get("relic_chests_opened")) == 1 and far_orb.force_vacuum and int(main_node.get("rerolls_left")) == 3
	# Picking up the Elite's 6-XP gem also levels up the player; select an upgrade before testing Chain Trial Shrine
	if int(main_node.get("state")) == 3:
		var up_arr: Array = main_node.get("current_upgrade_choices")
		if not up_arr.is_empty():
			main_node.call("_choose_upgrade", String(up_arr[0]))

	main_node.call("_spawn_chain_trial", Vector2(-120, 0))
	player.global_position = Vector2(-120, 0)
	_step_frames(main_node, 210) # ~3.5s standing inside trial circle -> reaches 100% and opens free upgrade
	var trial_ok := int(main_node.get("trials_completed")) == 1 and int(main_node.get("trial_bonus_essence")) == 1 and int(main_node.get("state")) == 3
	if int(main_node.get("state")) == 3:
		var c_arr: Array = main_node.get("current_upgrade_choices")
		if not c_arr.is_empty():
			main_node.call("_choose_upgrade", String(c_arr[0]))
	_assert_true(
		chests_spawned and chest_opened_ok and trial_ok,
		"Elite slaying drops Relic Chest (triggers full-map XP magnet + double upgrade + reroll+1) and Chain Trial Shrine awards free upgrade & bonus essence at 100%"
	)

	# 5. Verify Climax Wave Surge Events & Charger Danger Telegraph State
	main_node.call("_trigger_wave_surge", "charger_pack")
	_step_frames(main_node, 12)
	var wave_alert := main_node.get("wave_alert_panel") as PanelContainer
	var found_telegraph_charger := false
	for candidate in get_nodes_in_group("enemies"):
		if is_instance_valid(candidate) and int(candidate.get("archetype")) == PrototypeEnemy.Archetype.BEAST_CHARGER:
			if float(candidate.get("dash_windup_timer")) > 0.0 or bool(candidate.get("is_dashing")):
				found_telegraph_charger = true
				break
	var pickups_cnt := (main_node.get("field_pickups") as Array).size()
	_assert_true(
		int(main_node.get("wave_surges_triggered")) >= 1 and wave_alert != null and wave_alert.visible and found_telegraph_charger and pickups_cnt >= 1,
		"Climax Wave Surge spawns synchronized charger pack with active crimson telegraph windup, alert banner, and reward magnet star pickup"
	)

	# 6. Verify Zero-Dependency Procedural SoundManager & RIFF WAV Timeline Export
	var expected_sfx := [
		"slash", "heavy_slash", "hit", "kill", "xp_pickup", "dash", "perfect_dodge",
		"level_up", "evolution", "chest", "resonance", "warning", "hurt", "bgm_loop",
	]
	var sfx_samples: Dictionary = sm.get("samples") if sm != null else {}
	var all_sfx_ok := sm != null
	for sid in expected_sfx:
		if not sfx_samples.has(sid):
			all_sfx_ok = false
			break
		var stream := sfx_samples[sid] as AudioStreamWAV
		if stream == null or stream.data.size() < 512:
			all_sfx_ok = false
			break

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.artifacts"))
	var test_wav_path := ProjectSettings.globalize_path("res://.artifacts/verify-slice-06-test.wav")
	var wav_exported := bool(sm.call("export_timeline_wav", test_wav_path, 2.0, 0.22)) if sm != null else false
	var wav_valid := FileAccess.file_exists(test_wav_path) and FileAccess.get_file_as_bytes(test_wav_path).size() > 44000
	if FileAccess.file_exists(test_wav_path):
		DirAccess.remove_absolute(test_wav_path)

	_step_frames(main_node, 10)
	_assert_true(
		all_sfx_ok and wav_exported and wav_valid and is_equal_approx(Engine.time_scale, 1.0),
		"Procedural SoundManager synthesizes all 14 16-bit PCM SFX/BGM streams, exports frame-accurate RIFF WAV mix, and maintains Engine.time_scale == 1.0"
	)

	main_node.queue_free()
	await process_frame
	if failures.is_empty():
		print("ALL SLICE 06 VERIFICATION CHECKS PASSED.")
		quit(0)
	else:
		push_error("Slice 06 verification failed (%d checks)." % failures.size())
		quit(1)
