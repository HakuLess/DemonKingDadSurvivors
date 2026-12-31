extends SceneTree

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy.tscn")
const STAGE_CATALOG_SCRIPT: Script = preload("res://scripts/stage_catalog.gd")
const PROGRESSION_SCRIPT: Script = preload("res://scripts/progression_store.gd")
const CHARACTER_CATALOG_SCRIPT: Script = preload("res://scripts/character_catalog.gd")
const CHARACTER_PORTRAIT_SCRIPT: Script = preload("res://scripts/character_portrait.gd")
const STORY_CATALOG_SCRIPT: Script = preload("res://scripts/story_catalog.gd")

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
	# 1. Verify Character Catalog (10 profiles) & 3-Beat Story Catalog across all 5 playable years
	var chars: Array = CHARACTER_CATALOG_SCRIPT.get_all_characters()
	var beats_ok := true
	for y in [1, 2, 3, 5, 18]:
		for beat_id in ["intro", "mid", "pre_boss"]:
			var beat: Dictionary = STORY_CATALOG_SCRIPT.get_story_beat(y, beat_id)
			var lines: Array = beat.get("lines", [])
			if beat.is_empty() or lines.is_empty():
				beats_ok = false
	_assert_true(
		chars.size() == 10 and beats_ok,
		"CharacterCatalog defines 10 novel profiles and StoryCatalog provides intro/mid/pre_boss beats for Years 1, 2, 3, 5, 18"
	)

	# 2. Verify Difficulty Tiers & Persistence in ProgressionStore
	var test_save := "user://_verify_slice_04_save.json"
	if FileAccess.file_exists(test_save):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save))
	var store: RefCounted = PROGRESSION_SCRIPT.new(true, test_save)
	store.call("set_difficulty", "hard")
	store.call("set_story_auto_play", false)
	var reloaded: RefCounted = PROGRESSION_SCRIPT.new(true, test_save)
	var hard_cfg: Dictionary = reloaded.call("get_difficulty_config")
	_assert_true(
		String(reloaded.get("difficulty_id")) == "hard"
		and not bool(reloaded.get("story_auto_play"))
		and float(hard_cfg["enemy_hp_mult"]) > 1.2
		and float(hard_cfg["enemy_damage_mult"]) > 1.2,
		"ProgressionStore switches difficulty tiers (story/normal/hard/nightmare) and persists settings to disk"
	)
	if FileAccess.file_exists(test_save):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save))

	# 3. Boot Main Scene & Verify Character Gallery renders all 10 CharacterPortrait controls
	var main_node := MAIN_SCENE.instantiate()
	root.add_child(main_node)
	current_scene = main_node
	var mem_store: RefCounted = PROGRESSION_SCRIPT.new(false)
	main_node.set("progression", mem_store)

	main_node.call("_show_character_gallery")
	var overlay_card := main_node.get("overlay_card") as VBoxContainer
	var portrait_count := 0
	for sub in overlay_card.find_children("*", "Control", true, false):
		if sub.get_script() == CHARACTER_PORTRAIT_SCRIPT:
			portrait_count += 1
	_assert_true(
		portrait_count == 10,
		"Character Gallery screen instantiates and displays all 10 bespoke CharacterPortrait busts"
	)

	# 4. Verify per-archetype distinct CollisionShape2D shapes & non-shared Shape2D instances
	var player := main_node.get("player") as PrototypePlayer
	var e_assassin := ENEMY_SCENE.instantiate() as PrototypeEnemy
	var e_beast := ENEMY_SCENE.instantiate() as PrototypeEnemy
	var e_heavy := ENEMY_SCENE.instantiate() as PrototypeEnemy
	var e_caster := ENEMY_SCENE.instantiate() as PrototypeEnemy
	var e_elite := ENEMY_SCENE.instantiate() as PrototypeEnemy
	for e in [e_assassin, e_beast, e_heavy, e_caster, e_elite]:
		main_node.add_child(e)
	e_assassin.configure(player, 80.0, 3, PrototypeEnemy.Archetype.ASSASSIN)
	e_beast.configure(player, 80.0, 5, PrototypeEnemy.Archetype.BEAST_CHARGER)
	e_heavy.configure(player, 55.0, 11, PrototypeEnemy.Archetype.HEAVY_GUARD)
	e_caster.configure(player, 65.0, 4, PrototypeEnemy.Archetype.SPELLCASTER)
	e_elite.configure(player, 66.0, 34, PrototypeEnemy.Archetype.ELITE_WARDEN)

	var s_ass := (e_assassin.get_node("CollisionShape2D") as CollisionShape2D).shape
	var s_bst := (e_beast.get_node("CollisionShape2D") as CollisionShape2D).shape
	var s_hvy := (e_heavy.get_node("CollisionShape2D") as CollisionShape2D).shape
	var s_cst := (e_caster.get_node("CollisionShape2D") as CollisionShape2D).shape
	var s_elt := (e_elite.get_node("CollisionShape2D") as CollisionShape2D).shape

	var archetypes_distinct := (
		s_ass is CapsuleShape2D
		and s_bst is CapsuleShape2D
		and s_hvy is RectangleShape2D
		and s_cst is CircleShape2D
		and s_elt is CapsuleShape2D
		and s_ass != s_bst
		and (s_ass as CapsuleShape2D).height < (s_bst as CapsuleShape2D).height
		and (s_elt as CapsuleShape2D).radius > (s_ass as CapsuleShape2D).radius
		and e_beast.orient_collider_to_motion
	)
	_assert_true(
		archetypes_distinct,
		"All 5 enemy archetypes use distinct physical CollisionShape2D geometries (slim capsule, oriented beast capsule, shield rectangle, caster circle, elite capsule)"
	)

	# 5. Verify Stage Boss distinct colliders across years & Boss Phase 2 enrage at <=50% HP
	var boss_frost := ENEMY_SCENE.instantiate() as PrototypeEnemy
	var boss_drake := ENEMY_SCENE.instantiate() as PrototypeEnemy
	var boss_colossus := ENEMY_SCENE.instantiate() as PrototypeEnemy
	var boss_arbiter := ENEMY_SCENE.instantiate() as PrototypeEnemy
	for b in [boss_frost, boss_drake, boss_colossus, boss_arbiter]:
		main_node.add_child(b)
	boss_frost.configure_as_boss(player, STAGE_CATALOG_SCRIPT.get_year_config(1)["boss"])
	boss_drake.configure_as_boss(player, STAGE_CATALOG_SCRIPT.get_year_config(2)["boss"])
	boss_colossus.configure_as_boss(player, STAGE_CATALOG_SCRIPT.get_year_config(3)["boss"])
	boss_arbiter.configure_as_boss(player, STAGE_CATALOG_SCRIPT.get_year_config(18)["boss"])

	var bs_frost := (boss_frost.get_node("CollisionShape2D") as CollisionShape2D).shape
	var bs_drake := (boss_drake.get_node("CollisionShape2D") as CollisionShape2D).shape
	var bs_col := (boss_colossus.get_node("CollisionShape2D") as CollisionShape2D).shape
	var bs_arb := (boss_arbiter.get_node("CollisionShape2D") as CollisionShape2D).shape
	boss_frost.take_damage(int(boss_frost.max_health * 0.55), Vector2.ZERO, "anmie")
	_assert_true(
		bs_frost is CapsuleShape2D
		and bs_drake is CapsuleShape2D and boss_drake.orient_collider_to_motion
		and bs_col is RectangleShape2D and (bs_col as RectangleShape2D).size.x >= 60.0
		and bs_arb is CircleShape2D and (bs_arb as CircleShape2D).radius >= 30.0
		and boss_frost.boss_phase_two,
		"Stage Bosses equip bespoke boss colliders (knight capsule, wide drake capsule, monolith rectangle, arbiter circle) and trigger Phase 2 enrage at <=50% HP"
	)

	# 6. Verify Difficulty scaling actually changes spawned enemy HP & damage multiplier
	mem_store.call("set_difficulty", "story")
	main_node.call("_start_run", 1, false)
	var easy_guard := main_node.call("_spawn_specific_enemy", PrototypeEnemy.Archetype.HEAVY_GUARD, Vector2(300, 0)) as PrototypeEnemy
	var easy_hp := easy_guard.max_health
	var easy_dmg := easy_guard.damage_scale

	mem_store.call("set_difficulty", "nightmare")
	main_node.call("_start_run", 1, false)
	var nm_guard := main_node.call("_spawn_specific_enemy", PrototypeEnemy.Archetype.HEAVY_GUARD, Vector2(300, 0)) as PrototypeEnemy
	_assert_true(
		nm_guard.max_health > easy_hp * 2 and nm_guard.damage_scale > easy_dmg * 2.0,
		"Difficulty setting scales spawned enemy max_health and damage_scale between Story (0.75x) and Nightmare (1.75x/2.0x)"
	)

	# 7. Verify 3-Beat Story Dialogue triggers at Start (intro), 50% Midpoint (mid), and Pre-Boss (pre_boss)
	mem_store.call("set_difficulty", "normal")
	mem_store.call("set_story_auto_play", true)
	main_node.call("_start_run", 1, true)
	main_node.set("spawn_timer", 999.0)
	var dialogue_root := main_node.get("dialogue_root") as Control
	var intro_ok := int(main_node.get("state")) == 5 and paused and dialogue_root.visible and String(main_node.get("current_story_beat_id")) == "intro"

	# Step through all intro lines cleanly
	for _step in range(12):
		if int(main_node.get("state")) != 5:
			break
		main_node.call("_advance_story_line")
	var resumed_after_intro := int(main_node.get("state")) == 1 and not paused and not dialogue_root.visible

	# Trigger 50% midpoint dialogue
	main_node.set("elapsed", 75.1)
	_step_frames(main_node, 1)
	var mid_ok := int(main_node.get("state")) == 5 and paused and String(main_node.get("current_story_beat_id")) == "mid"
	main_node.call("_skip_story_beat")
	var resumed_after_mid := int(main_node.get("state")) == 1 and not paused

	# Trigger 100% Stage Boss arrival + pre_boss dialogue
	main_node.set("elapsed", 150.1)
	_step_frames(main_node, 1)
	var pre_boss_ok := (
		int(main_node.get("state")) == 5
		and paused
		and main_node.get("active_boss") != null
		and String(main_node.get("current_story_beat_id")) == "pre_boss"
	)
	main_node.call("_skip_story_beat")
	var fighting_boss := int(main_node.get("state")) == 1 and not paused and main_node.get("active_boss") != null

	_assert_true(
		intro_ok and resumed_after_intro and mid_ok and resumed_after_mid and pre_boss_ok and fighting_boss,
		"Year stage triggers Intro, 50% Mid, and Pre-Boss visual-novel portrait dialogues, pausing and resuming combat cleanly"
	)

	# 8. Verify Hurt Feedback, Non-Guaranteed Defeat Flow, Consolation Essence & Difficulty Switch on End Screen
	var essence_before_loss := int(mem_store.get("essence"))
	player.invulnerability_timer = 0.0
	player.take_damage(3)
	var hurt_feedback_ok := float(main_node.get("hurt_vignette_alpha")) > 0.4 and player.hurt_flash_timer > 0.0
	player.invulnerability_timer = 0.0
	player.take_damage(999)
	var lost_run := (
		int(main_node.get("state")) == 4
		and not bool(main_node.get("last_run_won"))
		and int(mem_store.get("essence")) > essence_before_loss
	)
	main_node.call("_on_select_difficulty_end", "story")
	_assert_true(
		hurt_feedback_ok and lost_run and String(mem_store.get("difficulty_id")) == "story",
		"Player damage triggers crimson hurt feedback, lethal damage enters Defeat Retreat screen with consolation essence, and difficulty can be lowered on the end screen"
	)

	if failures.is_empty():
		print("ALL SLICE 04 VERIFICATION CHECKS PASSED.")
		quit(0)
	else:
		printerr("FAILED CHECKS: %d" % failures.size())
		quit(1)
