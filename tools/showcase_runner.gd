extends Node

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy.tscn")

var main_node: Node2D
var player: PrototypePlayer
var banner_label: Label
var sim_time: float = 0.0
var started: bool = false
var wave1_spawned: bool = false
var upgrade_picked_timer: float = 0.0
var act3_triggered: bool = false

var captured_storm: bool = false
var captured_upgrade: bool = false
var captured_charger: bool = false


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
	badge.position = Vector2(835, 18)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.11, 0.18, 0.88)
	style.border_color = Color(0.45, 0.75, 0.96, 0.85)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	badge.add_theme_stylebox_override("panel", style)
	banner_layer.add_child(badge)

	banner_label = Label.new()
	banner_label.text = "实机验收演示｜开始界面"
	banner_label.add_theme_font_size_override("font_size", 16)
	banner_label.modulate = Color("bfe9ff")
	badge.add_child(banner_label)


func _process(delta: float) -> void:
	sim_time += delta

	if not started and sim_time >= 1.25:
		started = true
		main_node.call("_start_run")
		banner_label.text = "阶段 1｜自动投射物 + 夏岚近身群斩"
		_spawn_pack_around_player()
		return

	if not started:
		return

	var current_state := int(main_node.get("state"))
	# RunState.UPGRADING == 3
	if current_state == 3:
		banner_label.text = "阶段 2｜经验升级三选一（强化夏岚范围）"
		upgrade_picked_timer += delta
		if not captured_upgrade and upgrade_picked_timer >= 0.45:
			captured_upgrade = true
			_save_shot("res://.artifacts/media/slice-01-upgrade.png")
		if upgrade_picked_timer >= 1.45:
			upgrade_picked_timer = 0.0
			main_node.call("_choose_upgrade", "storm_wider")
			if not act3_triggered:
				act3_triggered = true
				_enter_charger_showcase()
			else:
				banner_label.text = "阶段 3｜35秒后橙色冲锋敌预警与走位反击"
		return

	if act3_triggered:
		banner_label.text = "阶段 3｜35秒后橙色冲锋敌预警与走位反击"

	if not act3_triggered and sim_time >= 9.2:
		main_node.set("level", int(main_node.get("level")) + 1)
		main_node.call("_open_upgrade")
		return

	if current_state == 1:
		_drive_player_ai()
		_check_keyframe_captures()


func _check_keyframe_captures() -> void:
	if not captured_storm and is_instance_valid(player):
		if player.storm_effect_timer > 0.14 and player.storm_effect_timer < 0.28:
			captured_storm = true
			_save_shot("res://.artifacts/media/slice-01-storm.png")

	if act3_triggered and not captured_charger:
		for candidate in get_tree().get_nodes_in_group("enemies"):
			var enemy := candidate as PrototypeEnemy
			if enemy != null and enemy.movement_pattern == PrototypeEnemy.MovementPattern.CHARGER:
				if enemy.dash_windup_timer > 0.12 and enemy.dash_windup_timer < 0.32:
					captured_charger = true
					_save_shot("res://.artifacts/media/slice-01-charger.png")
					break


func _save_shot(res_path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(ProjectSettings.globalize_path(res_path))


func _spawn_pack_around_player() -> void:
	if wave1_spawned:
		return
	wave1_spawned = true
	var offsets := [
		Vector2(118, -28),
		Vector2(105, 58),
		Vector2(-112, 42),
		Vector2(-135, -75),
		Vector2(45, 145),
		Vector2(-55, -155),
		Vector2(210, 95),
	]
	for pos in offsets:
		var enemy := ENEMY_SCENE.instantiate() as PrototypeEnemy
		main_node.add_child(enemy)
		enemy.global_position = player.global_position + pos
		enemy.configure(player, 82.0, 1, PrototypeEnemy.MovementPattern.CHASER)
		enemy.defeated.connect(Callable(main_node, "_on_enemy_defeated"))


func _enter_charger_showcase() -> void:
	banner_label.text = "阶段 3｜35秒后橙色冲锋敌预警与走位反击"
	main_node.set("elapsed", 42.0)
	var charger_configs := [
		{"offset": Vector2(240, -65), "cd": 0.25},
		{"offset": Vector2(-230, 90), "cd": 0.85},
		{"offset": Vector2(175, 200), "cd": 1.35},
	]
	for cfg in charger_configs:
		var charger := ENEMY_SCENE.instantiate() as PrototypeEnemy
		main_node.add_child(charger)
		charger.global_position = player.global_position + Vector2(cfg["offset"])
		charger.configure(player, 84.0, 2, PrototypeEnemy.MovementPattern.CHARGER)
		charger.dash_cooldown_timer = float(cfg["cd"])
		charger.defeated.connect(Callable(main_node, "_on_enemy_defeated"))

	for extra_offset in [Vector2(-150, -125), Vector2(140, 125), Vector2(-95, 165)]:
		var chaser := ENEMY_SCENE.instantiate() as PrototypeEnemy
		main_node.add_child(chaser)
		chaser.global_position = player.global_position + extra_offset
		chaser.configure(player, 78.0, 1, PrototypeEnemy.MovementPattern.CHASER)
		chaser.defeated.connect(Callable(main_node, "_on_enemy_defeated"))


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
			dodge += perp * 2.4
		elif dist < 88.0 and dist > 0.01:
			dodge += (to_player / dist) * ((92.0 - dist) / 92.0) * 1.5

	for candidate in get_tree().get_nodes_in_group("experience_orbs"):
		if not is_instance_valid(candidate):
			continue
		var orb := candidate as Node2D
		if orb == null:
			continue
		var d2 := player.global_position.distance_squared_to(orb.global_position)
		if d2 < best_orb_dist:
			best_orb_dist = d2
			seek_orb = player.global_position.direction_to(orb.global_position) * 0.85

	var orbit := Vector2.from_angle(sim_time * 1.15) * 0.45
	var center_pull := -player.global_position / 450.0
	var desired := dodge + seek_orb + orbit + center_pull
	if desired.length_squared() > 0.01:
		player.move_override = desired.normalized()
	else:
		player.move_override = Vector2.ZERO
