extends Node

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const PROGRESSION_SCRIPT: Script = preload("res://scripts/progression_store.gd")

var main_node: Node2D
var player: PrototypePlayer
var banner_label: Label
var sim_time: float = 0.0

var opened_gallery: bool = false
var returned_title: bool = false
var selected_hard: bool = false
var started_run: bool = false
var intro_step_1: bool = false
var intro_step_2: bool = false
var intro_finished: bool = false
var mid_triggered: bool = false
var mid_step_1: bool = false
var mid_finished: bool = false
var preboss_triggered: bool = false
var preboss_step_1: bool = false
var preboss_finished: bool = false
var boss_enraged_triggered: bool = false
var hurt_demo_1: bool = false
var defeat_triggered: bool = false
var switched_easy_on_defeat: bool = false

var captured_gallery: bool = false
var captured_difficulty: bool = false
var captured_dialogue: bool = false
var captured_enemies: bool = false
var captured_boss: bool = false
var captured_defeat: bool = false


func _ready() -> void:
	seed(20261231)
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.artifacts/media"))
	main_node = MAIN_SCENE.instantiate() as Node2D
	add_child(main_node)

	var demo_store: RefCounted = PROGRESSION_SCRIPT.new(false)
	demo_store.set("essence", 9)
	demo_store.call("upgrade_talent", "hell_4_nebula")
	demo_store.call("upgrade_talent", "hell_5_armor")
	main_node.set("progression", demo_store)
	main_node.call("_show_start_screen")
	player = main_node.get("player") as PrototypePlayer

	var banner_layer := CanvasLayer.new()
	banner_layer.layer = 10
	add_child(banner_layer)
	var badge := PanelContainer.new()
	badge.position = Vector2(800, 12)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.10, 0.17, 0.92)
	style.border_color = Color(0.46, 0.76, 0.98, 0.90)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 7.0
	style.content_margin_bottom = 7.0
	badge.add_theme_stylebox_override("panel", style)
	banner_layer.add_child(badge)

	banner_label = Label.new()
	banner_label.text = "阶段 1｜《魔王奶爸》10位角色立绘档案"
	banner_label.add_theme_font_size_override("font_size", 15)
	banner_label.modulate = Color("bfe9ff")
	badge.add_child(banner_label)


func _process(delta: float) -> void:
	sim_time += delta

	# Phase 1: Character Portrait Gallery (0.3s - 2.6s)
	if not opened_gallery and sim_time >= 0.30:
		opened_gallery = true
		main_node.call("_show_character_gallery")

	if not captured_gallery and sim_time >= 1.65:
		captured_gallery = true
		_save_shot("res://.artifacts/media/slice-04-gallery.png")

	# Phase 2: 4-Tier Difficulty Selection on Title Chronicle (2.6s - 4.9s)
	if not returned_title and sim_time >= 2.60:
		returned_title = true
		banner_label.text = "阶段 2｜4档可调节难度 + 编年选关"
		main_node.call("_show_start_screen")

	if not selected_hard and sim_time >= 3.45:
		selected_hard = true
		main_node.call("_on_select_difficulty_title", "hard")

	if not captured_difficulty and sim_time >= 4.35:
		captured_difficulty = true
		_save_shot("res://.artifacts/media/slice-04-difficulty.png")

	# Phase 3: Start Year 1 -> Intro Visual-Novel Dialogue with Portraits (4.9s - 9.4s)
	if not started_run and sim_time >= 4.90:
		started_run = true
		banner_label.text = "阶段 3｜开场剧情演出（左右双立绘 + 打字机台词）"
		main_node.call("_start_run", 1, true)
		return

	if started_run and not intro_step_1 and sim_time >= 6.40:
		intro_step_1 = true
		_complete_and_advance_dialogue()

	if started_run and not intro_step_2 and sim_time >= 7.70:
		intro_step_2 = true
		_complete_and_advance_dialogue()
		# Force complete typewriter on line 3 (Hallelujah blood-eye spirit) shortly after
		var dlg_lbl := main_node.get("dialogue_text_label") as Label
		if dlg_lbl != null:
			dlg_lbl.visible_characters = -1

	if not captured_dialogue and sim_time >= 8.35:
		captured_dialogue = true
		_save_shot("res://.artifacts/media/slice-04-dialogue.png")

	if started_run and not intro_finished and sim_time >= 9.30:
		intro_finished = true
		main_node.call("_skip_story_beat")
		banner_label.text = "阶段 4｜重绘5类敌群与差异化碰撞体实战"
		_setup_showcase_combat()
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


func _setup_showcase_combat() -> void:
	player.apply_upgrade("chongming")
	player.apply_upgrade("chongming")
	player.apply_upgrade("jian_lian")
	player.apply_upgrade("jian_luoye")
	player.apply_upgrade("yue_zhi_fei")
	player.moon_gate_timer = 0.7
	main_node.set("spawn_timer", 2.1)

	var specs := [
		{"pos": Vector2(118, -32), "type": PrototypeEnemy.Archetype.ASSASSIN, "hp": 14},
		{"pos": Vector2(-126, 48), "type": PrototypeEnemy.Archetype.ASSASSIN, "hp": 14},
		{"pos": Vector2(182, -102), "type": PrototypeEnemy.Archetype.BEAST_CHARGER, "hp": 22},
		{"pos": Vector2(-188, -90), "type": PrototypeEnemy.Archetype.BEAST_CHARGER, "hp": 22},
		{"pos": Vector2(142, 108), "type": PrototypeEnemy.Archetype.HEAVY_GUARD, "hp": 36},
		{"pos": Vector2(-146, 118), "type": PrototypeEnemy.Archetype.HEAVY_GUARD, "hp": 36},
		{"pos": Vector2(218, 28), "type": PrototypeEnemy.Archetype.SPELLCASTER, "hp": 18},
		{"pos": Vector2(-205, -14), "type": PrototypeEnemy.Archetype.ELITE_WARDEN, "hp": 65},
	]
	for sp in specs:
		var e := main_node.call("_spawn_specific_enemy", int(sp["type"]), player.global_position + Vector2(sp["pos"])) as PrototypeEnemy
		if e != null:
			e.max_health = int(sp["hp"])
			e.health = int(sp["hp"])
			if e.archetype == PrototypeEnemy.Archetype.SPELLCASTER:
				e.cast_cooldown_timer = 0.25
			elif e.archetype == PrototypeEnemy.Archetype.BEAST_CHARGER:
				e.dash_cooldown_timer = 0.15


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

	var orbit := Vector2.from_angle(sim_time * 1.05) * 0.46
	var center_pull := -player.global_position / 400.0
	var desired := dodge + orbit + center_pull
	if desired.length_squared() > 0.01:
		player.move_override = desired.normalized()
	else:
		player.move_override = Vector2.ZERO
