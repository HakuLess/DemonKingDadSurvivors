extends Node2D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy.tscn")
const ORB_SCRIPT: Script = preload("res://scripts/experience_orb.gd")

enum RunState { TITLE, PLAYING, PAUSED, UPGRADING, ENDED }

const RUN_DURATION: float = 180.0
const ORB_MAGNET_RADIUS: float = 92.0
const ORB_COLLECT_RADIUS: float = 28.0
const ORB_PULL_SPEED: float = 340.0

const UPGRADE_POOL: Array[Dictionary] = [
	{"id": "faster_attack", "name": "更快的连击", "description": "攻击间隔缩短 16%"},
	{"id": "stronger_attack", "name": "更有分量", "description": "每发攻击多造成 1 点伤害"},
	{"id": "storm_wider", "name": "夏岚·扩展剑势", "description": "剑气范围增加 24"},
	{"id": "storm_stronger", "name": "夏岚·剑意", "description": "剑气伤害增加 1"},
	{"id": "more_health", "name": "结实一点", "description": "最大生命增加 2，并恢复 2 点"},
	{"id": "faster_move", "name": "跑快些", "description": "移动速度提高 12%"},
]

var state: RunState = RunState.TITLE
var player: PrototypePlayer
var elapsed: float = 0.0
var spawn_timer: float = 0.0
var experience: int = 0
var experience_to_next: int = 5
var level: int = 1
var defeated_count: int = 0
var defeat_effects: Array[Dictionary] = []

var hud_layer: CanvasLayer
var time_label: Label
var health_label: Label
var level_label: Label
var score_label: Label
var storm_label: Label
var overlay: ColorRect
var overlay_card: VBoxContainer


func _ready() -> void:
	randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	player = PLAYER_SCENE.instantiate() as PrototypePlayer
	add_child(player)
	player.health_changed.connect(_on_health_changed)
	_update_hud()
	_show_start_screen()
	queue_redraw()


func _process(delta: float) -> void:
	_update_defeat_effects(delta)
	if state != RunState.PLAYING:
		return
	elapsed += delta
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		_spawn_enemy()
		var pressure := clampf(elapsed / RUN_DURATION, 0.0, 1.0)
		spawn_timer = maxf(0.38, 1.8 - pressure * 1.05)
	_collect_experience(delta)
	_update_hud()
	if elapsed >= RUN_DURATION:
		_end_run(true)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if state == RunState.PLAYING:
			_pause_run()
		elif state == RunState.PAUSED:
			_resume_run()


func _draw() -> void:
	draw_rect(Rect2(Vector2(-1000, -700), Vector2(2000, 1400)), Color("202535"), true)
	for x in range(-960, 961, 80):
		draw_line(Vector2(x, -700), Vector2(x, 700), Color("2a3040"), 1.0)
	for y in range(-640, 641, 80):
		draw_line(Vector2(-1000, y), Vector2(1000, y), Color("2a3040"), 1.0)
	draw_rect(Rect2(Vector2(-940, -640), Vector2(1880, 1280)), Color("65718b"), false, 3.0)

	for fx in defeat_effects:
		var pos: Vector2 = fx["pos"]
		var progress: float = 1.0 - float(fx["timer"]) / float(fx["duration"])
		var radius := lerpf(8.0, 26.0, progress)
		var alpha := (1.0 - progress) * 0.78
		draw_arc(pos, radius, 0.0, TAU, 24, Color(1.0, 0.86, 0.64, alpha), 2.2, true)


func _build_ui() -> void:
	hud_layer = CanvasLayer.new()
	add_child(hud_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	hud_layer.add_child(root)

	var top_bar := PanelContainer.new()
	top_bar.position = Vector2(18, 18)
	top_bar.custom_minimum_size = Vector2(680, 48)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.08, 0.1, 0.15, 0.88)
	panel_style.border_color = Color(0.36, 0.43, 0.56, 0.85)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(8)
	panel_style.content_margin_left = 16.0
	panel_style.content_margin_right = 16.0
	panel_style.content_margin_top = 8.0
	panel_style.content_margin_bottom = 8.0
	top_bar.add_theme_stylebox_override("panel", panel_style)
	root.add_child(top_bar)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	top_bar.add_child(row)
	time_label = _make_label("时间 03:00")
	health_label = _make_label("生命 8/8")
	level_label = _make_label("等级 1")
	score_label = _make_label("击退 0")
	storm_label = _make_label("夏岚 就绪")
	row.add_child(time_label)
	row.add_child(health_label)
	row.add_child(level_label)
	row.add_child(score_label)
	row.add_child(storm_label)

	overlay = ColorRect.new()
	overlay.color = Color(0.04, 0.05, 0.08, 0.76)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(490, 0)
	var card_style := panel_style.duplicate() as StyleBoxFlat
	card_style.bg_color = Color(0.1, 0.12, 0.18, 0.96)
	card_style.content_margin_left = 24.0
	card_style.content_margin_right = 24.0
	card_style.content_margin_top = 20.0
	card_style.content_margin_bottom = 20.0
	card.add_theme_stylebox_override("panel", card_style)
	center.add_child(card)
	overlay_card = VBoxContainer.new()
	overlay_card.add_theme_constant_override("separation", 14)
	card.add_child(overlay_card)


func _make_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 17)
	return label


func _show_start_screen() -> void:
	_show_overlay("白痴：基础 DEMO", "WASD 或方向键移动。投射物会自动攻击最近的敌人；夏岚自动斩击近身敌群。\n收集经验并选择强化。橙色敌人冲锋前会显示方向预警，注意走位。撑过三分钟即可获胜。", [{"label": "开始", "action": _start_run}])


func _start_run() -> void:
	_get_tree_unpause()
	_clear_run_objects()
	state = RunState.PLAYING
	elapsed = 0.0
	spawn_timer = 0.6
	experience = 0
	experience_to_next = 5
	level = 1
	defeated_count = 0
	player.reset_for_run()
	player.controls_enabled = true
	overlay.visible = false
	_update_hud()


func _pause_run() -> void:
	state = RunState.PAUSED
	get_tree().paused = true
	_show_overlay("暂停", "休息一下。", [{"label": "继续", "action": _resume_run}, {"label": "重新开始", "action": _start_run}])


func _resume_run() -> void:
	_get_tree_unpause()
	state = RunState.PLAYING
	overlay.visible = false


func _end_run(won: bool) -> void:
	state = RunState.ENDED
	player.controls_enabled = false
	get_tree().paused = true
	var heading := "挺住了！" if won else "再接再厉"
	var detail := "你撑过了三分钟，击退 %d 个敌人。" % defeated_count if won else "你击退了 %d 个敌人。" % defeated_count
	_show_overlay(heading, detail, [{"label": "再来一局", "action": _start_run}])


func _open_upgrade() -> void:
	state = RunState.UPGRADING
	get_tree().paused = true
	var choices := UPGRADE_POOL.duplicate()
	choices.shuffle()
	var actions: Array[Dictionary] = []
	for choice in choices.slice(0, 3):
		var callback := Callable(self, "_choose_upgrade").bind(String(choice["id"]))
		actions.append({"label": "%s｜%s" % [choice["name"], choice["description"]], "action": callback})
	_show_overlay("升级！选一项强化", "等级 %d" % level, actions)


func _choose_upgrade(upgrade_id: String) -> void:
	player.apply_upgrade(upgrade_id)
	_get_tree_unpause()
	state = RunState.PLAYING
	overlay.visible = false
	_update_hud()


func _show_overlay(heading: String, detail: String, actions: Array[Dictionary]) -> void:
	overlay.visible = true
	for child in overlay_card.get_children():
		child.free()
	var title := _make_label(heading)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	overlay_card.add_child(title)
	var description := _make_label(detail)
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	overlay_card.add_child(description)
	for action_info in actions:
		var button := Button.new()
		button.text = String(action_info["label"])
		button.custom_minimum_size = Vector2(0, 44)
		var callback: Callable = action_info["action"]
		button.pressed.connect(callback)
		overlay_card.add_child(button)


func _spawn_enemy() -> void:
	if get_tree().get_nodes_in_group("enemies").size() >= 38:
		return
	var enemy := ENEMY_SCENE.instantiate() as PrototypeEnemy
	add_child(enemy)
	var angle := randf_range(0.0, TAU)
	var distance := randf_range(520.0, 680.0)
	var spawn_position := player.global_position + Vector2.from_angle(angle) * distance
	enemy.global_position = Vector2(clampf(spawn_position.x, -910.0, 910.0), clampf(spawn_position.y, -610.0, 610.0))
	var pressure := clampf(elapsed / RUN_DURATION, 0.0, 1.0)
	var health := 1 + int(elapsed > 95.0 and randf() < 0.35)
	var pattern := PrototypeEnemy.MovementPattern.CHASER
	if elapsed >= 35.0 and randf() < 0.24:
		pattern = PrototypeEnemy.MovementPattern.CHARGER
	enemy.configure(player, randf_range(63.0, 81.0) + pressure * 18.0, health, pattern)
	enemy.defeated.connect(_on_enemy_defeated)


func _on_enemy_defeated(world_position: Vector2, value: int) -> void:
	defeated_count += 1
	var orb := ORB_SCRIPT.new() as PrototypeExperienceOrb
	orb.amount = value
	orb.global_position = world_position
	add_child(orb)
	defeat_effects.append({"pos": world_position, "timer": 0.26, "duration": 0.26})
	queue_redraw()
	_update_hud()


func _update_defeat_effects(delta: float) -> void:
	if defeat_effects.is_empty():
		return
	var remaining: Array[Dictionary] = []
	for fx in defeat_effects:
		var next_time := float(fx["timer"]) - delta
		if next_time > 0.0:
			fx["timer"] = next_time
			remaining.append(fx)
	defeat_effects = remaining
	queue_redraw()


func _collect_experience(delta: float) -> void:
	var magnet_sq := ORB_MAGNET_RADIUS * ORB_MAGNET_RADIUS
	var collect_sq := ORB_COLLECT_RADIUS * ORB_COLLECT_RADIUS
	for candidate in get_tree().get_nodes_in_group("experience_orbs"):
		if not is_instance_valid(candidate):
			continue
		var orb := candidate as PrototypeExperienceOrb
		if orb == null:
			continue
		var dist_sq := orb.global_position.distance_squared_to(player.global_position)
		if dist_sq <= collect_sq:
			orb.queue_free()
			experience += orb.amount
			if experience >= experience_to_next:
				experience -= experience_to_next
				level += 1
				experience_to_next += 2
				_open_upgrade()
				return
		elif dist_sq <= magnet_sq:
			orb.global_position = orb.global_position.move_toward(player.global_position, ORB_PULL_SPEED * delta)


func _on_health_changed(_current: int, _maximum: int) -> void:
	_update_hud()
	if player.health <= 0 and state == RunState.PLAYING:
		_end_run(false)


func _update_hud() -> void:
	if not is_instance_valid(player) or not is_instance_valid(time_label):
		return
	var remaining := maxi(ceili(RUN_DURATION - elapsed), 0)
	time_label.text = "时间 %02d:%02d" % [int(remaining / 60), remaining % 60]
	health_label.text = "生命 %d/%d" % [player.health, player.max_health]
	health_label.modulate = Color("ff8e96") if player.health <= 3 else Color.WHITE
	level_label.text = "等级 %d（%d/%d）" % [level, experience, experience_to_next]
	score_label.text = "击退 %d" % defeated_count
	if player.storm_skill_timer <= 0.0:
		storm_label.text = "夏岚 就绪"
		storm_label.modulate = Color("8de3ff")
	else:
		storm_label.text = "夏岚 %.1f秒" % player.storm_skill_timer
		storm_label.modulate = Color("ffd584")


func _clear_run_objects() -> void:
	defeat_effects.clear()
	for group_name in ["enemies", "experience_orbs", "projectiles"]:
		for node in get_tree().get_nodes_in_group(group_name):
			node.queue_free()


func _get_tree_unpause() -> void:
	get_tree().paused = false
