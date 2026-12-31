extends Node

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const PROGRESSION_SCRIPT: Script = preload("res://scripts/progression_store.gd")

var main_node: Node2D
var player: PrototypePlayer
var banner_label: Label
var sim_time: float = 0.0

var opened_talents: bool = false
var upgraded_talents: bool = false
var returned_chronicle: bool = false
var previewed_year5: bool = false
var selected_year1: bool = false
var started: bool = false
var cards_opened: bool = false
var boss_phase_started: bool = false
var upgrade_hold_timer: float = 0.0

var captured_talents: bool = false
var captured_chronicle: bool = false
var captured_cards: bool = false
var captured_boss: bool = false


func _ready() -> void:
	seed(20261231)
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.artifacts/media"))
	main_node = MAIN_SCENE.instantiate() as Node2D
	add_child(main_node)

	# Use isolated in-memory ProgressionStore for clean deterministic showcase recording
	var demo_store: RefCounted = PROGRESSION_SCRIPT.new(false)
	demo_store.set("essence", 8)
	main_node.set("progression", demo_store)
	main_node.call("_show_start_screen")
	player = main_node.get("player") as PrototypePlayer

	var banner_layer := CanvasLayer.new()
	banner_layer.layer = 10
	add_child(banner_layer)
	var badge := PanelContainer.new()
	badge.position = Vector2(820, 14)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.10, 0.17, 0.90)
	style.border_color = Color(0.46, 0.76, 0.98, 0.88)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	badge.add_theme_stylebox_override("panel", style)
	banner_layer.add_child(badge)

	banner_label = Label.new()
	banner_label.text = "阶段 1｜局外双途天赋（六剑 × 暗灭六狱）"
	banner_label.add_theme_font_size_override("font_size", 15)
	banner_label.modulate = Color("bfe9ff")
	badge.add_child(banner_label)


func _process(delta: float) -> void:
	sim_time += delta

	# Phase 1: Dual-Track Meta-Talent Hall
	if not opened_talents and sim_time >= 0.35:
		opened_talents = true
		main_node.call("_show_talent_screen")

	if opened_talents and not upgraded_talents and sim_time >= 1.05:
		upgraded_talents = true
		main_node.call("_on_buy_talent", "sword_might")
		main_node.call("_on_buy_talent", "hell_1_arm")
		main_node.call("_on_buy_talent", "hell_4_nebula")
		main_node.call("_on_buy_talent", "hell_5_armor")

	if not captured_talents and sim_time >= 1.65:
		captured_talents = true
		_save_shot("res://.artifacts/media/slice-03-talents.png")

	# Phase 2: 1-18 Year Chronicle with Graduated Durations & Boss Info
	if not returned_chronicle and sim_time >= 2.20:
		returned_chronicle = true
		banner_label.text = "阶段 2｜逐年阶梯时长与特色地形选关"
		main_node.call("_show_start_screen")

	if not previewed_year5 and sim_time >= 2.85:
		previewed_year5 = true
		main_node.call("_select_year", 5)

	if not selected_year1 and sim_time >= 3.50:
		selected_year1 = true
		main_node.call("_select_year", 1)

	if not captured_chronicle and sim_time >= 3.85:
		captured_chronicle = true
		_save_shot("res://.artifacts/media/slice-03-chronicle.png")

	# Phase 3: Enter Year 1 Battlefield with Ice Pillars & Frost Zones
	if not started and sim_time >= 4.20:
		started = true
		main_node.call("_start_run", 1)
		banner_label.text = "阶段 3｜寒冰晶柱地形 + 星云右眼 & 魔奴实战"
		_spawn_initial_battle()
		return

	if not started:
		return

	var current_state := int(main_node.get("state"))
	# RunState.UPGRADING == 3
	if current_state == 3:
		banner_label.text = "阶段 4｜横向选卡（补全六剑：恋 / 落叶 / 月之扉）"
		upgrade_hold_timer += delta
		if not captured_cards and upgrade_hold_timer >= 0.55:
			captured_cards = true
			_save_shot("res://.artifacts/media/slice-03-cards.png")
		if upgrade_hold_timer >= 1.75:
			upgrade_hold_timer = 0.0
			main_node.call("_choose_upgrade", "jian_lian")
			player.apply_upgrade("chongming")
			player.apply_upgrade("chongming")
			player.apply_upgrade("jian_luoye")
			player.apply_upgrade("yue_zhi_fei")
			player.moon_gate_timer = 0.45
			player.luoye_timer = 0.25
			main_node.call("_update_hud")
		return

	if not cards_opened and sim_time >= 10.6:
		cards_opened = true
		main_node.set("level", maxi(int(main_node.get("level")), 2))
		var forced: Array[String] = ["jian_lian", "jian_luoye", "yue_zhi_fei"]
		main_node.call("_open_upgrade", forced)
		return

	if cards_opened and not boss_phase_started and sim_time >= 17.2:
		boss_phase_started = true
		banner_label.text = "阶段 5｜关底首领决战：冰封追猎统领·霜骸"
		main_node.set("elapsed", 150.2)
		player.moon_gate_timer = 0.4
		return

	if current_state == 1:
		_drive_player_ai()
		if boss_phase_started and not captured_boss and sim_time >= 20.6:
			var boss_node := main_node.get("active_boss") as Node2D
			if is_instance_valid(boss_node) and get_tree().get_nodes_in_group("enemy_projectiles").size() >= 3:
				captured_boss = true
				_save_shot("res://.artifacts/media/slice-03-boss.png")


func _save_shot(res_path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(ProjectSettings.globalize_path(res_path))


func _spawn_initial_battle() -> void:
	main_node.set("spawn_timer", 1.8)
	var specs := [
		{"pos": Vector2(120, -30), "type": PrototypeEnemy.Archetype.ASSASSIN},
		{"pos": Vector2(105, 58), "type": PrototypeEnemy.Archetype.ASSASSIN},
		{"pos": Vector2(-118, 44), "type": PrototypeEnemy.Archetype.ASSASSIN},
		{"pos": Vector2(195, -95), "type": PrototypeEnemy.Archetype.BEAST_CHARGER},
		{"pos": Vector2(-215, -75), "type": PrototypeEnemy.Archetype.SPELLCASTER},
		{"pos": Vector2(215, 130), "type": PrototypeEnemy.Archetype.SPELLCASTER},
		{"pos": Vector2(-155, 125), "type": PrototypeEnemy.Archetype.HEAVY_GUARD},
	]
	for sp in specs:
		var e := main_node.call("_spawn_specific_enemy", int(sp["type"]), player.global_position + Vector2(sp["pos"])) as PrototypeEnemy
		if e != null and e.archetype == PrototypeEnemy.Archetype.SPELLCASTER:
			e.cast_cooldown_timer = 0.35


func _drive_player_ai() -> void:
	if not is_instance_valid(player):
		return

	var dodge := Vector2.ZERO
	var seek_orb := Vector2.ZERO
	var best_orb_dist := 300.0 * 300.0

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
			dodge += perp * 2.6
		elif dist < 105.0 and dist > 0.01:
			dodge += (to_player / dist) * ((108.0 - dist) / 108.0) * 1.7

	for pillar in get_tree().get_nodes_in_group("terrain_pillars"):
		var pnode := pillar as Node2D
		if pnode == null:
			continue
		var away := player.global_position - pnode.global_position
		if away.length_squared() < 64.0 * 64.0 and away.length_squared() > 0.01:
			dodge += away.normalized() * 1.8

	for proj in get_tree().get_nodes_in_group("enemy_projectiles"):
		if not is_instance_valid(proj):
			continue
		var orb_proj := proj as Node2D
		if orb_proj == null:
			continue
		var to_p := player.global_position - orb_proj.global_position
		if to_p.length_squared() < 130.0 * 130.0:
			var vel: Vector2 = orb_proj.get("velocity")
			var sidestep := vel.normalized().orthogonal()
			if sidestep.dot(to_p) < 0.0:
				sidestep = -sidestep
			dodge += sidestep * 2.2

	for candidate in get_tree().get_nodes_in_group("experience_orbs"):
		if not is_instance_valid(candidate):
			continue
		var xp_orb := candidate as Node2D
		if xp_orb == null:
			continue
		var d2 := player.global_position.distance_squared_to(xp_orb.global_position)
		if d2 < best_orb_dist:
			best_orb_dist = d2
			seek_orb = player.global_position.direction_to(xp_orb.global_position) * 0.7

	var orbit := Vector2.from_angle(sim_time * 1.05) * 0.48
	var center_pull := -player.global_position / 400.0
	var desired := dodge + seek_orb + orbit + center_pull
	if desired.length_squared() > 0.01:
		player.move_override = desired.normalized()
	else:
		player.move_override = Vector2.ZERO
