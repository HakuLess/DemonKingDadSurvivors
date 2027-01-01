extends Node

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const PROGRESSION_SCRIPT: Script = preload("res://scripts/progression_store.gd")

var main_node: Node2D
var player: PrototypePlayer
var banner_label: Label
var sim_time: float = 0.0

var opened_gallery: bool = false
var captured_gallery: bool = false

var started_y1: bool = false
var y1_intro_step_1: bool = false
var y1_intro_step_2: bool = false
var captured_dialogue: bool = false
var y1_intro_done: bool = false

var triggered_y1_resonance: bool = false
var captured_resonance: bool = false
var captured_combat: bool = false

var started_y5: bool = false
var y5_preboss_triggered: bool = false
var y5_preboss_done: bool = false
var y5_boss_enraged: bool = false
var captured_boss: bool = false

var y5_boss_slain: bool = false
var y5_victory_step_1: bool = false
var captured_victory: bool = false
var y5_victory_finished: bool = false


func _ready() -> void:
	seed(20270101)
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.artifacts/media"))
	main_node = MAIN_SCENE.instantiate() as Node2D
	add_child(main_node)

	var demo_store: RefCounted = PROGRESSION_SCRIPT.new(false)
	demo_store.set("essence", 14)
	demo_store.call("upgrade_talent", "hell_1_chain")
	demo_store.call("upgrade_talent", "hell_4_nebula")
	demo_store.call("upgrade_talent", "hell_5_armor")
	demo_store.call("upgrade_talent", "sword_1_shang")
	main_node.set("progression", demo_store)
	main_node.call("_show_start_screen")
	player = main_node.get("player") as PrototypePlayer

	var banner_layer := CanvasLayer.new()
	banner_layer.layer = 10
	add_child(banner_layer)
	var badge := PanelContainer.new()
	badge.position = Vector2(760, 12)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.09, 0.16, 0.92)
	style.border_color = Color(0.48, 0.78, 1.0, 0.92)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 7.0
	style.content_margin_bottom = 7.0
	badge.add_theme_stylebox_override("panel", style)
	banner_layer.add_child(badge)

	banner_label = Label.new()
	banner_label.text = "阶段 1｜10角色高清立绘（6画师原画 + 4多层SVG代码首领）"
	banner_label.add_theme_font_size_override("font_size", 14)
	banner_label.modulate = Color("bfe9ff")
	badge.add_child(banner_label)


func _process(delta: float) -> void:
	sim_time += delta

	# Phase 1: 10-Character High-Res Portrait Gallery (0.25s - 3.0s)
	if not opened_gallery and sim_time >= 0.25:
		opened_gallery = true
		main_node.call("_show_character_gallery")

	if not captured_gallery and sim_time >= 1.75:
		captured_gallery = true
		_save_shot("res://.artifacts/media/slice-05-gallery.png")

	# Phase 2: Year 1 Frameless 296x395《风色幻想》Visual-Novel Dialogue Stage (3.0s - 8.5s)
	if not started_y1 and sim_time >= 3.00:
		started_y1 = true
		banner_label.text = "阶段 2｜《风色幻想》大尺寸无框立绘剧情（白痴 / 小面包 / 剑灵）"
		main_node.call("_start_run", 1, true)
		return

	if started_y1 and not y1_intro_step_1 and sim_time >= 4.55:
		y1_intro_step_1 = true
		_complete_and_advance_dialogue()

	if started_y1 and not y1_intro_step_2 and sim_time >= 5.90:
		y1_intro_step_2 = true
		_complete_and_advance_dialogue()
		var dlg_lbl := main_node.get("dialogue_text_label") as Label
		if dlg_lbl != null:
			dlg_lbl.visible_characters = -1

	if not captured_dialogue and sim_time >= 6.95:
		captured_dialogue = true
		_save_shot("res://.artifacts/media/slice-05-dialogue.png")

	if started_y1 and not y1_intro_done and sim_time >= 8.45:
		y1_intro_done = true
		main_node.call("_skip_story_beat")
		banner_label.text = "阶段 3｜动态全身白痴（背负小面包）+ 剑气地形共鸣与切裂连斩"
		_setup_year1_combat_and_resonance()
		return

	if not y1_intro_done:
		return

	# Trigger crystal pillar resonance shockwave surrounded by enemies for clean visual capture
	if not triggered_y1_resonance and sim_time >= 10.55:
		triggered_y1_resonance = true
		var pillars := get_tree().get_nodes_in_group("terrain_pillars")
		if not pillars.is_empty():
			var p0 := pillars[0] as Node2D
			p0.set("resonance_cooldown", 0.0)
			p0.call("on_sword_hit", p0.global_position, "moon")

	if triggered_y1_resonance and not captured_resonance and sim_time >= 10.72:
		captured_resonance = true
		_save_shot("res://.artifacts/media/slice-05-resonance.png")

	if not captured_combat and sim_time >= 14.30:
		for candidate in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(candidate):
				candidate.set("hit_flash_timer", 0.0)
		captured_combat = true
		_save_shot("res://.artifacts/media/slice-05-combat.png")

	# Phase 4: Year 5 Silver-Peak Snow Mountain -> Teen Bread Spirit Ward + King's Warrior Showdown (16.4s - 25.0s)
	if not started_y5 and sim_time >= 16.40:
		started_y5 = true
		banner_label.text = "阶段 4｜第5年银卷雪山：少女器魂灵光伴随 + 王之武者决战"
		main_node.call("_start_run", 5, true)
		main_node.call("_skip_story_beat")
		main_node.set("story_mid_shown", true)
		player.apply_upgrade("chongming")
		player.apply_upgrade("chongming")
		player.apply_upgrade("jian_luoye")
		player.apply_upgrade("yue_zhi_fei")
		player.moon_gate_timer = 0.45
		main_node.set("spawn_timer", 1.8)
		return

	if started_y5 and not y5_preboss_triggered and sim_time >= 16.90:
		y5_preboss_triggered = true
		main_node.set("elapsed", 720.2)
		return

	if y5_preboss_triggered and not y5_preboss_done and sim_time >= 19.60:
		y5_preboss_done = true
		main_node.call("_skip_story_beat")
		return

	if y5_preboss_done and not y5_boss_enraged and sim_time >= 21.10:
		var boss_node := main_node.get("active_boss") as PrototypeEnemy
		if is_instance_valid(boss_node):
			y5_boss_enraged = true
			banner_label.text = "阶段 4｜首领狂暴实时战吼气泡（不暂停战斗）+ 剑冢冰碑共鸣"
			boss_node.global_position = player.global_position + Vector2(175, 24)
			boss_node.take_damage(int(boss_node.max_health * 0.54), Vector2.RIGHT * 140.0, "moon")
			boss_node.cast_cooldown_timer = 0.08

	if y5_boss_enraged and not captured_boss and sim_time >= 22.35:
		var boss_node := main_node.get("active_boss") as PrototypeEnemy
		if is_instance_valid(boss_node):
			boss_node.hit_flash_timer = 0.0
			boss_node.queue_redraw()
		captured_boss = true
		_save_shot("res://.artifacts/media/slice-05-boss.png")

	# Phase 5: Boss Defeat -> 4th Story Beat 'victory' (Teen Bread Epilogue) -> Victory Summary (25.2s - 33.0s)
	if y5_boss_enraged and not y5_boss_slain and sim_time >= 25.20:
		var boss_node := main_node.get("active_boss") as PrototypeEnemy
		if is_instance_valid(boss_node):
			y5_boss_slain = true
			banner_label.text = "阶段 5｜新增第四段「斩首收官」立绘剧情与跨年成长结算"
			boss_node.take_damage(99999, Vector2.RIGHT * 220.0, "moon")
			return

	if y5_boss_slain and not y5_victory_step_1 and sim_time >= 27.15:
		y5_victory_step_1 = true
		_complete_and_advance_dialogue()
		var dlg_lbl := main_node.get("dialogue_text_label") as Label
		if dlg_lbl != null:
			dlg_lbl.visible_characters = -1

	if y5_victory_step_1 and not captured_victory and sim_time >= 28.45:
		captured_victory = true
		_save_shot("res://.artifacts/media/slice-05-victory.png")

	if y5_victory_step_1 and not y5_victory_finished and sim_time >= 30.10:
		y5_victory_finished = true
		main_node.call("_skip_story_beat")
		return

	if not intro_finished:
		return

	# Capture redesigned enemy archetypes & distinct colliders in live combat
	if not captured_enemies and sim_time >= 10.75:
		for candidate in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(candidate):
				candidate.set("hit_flash_timer", 0.0)
				candidate.call("queue_redraw")
		captured_enemies = true
		_save_shot("res://.artifacts/media/slice-04-enemies.png")

	# Phase 5: 50% Mid-stage Story Dialogue (16.2s - 19.3s)
	if not mid_triggered and sim_time >= 16.20:
		mid_triggered = true
		banner_label.text = "阶段 5｜50%中盘剧情（坎帕校长叮嘱与暗灭低语）"
		main_node.set("elapsed", 75.2)
		return

	if mid_triggered and not mid_step_1 and sim_time >= 17.75:
		mid_step_1 = true
		_complete_and_advance_dialogue()

	if mid_triggered and not mid_finished and sim_time >= 19.20:
		mid_finished = true
		main_node.call("_skip_story_beat")
		return

	# Phase 6: Pre-Boss Story Dialogue & Stage Boss Phase 2 Enrage (20.2s - 27.4s)
	if mid_finished and not preboss_triggered and sim_time >= 20.20:
		preboss_triggered = true
		banner_label.text = "阶段 6｜首领战前对峙 + 关底首领「霜骸」降临"
		main_node.set("elapsed", 150.2)
		return

	if preboss_triggered and not preboss_step_1 and sim_time >= 21.65:
		preboss_step_1 = true
		_complete_and_advance_dialogue()

	if preboss_triggered and not preboss_finished and sim_time >= 22.90:
		preboss_finished = true
		main_node.call("_skip_story_beat")
		banner_label.text = "阶段 6｜首领二阶段狂暴弹幕与独立碰撞体"
		return

	if preboss_finished and not boss_enraged_triggered and sim_time >= 24.10:
		var boss_node := main_node.get("active_boss") as PrototypeEnemy
		if is_instance_valid(boss_node):
			boss_enraged_triggered = true
			boss_node.global_position = player.global_position + Vector2(195, 38)
			boss_node.take_damage(int(boss_node.max_health * 0.54), Vector2.ZERO, "moon")
			boss_node.cast_cooldown_timer = 0.05

	if boss_enraged_triggered and not captured_boss and sim_time >= 25.45:
		var boss_node := main_node.get("active_boss") as PrototypeEnemy
		if is_instance_valid(boss_node):
			boss_node.hit_flash_timer = 0.0
			boss_node.queue_redraw()
		captured_boss = true
		_save_shot("res://.artifacts/media/slice-04-boss.png")

	# Phase 7: Hurt Crimson Flash, Low-HP Warning, and Defeat Retreat Scene (27.4s - 32.0s)
	if preboss_finished and not hurt_demo_1 and sim_time >= 27.40:
		hurt_demo_1 = true
		banner_label.text = "阶段 7｜受击扣血反馈与战败撤离结算（可调难度）"
		player.invulnerability_timer = 0.0
		player.take_damage(maxi(player.health - 2, 1))

	if hurt_demo_1 and not defeat_triggered and sim_time >= 28.85:
		defeat_triggered = true
		player.invulnerability_timer = 0.0
		player.take_damage(99)
		return

	if defeat_triggered and not switched_easy_on_defeat and sim_time >= 30.25:
		switched_easy_on_defeat = true
		main_node.call("_on_select_difficulty_end", "story")

	if defeat_triggered and not captured_defeat and sim_time >= 31.05:
		captured_defeat = true
		_save_shot("res://.artifacts/media/slice-04-defeat.png")

	var current_state := int(main_node.get("state"))
	if current_state == 3:
		main_node.call("_choose_upgrade", "jian_lian")
	elif current_state == 1:
		_drive_player_ai()


func _complete_and_advance_dialogue() -> void:
	if int(main_node.get("state")) != 5:
		return
	var dlg_lbl := main_node.get("dialogue_text_label") as Label
	if dlg_lbl != null and dlg_lbl.visible_characters >= 0:
		dlg_lbl.visible_characters = -1
	main_node.call("_advance_story_line")


func _save_shot(res_path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(ProjectSettings.globalize_path(res_path))


func _setup_year1_combat_and_resonance() -> void:
	player.global_position = Vector2(-210, -145)
	player.apply_upgrade("chongming")
	player.apply_upgrade("chongming")
	player.apply_upgrade("jian_lian")
	player.apply_upgrade("jian_luoye")
	player.apply_upgrade("yue_zhi_fei")
	player.moon_gate_timer = 0.40
	main_node.set("spawn_timer", 1.8)

	var anchor := Vector2(-310, -195)
	var specs := [
		{"pos": anchor + Vector2(68, 22), "type": PrototypeEnemy.Archetype.ASSASSIN, "hp": 16},
		{"pos": anchor + Vector2(-58, 52), "type": PrototypeEnemy.Archetype.ASSASSIN, "hp": 16},
		{"pos": anchor + Vector2(88, -48), "type": PrototypeEnemy.Archetype.BEAST_CHARGER, "hp": 24},
		{"pos": player.global_position + Vector2(154, 34), "type": PrototypeEnemy.Archetype.BEAST_CHARGER, "hp": 24},
		{"pos": player.global_position + Vector2(138, 108), "type": PrototypeEnemy.Archetype.HEAVY_GUARD, "hp": 38},
		{"pos": player.global_position + Vector2(-118, 118), "type": PrototypeEnemy.Archetype.HEAVY_GUARD, "hp": 38},
		{"pos": player.global_position + Vector2(198, -36), "type": PrototypeEnemy.Archetype.SPELLCASTER, "hp": 20},
		{"pos": player.global_position + Vector2(182, -108), "type": PrototypeEnemy.Archetype.ELITE_WARDEN, "hp": 72},
	]
	for sp in specs:
		var e := main_node.call("_spawn_specific_enemy", int(sp["type"]), Vector2(sp["pos"])) as PrototypeEnemy
		if e != null:
			e.max_health = int(sp["hp"])
			e.health = int(sp["hp"])
			if e.archetype == PrototypeEnemy.Archetype.SPELLCASTER:
				e.cast_cooldown_timer = 0.25
			elif e.archetype == PrototypeEnemy.Archetype.BEAST_CHARGER:
				e.dash_cooldown_timer = 0.20


func _drive_player_ai() -> void:
	if not is_instance_valid(player):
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
