extends Node

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy.tscn")

var main_node: Node2D
var player: PrototypePlayer
var banner_label: Label
var sim_time: float = 0.0

var previewed_year18: bool = false
var previewed_year1: bool = false
var started: bool = false
var act2_opened: bool = false
var act3_spawned: bool = false
var upgrade_hold_timer: float = 0.0

var captured_chronicle: bool = false
var captured_storm: bool = false
var captured_cards: bool = false
var captured_mixed: bool = false


func _ready() -> void:
	seed(20261231)
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.artifacts/media"))
	main_node = MAIN_SCENE.instantiate() as Node2D
	add_child(main_node)
	player = main_node.get("player") as PrototypePlayer

	var banner_layer := CanvasLayer.new()
	banner_layer.layer = 10
	add_child(banner_layer)
	var badge := PanelContainer.new()
	badge.position = Vector2(825, 14)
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
	banner_label.text = "十八年编年选关｜第 1 年 ～ 第 18 年"
	banner_label.add_theme_font_size_override("font_size", 15)
	banner_label.modulate = Color("bfe9ff")
	badge.add_child(banner_label)


func _process(delta: float) -> void:
	sim_time += delta

	if not previewed_year18 and sim_time >= 0.95:
		previewed_year18 = true
		main_node.call("_select_year", 18)

	if not previewed_year1 and sim_time >= 1.85:
		previewed_year1 = true
		main_node.call("_select_year", 1)

	if not captured_chronicle and sim_time >= 2.20:
		captured_chronicle = true
		_save_shot("res://.artifacts/media/slice-02-chronicle.png")

	if not started and sim_time >= 2.55:
		started = true
		main_node.call("_start_run", 1)
		banner_label.text = "第1年·风雪夜｜暗灭剑芒 + 第三剑·夏岚击退"
		_spawn_act1_wave()
		return

	if not started:
		return

	var current_state := int(main_node.get("state"))
	# RunState.UPGRADING == 3
	if current_state == 3:
		banner_label.text = "横向卡牌三选一｜独立技能 Icon 与六剑习得"
		upgrade_hold_timer += delta
		if not captured_cards and upgrade_hold_timer >= 0.55:
			captured_cards = true
			_save_shot("res://.artifacts/media/slice-02-cards.png")
		if upgrade_hold_timer >= 1.75:
			upgrade_hold_timer = 0.0
			main_node.call("_choose_upgrade", "chongming")
			player.apply_upgrade("chongming")
			player.apply_upgrade("jian_shang")
			main_node.call("_update_hud")
			if not act3_spawned:
				act3_spawned = true
				_spawn_act3_mixed_battle()
		return

	if not act2_opened and sim_time >= 9.6:
		act2_opened = true
		main_node.set("level", maxi(int(main_node.get("level")), 2))
		var forced: Array[String] = ["chongming", "anmie_damage", "guardian_bread"]
		main_node.call("_open_upgrade", forced)
		return

	if act3_spawned:
		banner_label.text = "第二剑·虫鸣环绕｜多兵种弹幕 & 悬赏统领精英"

	if current_state == 1:
		_drive_player_ai()
		_check_combat_keyframes()


func _check_combat_keyframes() -> void:
	if not captured_storm and is_instance_valid(player):
		if player.storm_effect_timer > 0.16 and player.storm_effect_timer < 0.34:
			captured_storm = true
			_save_shot("res://.artifacts/media/slice-02-storm.png")

	if act3_spawned and not captured_mixed and sim_time >= 15.8:
		for candidate in get_tree().get_nodes_in_group("enemies"):
			var enemy := candidate as PrototypeEnemy
			if enemy != null and (enemy.dash_windup_timer > 0.12 or get_tree().get_nodes_in_group("enemy_projectiles").size() >= 2):
				captured_mixed = true
				_save_shot("res://.artifacts/media/slice-02-mixed.png")
				break


func _save_shot(res_path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(ProjectSettings.globalize_path(res_path))


func _spawn_act1_wave() -> void:
	main_node.set("spawn_timer", 2.2)
	var specs := [
		{"pos": Vector2(115, -24), "type": PrototypeEnemy.Archetype.ASSASSIN},
		{"pos": Vector2(102, 56), "type": PrototypeEnemy.Archetype.ASSASSIN},
		{"pos": Vector2(-110, 40), "type": PrototypeEnemy.Archetype.ASSASSIN},
		{"pos": Vector2(-132, -72), "type": PrototypeEnemy.Archetype.ASSASSIN},
		{"pos": Vector2(185, -95), "type": PrototypeEnemy.Archetype.BEAST_CHARGER},
		{"pos": Vector2(-190, 110), "type": PrototypeEnemy.Archetype.BEAST_CHARGER},
		{"pos": Vector2(55, 155), "type": PrototypeEnemy.Archetype.ASSASSIN},
	]
	for sp in specs:
		main_node.call("_spawn_specific_enemy", int(sp["type"]), player.global_position + Vector2(sp["pos"]))


func _spawn_act3_mixed_battle() -> void:
	main_node.set("elapsed", 62.0)
	main_node.get("spawned_elite_indices")[0] = true
	var elite := main_node.call("_spawn_specific_enemy", PrototypeEnemy.Archetype.ELITE_WARDEN, player.global_position + Vector2(235, -45)) as PrototypeEnemy
	if elite != null:
		elite.dash_cooldown_timer = 0.65
		elite.cast_cooldown_timer = 1.15

	var wave := [
		{"pos": Vector2(-235, -85), "type": PrototypeEnemy.Archetype.SPELLCASTER},
		{"pos": Vector2(215, 145), "type": PrototypeEnemy.Archetype.SPELLCASTER},
		{"pos": Vector2(-165, 105), "type": PrototypeEnemy.Archetype.HEAVY_GUARD},
		{"pos": Vector2(150, -155), "type": PrototypeEnemy.Archetype.HEAVY_GUARD},
		{"pos": Vector2(-210, 15), "type": PrototypeEnemy.Archetype.BEAST_CHARGER},
		{"pos": Vector2(85, 185), "type": PrototypeEnemy.Archetype.ASSASSIN},
		{"pos": Vector2(-95, -175), "type": PrototypeEnemy.Archetype.ASSASSIN},
	]
	for sp in wave:
		var e := main_node.call("_spawn_specific_enemy", int(sp["type"]), player.global_position + Vector2(sp["pos"])) as PrototypeEnemy
		if e != null and e.archetype == PrototypeEnemy.Archetype.SPELLCASTER:
			e.cast_cooldown_timer = 0.35


func _drive_player_ai() -> void:
	if not is_instance_valid(player):
		return

	var dodge := Vector2.ZERO
	var seek_orb := Vector2.ZERO
	var best_orb_dist := 320.0 * 320.0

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
			dodge += perp * 2.5
		elif dist < 96.0 and dist > 0.01:
			dodge += (to_player / dist) * ((100.0 - dist) / 100.0) * 1.65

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
			seek_orb = player.global_position.direction_to(xp_orb.global_position) * 0.75

	var orbit := Vector2.from_angle(sim_time * 1.1) * 0.45
	var center_pull := -player.global_position / 420.0
	var desired := dodge + seek_orb + orbit + center_pull
	if desired.length_squared() > 0.01:
		player.move_override = desired.normalized()
	else:
		player.move_override = Vector2.ZERO
