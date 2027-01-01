extends SceneTree

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy.tscn")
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
			for group_name in ["player", "enemies", "projectiles", "enemy_projectiles", "terrain_pillars"]:
				for node in get_nodes_in_group(group_name):
					if is_instance_valid(node):
						if node.has_method("_process"):
							node.call("_process", delta)
						if node.has_method("_physics_process"):
							node.call("_physics_process", delta)


func _run_all() -> void:
	# 1. Verify all 12 transparent portrait PNGs + 4 code-generated Boss SVG sources exist and have clean alpha cutouts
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
		var corner_tl := img.get_pixel(2, 2).a
		var corner_tr := img.get_pixel(477, 2).a
		var body_center := img.get_pixel(240, 360).a
		if corner_tl > 0.03 or corner_tr > 0.03 or body_center < 0.85:
			pngs_ok = false
			break

	var svgs_ok := true
	for svg_key in ["frost_warden", "black_drake", "wailing_colossus", "doomsday_arbiter"]:
		if not FileAccess.file_exists("res://assets/portraits/svg/%s.svg" % svg_key):
			svgs_ok = false
			break

	_assert_true(
		pngs_ok and svgs_ok,
		"All 12 480x640 RGBA portraits (6 Wind Fantasy painter originals + 2 Baichi variants + 4 ThorVG code-rendered Bosses) have transparent corners, opaque silhouettes, and preserved SVG sources"
	)

	# 2. Verify CharacterPortrait texture loading, Baichi expression/Nebula variant switching, & frameless tachie mode
	var test_port := CHARACTER_PORTRAIT_SCRIPT.new() as Control
	test_port.call("configure", "baichi", "calm", true, Vector2(296, 395), false, false, true)
	var base_ok := bool(test_port.call("has_loaded_texture")) and String(test_port.call("get_loaded_texture_path")).ends_with("baichi.png") and bool(test_port.get("frameless_tachie"))
	test_port.call("configure", "baichi", "hurt", true, Vector2(156, 182), false, false, false)
	var hurt_ok := bool(test_port.call("has_loaded_texture")) and String(test_port.call("get_loaded_texture_path")).ends_with("baichi_hurt.png")
	test_port.call("configure", "baichi", "calm", true, Vector2(296, 395), false, true, true)
	var neb_ok := bool(test_port.call("has_loaded_texture")) and String(test_port.call("get_loaded_texture_path")).ends_with("baichi_nebula.png")
	test_port.free()
	_assert_true(
		base_ok and hurt_ok and neb_ok,
		"CharacterPortrait loads external high-res Texture2D assets, switches Baichi calm/hurt/nebula variants, and supports frameless standing tachie mode"
	)

	# 3. Verify 4-beat story closed loop (including new 'victory' beat) + non-pausing live battle banter toast
	var victory_beats_ok := true
	for y in [1, 2, 3, 5, 18]:
		var v_beat: Dictionary = STORY_CATALOG_SCRIPT.get_story_beat(y, "victory")
		var v_lines: Array = v_beat.get("lines", [])
		if v_beat.is_empty() or v_lines.is_empty():
			victory_beats_ok = false

	var main_node := MAIN_SCENE.instantiate()
	root.add_child(main_node)
	current_scene = main_node
	var mem_store: RefCounted = PROGRESSION_SCRIPT.new(false)
	main_node.set("progression", mem_store)

	main_node.call("_start_run", 1, true)
	main_node.set("spawn_timer", 999.0)
	var left_port := main_node.get("dialogue_left_portrait") as Control
	var tachie_stage_ok := (
		int(main_node.get("state")) == 5
		and left_port != null
		and left_port.size.x >= 290.0
		and left_port.size.y >= 390.0
		and bool(left_port.get("frameless_tachie"))
		and bool(left_port.call("has_loaded_texture"))
	)
	main_node.call("_skip_story_beat")

	# Spawn Elite Warden -> verify non-pausing live battle banter toast appears without pausing combat
	var elite := main_node.call("_spawn_specific_enemy", PrototypeEnemy.Archetype.ELITE_WARDEN, Vector2(360, 0)) as PrototypeEnemy
	var banter_panel := main_node.get("banter_panel") as PanelContainer
	var banter_ok := (
		is_instance_valid(elite)
		and banter_panel != null
		and banter_panel.visible
		and int(main_node.get("state")) == 1
		and not paused
	)

	# Trigger Mid -> Boss arrival -> skip pre_boss -> defeat Boss -> verify 'victory' beat plays then transitions to Victory End Screen
	main_node.set("elapsed", 75.2)
	_step_frames(main_node, 1)
	var mid_ok := String(main_node.get("current_story_beat_id")) == "mid"
	main_node.call("_skip_story_beat")
	main_node.set("elapsed", 150.2)
	_step_frames(main_node, 1)
	var pre_ok := String(main_node.get("current_story_beat_id")) == "pre_boss"
	main_node.call("_skip_story_beat")
	var boss := main_node.get("active_boss") as PrototypeEnemy
	var boss_rage_bark_ok := false
	if is_instance_valid(boss):
		boss.take_damage(int(boss.max_health * 0.55), Vector2.RIGHT * 80.0, "anmie")
		boss_rage_bark_ok = boss.boss_phase_two and banter_panel.visible
		boss.take_damage(9999, Vector2.RIGHT * 120.0, "moon")
	var victory_dialogue_triggered := int(main_node.get("state")) == 5 and String(main_node.get("current_story_beat_id")) == "victory"
	for _i in range(6):
		if int(main_node.get("state")) != 5:
			break
		main_node.call("_advance_story_line")
	var ended_won := int(main_node.get("state")) == 4 and bool(main_node.get("last_run_won"))

	_assert_true(
		victory_beats_ok and tachie_stage_ok and mid_ok and pre_ok and banter_ok and boss_rage_bark_ok and victory_dialogue_triggered and ended_won,
		"Frameless 296x395 dialogue stage, 4-beat loop (intro/mid/pre_boss/victory), and non-pausing Elite/Boss battle banter toast all work cleanly"
	)

	# 4. Verify Protagonist year-aware companion visual mode (Year 1 baby swaddle vs Year 5 spirit ward), dynamic swing & projectile ribbon trails
	var player := main_node.get("player") as PrototypePlayer
	main_node.call("_start_run", 1, false)
	main_node.set("spawn_timer", 999.0)
	var mode_y1 := player.get_companion_visual_mode()
	main_node.call("_start_run", 5, false)
	main_node.set("spawn_timer", 999.0)
	var mode_y5 := player.get_companion_visual_mode()

	var dummy := main_node.call("_spawn_specific_enemy", PrototypeEnemy.Archetype.HEAVY_GUARD, Vector2(210, 0)) as PrototypeEnemy
	dummy.max_health = 120
	dummy.health = 120
	var prev_swing_side := player.swing_side
	_step_frames(main_node, 6)
	var swung_ok := player.sword_swing_timer > 0.0 and player.swing_side != prev_swing_side
	var trail_ok := false
	for proj in get_nodes_in_group("projectiles"):
		var pts: Array = proj.get("trail_points")
		if pts.size() >= 2:
			trail_ok = true
			break

	_assert_true(
		mode_y1 == "baby_swaddle" and mode_y5 == "spirit_ward" and swung_ok and trail_ok,
		"Protagonist switches between Year 1 baby swaddle and Year 5 spirit ward, alternates sword swing arc, and emits multi-point projectile ribbon trails"
	)

	# 5. Verify Combat Hit-Feel: enemy impact_squash_timer, slash_effects, combo counter, shatter_shards/ground_scars, & safe Engine.time_scale recovery
	dummy.take_damage(3, Vector2.RIGHT * 140.0, "anmie")
	dummy.take_damage(4, Vector2.RIGHT * 180.0, "moon")
	var squash_ok := dummy.impact_squash_timer > 0.0
	var slash_fx: Array = main_node.get("slash_effects")
	var combo_panel := main_node.get("combo_panel") as PanelContainer
	var combo_ok := int(main_node.get("combo_count")) >= 2 and combo_panel != null and combo_panel.visible

	var fodder := main_node.call("_spawn_specific_enemy", PrototypeEnemy.Archetype.ASSASSIN, Vector2(120, 40)) as PrototypeEnemy
	fodder.take_damage(999, Vector2.RIGHT * 180.0, "moon")
	var shards: Array = main_node.get("shatter_shards")
	var scars: Array = main_node.get("ground_scars")
	var kill_fx_ok := not shards.is_empty() and not scars.is_empty()
	_step_frames(main_node, 4)
	var timescale_recovered := is_equal_approx(Engine.time_scale, 1.0)

	_assert_true(
		squash_ok and not slash_fx.is_empty() and combo_ok and kill_fx_ok and timescale_recovered,
		"Hit-feel pipeline triggers enemy squash deformation, directional slash gashes, combo badge, shatter shards, ground scars, and reliably restores Engine.time_scale == 1.0"
	)

	# 6. Verify Thematic Ground Decor & Sword-Terrain Resonance Shockwave
	var decor: Array = main_node.get("ground_decor")
	var pillars := get_nodes_in_group("terrain_pillars")
	var resonance_ok := false
	if not pillars.is_empty():
		var p0 := pillars[0] as Node2D
		var near_foe := main_node.call("_spawn_specific_enemy", PrototypeEnemy.Archetype.HEAVY_GUARD, p0.global_position + Vector2(68, 0)) as PrototypeEnemy
		near_foe.max_health = 60
		near_foe.health = 60
		var hp_before := near_foe.health
		var triggered := bool(p0.call("on_sword_hit", p0.global_position, "anmie"))
		var on_cd := float(p0.get("resonance_cooldown")) > 5.0
		var second_blocked := not bool(p0.call("on_sword_hit", p0.global_position, "anmie"))
		resonance_ok = (
			triggered
			and on_cd
			and second_blocked
			and int(main_node.get("resonance_blast_count")) >= 1
			and near_foe.health < hp_before
			and near_foe.entangle_timer > 0.0
		)

	_assert_true(
		decor.size() >= 20 and resonance_ok,
		"Thematic arena ground decor populates per stage and striking a charged TerrainPillar unleashes elemental resonance damage/slow with recharge cooldown"
	)

	if failures.is_empty():
		print("ALL SLICE 05 VERIFICATION CHECKS PASSED.")
		quit(0)
	else:
		printerr("FAILED CHECKS: %d" % failures.size())
		quit(1)
