extends Node

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const PROGRESSION_SCRIPT: Script = preload("res://scripts/progression_store.gd")
const ENEMY_ORB_SCRIPT: Script = preload("res://scripts/enemy_projectile.gd")

var main_node: Node2D
var player: PrototypePlayer
var sound_manager: Node
var banner_label: Label
var sim_time: float = 0.0
var exported_audio: bool = false

var opened_gallery: bool = false
var captured_gallery: bool = false

var started_y1: bool = false
var spawned_y1_pack: bool = false
var triggered_perfect_dodge: bool = false
var captured_dodge: bool = false

var opened_evo_upgrade: bool = false
var captured_upgrade: bool = false
var chosen_evo_upgrade: bool = false

var started_y2_climax: bool = false
var opened_y2_chest: bool = false
var captured_evolution: bool = false

var y2_preboss_triggered: bool = false
var y2_preboss_advanced: bool = false
var captured_dialogue: bool = false
var y2_preboss_done: bool = false
var y2_boss_enraged: bool = false
var captured_boss: bool = false
var y2_boss_slain: bool = false


func _ready() -> void:
	seed(20270102)
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.artifacts/media"))
	main_node = MAIN_SCENE.instantiate() as Node2D
	add_child(main_node)

	sound_manager = main_node.get("sound_manager") as Node
	if sound_manager != null:
		sound_manager.call("begin_timeline_recording")

	var demo_store: RefCounted = PROGRESSION_SCRIPT.new(false)
	demo_store.set("essence", 18)
	demo_store.call("upgrade_talent", "hell_1_arm")
	demo_store.call("upgrade_talent", "hell_4_nebula")
	demo_store.call("upgrade_talent", "hell_4_nebula")
	demo_store.call("upgrade_talent", "hell_5_armor")
	demo_store.call("upgrade_talent", "sword_might")
	demo_store.call("upgrade_talent", "sword_haste")
	main_node.set("progression", demo_store)
	main_node.call("_show_start_screen")
	player = main_node.get("player") as PrototypePlayer

	var banner_layer := CanvasLayer.new()
	banner_layer.layer = 10
	add_child(banner_layer)
	var badge := PanelContainer.new()
	badge.position = Vector2(736, 12)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.09, 0.16, 0.92)
	style.border_color = Color(1.0, 0.78, 0.42, 0.92)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 7.0
	style.content_margin_bottom = 7.0
	badge.add_theme_stylebox_override("panel", style)
	banner_layer.add_child(badge)

	banner_label = Label.new()
	banner_label.text = "阶段 1｜8/10《风色幻想》画师原画立绘图鉴（新增首领：霜骸 & 暗鳞）"
	banner_label.add_theme_font_size_override("font_size", 13)
	banner_label.modulate = Color("ffe69c")
	badge.add_child(banner_label)


func _exit_tree() -> void:
	_export_recorded_audio()


func _export_recorded_audio() -> void:
	if exported_audio or sound_manager == null:
		return
	exported_audio = true
	var wav_abs := ProjectSettings.globalize_path("res://.artifacts/slice-06-audio.wav")
	sound_manager.call("export_timeline_wav", wav_abs, maxf(sim_time + 0.25, 34.8), 0.24)


func _process(delta: float) -> void:
	sim_time += delta
	if sim_time >= 34.6 and not exported_audio:
		_export_recorded_audio()

	# Phase 1 (0.2s - 2.9s): Updated 10-Character Gallery with Painter Frost Warden & Black Drake
	if not opened_gallery and sim_time >= 0.20:
		opened_gallery = true
		main_node.call("_show_character_gallery")

	if not captured_gallery and sim_time >= 1.70:
		captured_gallery = true
		_save_shot("res://.artifacts/media/slice-06-gallery.png")

	# Phase 2 (2.9s - 9.4s): Active Snow-Step Dash + Perfect-Dodge Counter + Crimson Telegraph Lanes + Chain Trial Shrine
	if not started_y1 and sim_time >= 2.90:
		started_y1 = true
		banner_label.text = "阶段 2｜敌人红线冲锋预警 + 【踏雪瞬步·刹那见切】反击 + 锁链试炼阵"
		main_node.call("_start_run", 1, false)
		player.global_position = Vector2(-60, 10)
		player.apply_upgrade("chongming")
		player.apply_upgrade("chongming")
		player.apply_upgrade("jian_lian")
		player.apply_upgrade("yue_zhi_fei")
		player.apply_upgrade("yue_zhi_fei")
		main_node.call("_spawn_chain_trial", Vector2(70, -18))
		main_node.set("spawn_timer", 1.5)
		return

	if started_y1 and not spawned_y1_pack and sim_time >= 4.20:
		spawned_y1_pack = true
		main_node.call("_trigger_wave_surge", "charger_pack")
		for i in range(3):
			var c := main_node.call("_spawn_specific_enemy", PrototypeEnemy.Archetype.BEAST_CHARGER, player.global_position + Vector2(150, -45 + i * 48)) as PrototypeEnemy
			if c != null:
				c.max_health = 32
				c.health = 32
				c.dash_direction = (player.global_position - c.global_position).normalized()
				c.dash_windup_timer = 0.72
		var orb := ENEMY_ORB_SCRIPT.new() as Node2D
		main_node.add_child(orb)
		orb.call("configure", player.global_position + Vector2(42, 6), Vector2.LEFT, player, 165.0, 1, Color("ff5c7c"))

	if spawned_y1_pack and not triggered_perfect_dodge and sim_time >= 4.58:
		triggered_perfect_dodge = true
		player.try_dash(Vector2.RIGHT)

	if triggered_perfect_dodge and not captured_dodge and sim_time >= 4.78:
		captured_dodge = true
		_save_shot("res://.artifacts/media/slice-06-dodge.png")

	# Phase 3 (9.4s - 12.6s): Golden Dual-Track Synergy Evolution Card + Recipe Hints + Reroll [R]
	if started_y1 and not opened_evo_upgrade and sim_time >= 9.40:
		opened_evo_upgrade = true
		banner_label.text = "阶段 3｜双途共鸣奥义觉醒金卡 + 配方提示 + 重随剑意 [R]"
		var forced: Array[String] = ["evo_eclipse", "jian_lian", "jian_luoye"]
		main_node.call("_open_upgrade", forced)
		return

	if opened_evo_upgrade and not captured_upgrade and sim_time >= 10.70:
		captured_upgrade = true
		_save_shot("res://.artifacts/media/slice-06-upgrade.png")

	if opened_evo_upgrade and not chosen_evo_upgrade and sim_time >= 12.20:
		chosen_evo_upgrade = true
		main_node.call("_choose_upgrade", "evo_eclipse")
		return

	# Phase 4 (12.8s - 22.0s): Year 2 Black Dragon Cavern — Triple Synergy Evolutions + Elite Relic Chest + Full-Map Gem Vacuum
	if chosen_evo_upgrade and not started_y2_climax and sim_time >= 12.80:
		started_y2_climax = true
		banner_label.text = "阶段 4｜三大双途奥义（虚无噬月/血狱剑网/黑岚断界）+ 暗灭遗匣全场吸魂"
		main_node.call("_start_run", 2, false)
		player.global_position = Vector2(-40, 20)
		player.apply_upgrade("yue_zhi_fei")
		player.apply_upgrade("yue_zhi_fei")
		player.apply_upgrade("evo_eclipse")
		player.apply_upgrade("chongming")
		player.apply_upgrade("chongming")
		player.apply_upgrade("jian_lian")
		player.apply_upgrade("jian_lian")
		player.apply_upgrade("evo_blood_web")
		player.apply_upgrade("storm_wider")
		player.apply_upgrade("jian_luoye")
		player.apply_upgrade("jian_luoye")
		player.apply_upgrade("evo_black_tempest")
		main_node.call("_trigger_wave_surge", "encirclement")
		main_node.call("_spawn_relic_chest", Vector2(135, 18))
		# Scatter XP gems around the arena so Relic Chest full-map vacuum creates a gem stream!
		var orb_script: Script = preload("res://scripts/experience_orb.gd")
		for k in range(14):
			var gem := orb_script.new() as PrototypeExperienceOrb
			gem.amount = 2 if k % 2 == 0 else 3
			gem.global_position = Vector2.from_angle(TAU * float(k) / 14.0) * 260.0
			main_node.add_child(gem)
		player.moon_gate_timer = 0.25
		player.storm_skill_timer = 0.55
		return

	if started_y2_climax and not opened_y2_chest and sim_time >= 15.10:
		opened_y2_chest = true
		player.global_position = Vector2(128, 18)
		player.moon_gate_timer = 0.05

	if opened_y2_chest and not captured_evolution and sim_time >= 15.85:
		for candidate in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(candidate):
				candidate.set("hit_flash_timer", 0.0)
		captured_evolution = true
		_save_shot("res://.artifacts/media/slice-06-evolution.png")

	# Phase 5 (21.5s - 35.0s): Year 2 Boss Pre-Battle《风色幻想》Painter Tachie (Baichi vs Black Drake 暗鳞!) + Boss Enrage Showdown
	if started_y2_climax and not y2_preboss_triggered and sim_time >= 21.50:
		y2_preboss_triggered = true
		banner_label.text = "阶段 5｜第2年首领「暗鳞」新画师原画立绘对峙 & 虚无噬月决战"
		main_node.set("run_story_active", true)
		main_node.set("story_mid_shown", true)
		main_node.set("elapsed", 300.2)
		return

	if y2_preboss_triggered and not y2_preboss_advanced and sim_time >= 22.80:
		y2_preboss_advanced = true
		var dlg_lbl := main_node.get("dialogue_text_label") as Label
		if dlg_lbl != null:
			dlg_lbl.visible_characters = -1

	if y2_preboss_advanced and not captured_dialogue and sim_time >= 23.60:
		captured_dialogue = true
		_save_shot("res://.artifacts/media/slice-06-dialogue.png")

	if y2_preboss_advanced and not y2_preboss_done and sim_time >= 25.10:
		y2_preboss_done = true
		main_node.call("_skip_story_beat")
		return

	if y2_preboss_done and not y2_boss_enraged and sim_time >= 26.80:
		var boss_node := main_node.get("active_boss") as PrototypeEnemy
		if is_instance_valid(boss_node):
			y2_boss_enraged = true
			boss_node.global_position = player.global_position + Vector2(185, -18)
			boss_node.take_damage(int(boss_node.max_health * 0.54), Vector2.RIGHT * 140.0, "moon")
			boss_node.cast_cooldown_timer = 0.08
			player.moon_gate_timer = 0.08

	if y2_boss_enraged and not captured_boss and sim_time >= 28.05:
		var boss_node := main_node.get("active_boss") as PrototypeEnemy
		if is_instance_valid(boss_node):
			boss_node.hit_flash_timer = 0.0
			boss_node.queue_redraw()
		captured_boss = true
		_save_shot("res://.artifacts/media/slice-06-boss.png")

	if y2_boss_enraged and not y2_boss_slain and sim_time >= 31.80:
		var boss_node := main_node.get("active_boss") as PrototypeEnemy
		if is_instance_valid(boss_node):
			y2_boss_slain = true
			main_node.set("run_story_active", false)
			boss_node.take_damage(99999, Vector2.RIGHT * 220.0, "moon")
			return

	var current_state := int(main_node.get("state"))
	if current_state == 3 and not (opened_evo_upgrade and not chosen_evo_upgrade):
		var c_arr: Array = main_node.get("current_upgrade_choices")
		if not c_arr.is_empty():
			main_node.call("_choose_upgrade", String(c_arr[0]))
	elif current_state == 1:
		_drive_player_ai()


func _save_shot(res_path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(ProjectSettings.globalize_path(res_path))


func _drive_player_ai() -> void:
	if not is_instance_valid(player):
		return

	# If a Chain Trial or Relic Chest is active nearby, steer gently toward it like a skilled player!
	var chests: Array = main_node.get("relic_chests")
	if not chests.is_empty():
		var cpos: Vector2 = chests[0]["pos"]
		var to_c := cpos - player.global_position
		if to_c.length_squared() > 24.0 * 24.0:
			player.move_override = to_c.normalized()
			return

	var trial: Dictionary = main_node.get("active_trial")
	if not trial.is_empty():
		var tpos: Vector2 = trial["pos"]
		var to_t := tpos - player.global_position
		if to_t.length() > 48.0:
			player.move_override = to_t.normalized()
			return

	var dodge := Vector2.ZERO
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate):
			continue
		var enemy := candidate as PrototypeEnemy
		if enemy == null:
			continue
		var to_player := player.global_position - enemy.global_position
		var dist := to_player.length()
		if enemy.dash_windup_timer > 0.0 or enemy.is_dashing:
			var perp := enemy.dash_direction.orthogonal()
			if perp.dot(to_player) < 0.0:
				perp = -perp
			dodge += perp * 2.7
			if dist < 85.0 and player.dash_cooldown_timer <= 0.0:
				player.try_dash(perp.normalized())
		elif dist < 118.0 and dist > 0.01:
			dodge += (to_player / dist) * ((120.0 - dist) / 120.0) * 1.85

	for pillar in get_tree().get_nodes_in_group("terrain_pillars"):
		var pnode := pillar as Node2D
		if pnode == null:
			continue
		var away := player.global_position - pnode.global_position
		if away.length_squared() < 66.0 * 66.0 and away.length_squared() > 0.01:
			dodge += away.normalized() * 1.8

	for proj in get_tree().get_nodes_in_group("enemy_projectiles"):
		if not is_instance_valid(proj):
			continue
		var orb_proj := proj as Node2D
		if orb_proj == null:
			continue
		var to_p := player.global_position - orb_proj.global_position
		if to_p.length_squared() < 135.0 * 135.0:
			var vel: Vector2 = orb_proj.get("velocity")
			var sidestep := vel.normalized().orthogonal()
			if sidestep.dot(to_p) < 0.0:
				sidestep = -sidestep
			dodge += sidestep * 2.25

	var orbit := Vector2.from_angle(sim_time * 1.15) * 0.52
	var center_pull := -player.global_position / 420.0
	var desired := dodge + orbit + center_pull
	if desired.length_squared() > 0.01:
		player.move_override = desired.normalized()
	else:
		player.move_override = Vector2.ZERO
