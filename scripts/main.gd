extends Node2D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy.tscn")
const ORB_SCRIPT: Script = preload("res://scripts/experience_orb.gd")
const SKILL_ICON_SCRIPT: Script = preload("res://scripts/skill_icon.gd")
const STAGE_CATALOG_SCRIPT: Script = preload("res://scripts/stage_catalog.gd")

enum RunState { TITLE, PLAYING, PAUSED, UPGRADING, ENDED }

const RUN_DURATION: float = 180.0
const ORB_MAGNET_RADIUS: float = 102.0
const ORB_COLLECT_RADIUS: float = 28.0
const ORB_PULL_SPEED: float = 365.0

const UPGRADE_POOL: Array[Dictionary] = [
	{
		"id": "anmie_damage",
		"category": "魔剑·暗灭",
		"name": "暗灭·魔瞳醒觉",
		"description": "血瞳剑芒每击伤害 +1，剑气更凌厉",
		"accent": Color("ef3e5b"),
	},
	{
		"id": "jian_shang",
		"category": "六剑·第一剑",
		"name": "第一剑·殇",
		"description": "出剑间隔缩短 17%，奇数级剑芒穿透 +1",
		"accent": Color("b8e7ff"),
	},
	{
		"id": "chongming",
		"category": "六剑·第二剑",
		"name": "第二剑·虫鸣",
		"description": "召唤/增加环绕周身交错切割的幻影细剑",
		"accent": Color("4ce8c8"),
	},
	{
		"id": "storm_wider",
		"category": "六剑·第三剑",
		"name": "夏岚·怒涛扩势",
		"description": "夏岚暴风范围 +26，冷却小幅缩短",
		"accent": Color("58bfff"),
	},
	{
		"id": "storm_stronger",
		"category": "六剑·第三剑",
		"name": "夏岚·狂澜剑意",
		"description": "夏岚单次暴风斩击伤害 +2",
		"accent": Color("7ed4ff"),
	},
	{
		"id": "guardian_bread",
		"category": "奶爸·守护",
		"name": "守护小面包",
		"description": "最大生命 +3，并立即恢复 3 点生命",
		"accent": Color("f4a6b8"),
	},
	{
		"id": "snow_step",
		"category": "身法·踏雪",
		"name": "踏雪无痕",
		"description": "移动速度提升 13%，更易规避冲锋与弹幕",
		"accent": Color("82e6f5"),
	},
]

var state: RunState = RunState.TITLE
var player: PrototypePlayer
var player_camera: Camera2D
var selected_year: int = 1
var current_stage: Dictionary = {}

var elapsed: float = 0.0
var spawn_timer: float = 0.0
var experience: int = 0
var experience_to_next: int = 5
var level: int = 1
var defeated_count: int = 0
var spawned_elite_indices: Dictionary = {}
var current_upgrade_choices: Array[String] = []

var camera_shake: float = 0.0
var defeat_effects: Array[Dictionary] = []
var spark_particles: Array[Dictionary] = []
var floating_texts: Array[Dictionary] = []
var weather_particles: Array[Dictionary] = []

var hud_layer: CanvasLayer
var stage_label: Label
var time_label: Label
var health_label: Label
var level_label: Label
var score_label: Label
var storm_label: Label
var overlay: ColorRect
var overlay_panel: PanelContainer
var overlay_card: VBoxContainer


func _ready() -> void:
	randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	current_stage = STAGE_CATALOG_SCRIPT.get_year_config(selected_year)
	_init_weather_particles()
	_build_ui()
	player = PLAYER_SCENE.instantiate() as PrototypePlayer
	add_child(player)
	player_camera = player.get_node_or_null("Camera2D") as Camera2D
	player.health_changed.connect(_on_health_changed)
	player.storm_triggered.connect(_on_storm_triggered)
	_update_hud()
	_show_start_screen()
	queue_redraw()


func _process(delta: float) -> void:
	_update_visual_effects(delta)
	if state != RunState.PLAYING:
		return
	elapsed += delta
	spawn_timer -= delta
	_check_scheduled_elites()
	if spawn_timer <= 0.0:
		_spawn_enemy()
		var pressure := clampf(elapsed / RUN_DURATION, 0.0, 1.0)
		var rate_scale := float(current_stage.get("spawn_rate_scale", 1.0))
		spawn_timer = maxf(0.32, (1.72 - pressure * 1.06) / rate_scale)
	_collect_experience(delta)
	_update_hud()
	if elapsed >= RUN_DURATION:
		_end_run(true)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var key_event := event as InputEventKey
	if key_event.keycode == KEY_ESCAPE:
		if state == RunState.PLAYING:
			_pause_run()
		elif state == RunState.PAUSED:
			_resume_run()
	elif state == RunState.UPGRADING:
		if key_event.keycode == KEY_1 and current_upgrade_choices.size() >= 1:
			_choose_upgrade(current_upgrade_choices[0])
		elif key_event.keycode == KEY_2 and current_upgrade_choices.size() >= 2:
			_choose_upgrade(current_upgrade_choices[1])
		elif key_event.keycode == KEY_3 and current_upgrade_choices.size() >= 3:
			_choose_upgrade(current_upgrade_choices[2])


func _draw() -> void:
	var bg_col: Color = current_stage.get("bg_color", Color("161e2e"))
	var grid_col: Color = current_stage.get("grid_color", Color("222d42"))
	var border_col: Color = current_stage.get("border_color", Color("6c8eb8"))

	draw_rect(Rect2(Vector2(-1040, -740), Vector2(2080, 1480)), bg_col, true)
	for x in range(-960, 961, 80):
		draw_line(Vector2(x, -700), Vector2(x, 700), grid_col, 1.0)
	for y in range(-640, 641, 80):
		draw_line(Vector2(-1000, y), Vector2(1000, y), grid_col, 1.0)
	draw_rect(Rect2(Vector2(-940, -640), Vector2(1880, 1280)), border_col, false, 3.5)

	# Atmospheric weather (Year 1 snow / Year 2 sand / Year 18 embers)
	var weather_kind := String(current_stage.get("weather", "snow"))
	for wp in weather_particles:
		var wpos: Vector2 = wp["pos"]
		var wsize := float(wp["size"])
		if weather_kind == "sand":
			draw_line(wpos, wpos + Vector2(12.0, 2.5), Color(0.92, 0.76, 0.52, 0.22), wsize * 0.7)
		elif weather_kind == "ember":
			draw_circle(wpos, wsize, Color(1.0, 0.38, 0.46, 0.34))
		else:
			draw_circle(wpos, wsize, Color(0.84, 0.93, 1.0, 0.28))

	# Defeat shockwave rings
	for fx in defeat_effects:
		var pos: Vector2 = fx["pos"]
		var progress: float = 1.0 - float(fx["timer"]) / float(fx["duration"])
		var max_r := float(fx.get("max_radius", 28.0))
		var radius := lerpf(8.0, max_r, progress)
		var col: Color = fx.get("color", Color("ffdba4"))
		draw_arc(pos, radius, 0.0, TAU, 28, Color(col.r, col.g, col.b, (1.0 - progress) * 0.82), 2.4, true)

	# Hit sparks
	for sp in spark_particles:
		var spos: Vector2 = sp["pos"]
		var svel: Vector2 = sp["vel"]
		var salpha := clampf(float(sp["timer"]) / float(sp["duration"]), 0.0, 1.0)
		var scol: Color = sp["color"]
		draw_line(spos, spos - svel.normalized() * 7.5, Color(scol.r, scol.g, scol.b, salpha), 2.2)

	# Floating damage numbers & elite banners
	var font := ThemeDB.fallback_font
	if font != null:
		for ft in floating_texts:
			var fpos: Vector2 = ft["pos"]
			var falpha := clampf(float(ft["timer"]) / float(ft["duration"]), 0.0, 1.0)
			var fcol: Color = ft["color"]
			var fsize := int(ft["size"])
			var text := String(ft["text"])
			draw_string_outline(font, fpos, text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize, 3, Color(0.04, 0.05, 0.09, falpha * 0.92))
			draw_string(font, fpos, text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize, Color(fcol.r, fcol.g, fcol.b, falpha))


func _build_ui() -> void:
	hud_layer = CanvasLayer.new()
	add_child(hud_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	hud_layer.add_child(root)

	var top_bar := PanelContainer.new()
	top_bar.position = Vector2(16, 14)
	top_bar.custom_minimum_size = Vector2(780, 46)
	top_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.09, 0.14, 0.90), Color(0.36, 0.46, 0.62, 0.85), 14))
	root.add_child(top_bar)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	top_bar.add_child(row)
	stage_label = _make_label("第1年·冰寒序曲", 16)
	time_label = _make_label("时间 03:00", 16)
	health_label = _make_label("生命 10/10", 16)
	level_label = _make_label("等级 1", 16)
	score_label = _make_label("击退 0", 16)
	storm_label = _make_label("夏岚 就绪", 16)
	row.add_child(stage_label)
	row.add_child(time_label)
	row.add_child(health_label)
	row.add_child(level_label)
	row.add_child(score_label)
	row.add_child(storm_label)

	overlay = ColorRect.new()
	overlay.color = Color(0.03, 0.04, 0.08, 0.80)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	overlay_panel = PanelContainer.new()
	overlay_panel.custom_minimum_size = Vector2(820, 0)
	overlay_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.11, 0.17, 0.97), Color(0.42, 0.54, 0.74, 0.9), 24))
	center.add_child(overlay_panel)

	overlay_card = VBoxContainer.new()
	overlay_card.add_theme_constant_override("separation", 14)
	overlay_panel.add_child(overlay_card)


func _make_panel_style(bg: Color, border: Color, pad: int) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	st.content_margin_left = float(pad)
	st.content_margin_right = float(pad)
	st.content_margin_top = float(maxi(pad - 4, 8))
	st.content_margin_bottom = float(maxi(pad - 4, 8))
	return st


func _make_label(text: String, font_size: int = 17) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _clear_overlay() -> void:
	overlay.visible = true
	for child in overlay_card.get_children():
		child.free()


func _show_start_screen() -> void:
	state = RunState.TITLE
	current_stage = STAGE_CATALOG_SCRIPT.get_year_config(selected_year)
	_clear_overlay()
	overlay_panel.custom_minimum_size = Vector2(860, 0)

	var title := _make_label("魔王奶爸 · 十八年编年", 28)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.modulate = Color("eef6ff")
	overlay_card.add_child(title)

	var sub := _make_label("主角：白痴（背负小面包 · 执血瞳魔剑「暗灭」）｜WASD 移动，六剑自动迎敌", 15)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate = Color("9fb8d8")
	overlay_card.add_child(sub)

	# 1 to 18 Years Chronicle Grid (6 x 3)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	overlay_card.add_child(grid)

	for cfg in STAGE_CATALOG_SCRIPT.get_years():
		var y := int(cfg["year"])
		var playable := bool(cfg["playable"])
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(128, 40)
		var mark := "★" if playable else "·待定"
		btn.text = "第 %d 年 %s" % [y, mark]
		if y == selected_year:
			btn.modulate = Color("8ce8ff") if playable else Color("ffd48a")
		elif not playable:
			btn.modulate = Color(0.62, 0.66, 0.76, 0.75)
		btn.pressed.connect(Callable(self, "_select_year").bind(y))
		grid.add_child(btn)

	# Selected Year detail box
	var detail_box := PanelContainer.new()
	var accent: Color = current_stage.get("accent_color", Color("82d4ff"))
	detail_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.08, 0.13, 0.94), accent, 16))
	overlay_card.add_child(detail_box)

	var detail_col := VBoxContainer.new()
	detail_col.add_theme_constant_override("separation", 6)
	detail_box.add_child(detail_col)

	var stage_heading := _make_label("%s  [%s]" % [current_stage["title"], current_stage["status_tag"]], 20)
	stage_heading.modulate = accent
	detail_col.add_child(stage_heading)

	var stage_desc := _make_label(String(current_stage["summary"]), 14)
	stage_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stage_desc.modulate = Color("d4e2f4")
	detail_col.add_child(stage_desc)

	var start_btn := Button.new()
	start_btn.custom_minimum_size = Vector2(0, 46)
	if bool(current_stage["playable"]):
		start_btn.text = "踏入战场｜开始「%s」" % String(current_stage["title"])
		start_btn.pressed.connect(Callable(self, "_start_run").bind(selected_year))
	else:
		start_btn.text = "该年份原著事件与首领设定待确认（请先选择第 1 / 2 / 18 年）"
		start_btn.disabled = true
	overlay_card.add_child(start_btn)
	queue_redraw()


func _select_year(year_num: int) -> void:
	selected_year = clampi(year_num, 1, 18)
	_show_start_screen()


func _start_run(year_num: int = -1) -> void:
	if year_num >= 1:
		selected_year = year_num
	var candidate_stage: Dictionary = STAGE_CATALOG_SCRIPT.get_year_config(selected_year)
	if not bool(candidate_stage["playable"]):
		selected_year = 1
		candidate_stage = STAGE_CATALOG_SCRIPT.get_year_config(1)
	current_stage = candidate_stage

	_get_tree_unpause()
	_clear_run_objects()
	state = RunState.PLAYING
	elapsed = 0.0
	spawn_timer = 0.55
	experience = 0
	experience_to_next = 5
	level = 1
	defeated_count = 0
	camera_shake = 0.0
	spawned_elite_indices.clear()
	current_upgrade_choices.clear()
	player.reset_for_run()
	player.controls_enabled = true
	overlay.visible = false
	_update_hud()
	queue_redraw()


func _pause_run() -> void:
	state = RunState.PAUSED
	get_tree().paused = true
	overlay_panel.custom_minimum_size = Vector2(460, 0)
	_show_simple_overlay(
		"暂停｜%s" % String(current_stage.get("title", "第 1 年")),
		"带着小面包稍作休整。",
		[
			{"label": "继续战斗", "action": _resume_run},
			{"label": "重新开始本年", "action": Callable(self, "_start_run").bind(selected_year)},
			{"label": "返回十八年编年选关", "action": _return_to_title},
		]
	)


func _return_to_title() -> void:
	_get_tree_unpause()
	_clear_run_objects()
	player.controls_enabled = false
	player.reset_for_run()
	_show_start_screen()


func _resume_run() -> void:
	_get_tree_unpause()
	state = RunState.PLAYING
	overlay.visible = false


func _end_run(won: bool) -> void:
	state = RunState.ENDED
	player.controls_enabled = false
	get_tree().paused = true
	overlay_panel.custom_minimum_size = Vector2(480, 0)
	var heading := "护住了小面包！" if won else "倒在了风雪途中"
	var stage_name := String(current_stage.get("title", "第 1 年"))
	var detail := "你在「%s」撑过三分钟，击退 %d 名追敌。" % [stage_name, defeated_count] if won else "你在「%s」击退了 %d 名追敌。" % [stage_name, defeated_count]
	_show_simple_overlay(
		heading,
		detail,
		[
			{"label": "再战本年", "action": Callable(self, "_start_run").bind(selected_year)},
			{"label": "返回十八年编年", "action": _return_to_title},
		]
	)


func _open_upgrade(forced_ids: Array[String] = []) -> void:
	state = RunState.UPGRADING
	get_tree().paused = true
	_clear_overlay()
	overlay_panel.custom_minimum_size = Vector2(850, 0)

	var heading := _make_label("剑意突破！选择一项强化（等级 %d）" % level, 25)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.modulate = Color("f4f8ff")
	overlay_card.add_child(heading)

	var hint := _make_label("横向选择技能卡牌｜支持鼠标点击或按数字键 [1] [2] [3]", 14)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate = Color("9ab0cc")
	overlay_card.add_child(hint)

	# Horizontal 3-card row (Vampire Survivors style)
	var cards_row := HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 18)
	overlay_card.add_child(cards_row)

	var picks: Array[Dictionary] = []
	if not forced_ids.is_empty():
		for fid in forced_ids:
			for entry in UPGRADE_POOL:
				if String(entry["id"]) == fid:
					picks.append(entry)
					break
	else:
		var pool := UPGRADE_POOL.duplicate()
		pool.shuffle()
		picks = pool.slice(0, 3)

	current_upgrade_choices.clear()

	for idx in range(picks.size()):
		var choice: Dictionary = picks[idx]
		var up_id := String(choice["id"])
		current_upgrade_choices.append(up_id)
		cards_row.add_child(_build_upgrade_card(choice, idx + 1))


func _build_upgrade_card(choice: Dictionary, slot_num: int) -> PanelContainer:
	var up_id := String(choice["id"])
	var accent: Color = choice["accent"]
	var cur_lv := player.get_skill_level(up_id)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(252, 304)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.08, 0.13, 0.98), accent, 16))

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)

	# Top category & level badge row
	var top_meta := HBoxContainer.new()
	col.add_child(top_meta)
	var cat_label := _make_label(String(choice["category"]), 13)
	cat_label.modulate = accent
	cat_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_meta.add_child(cat_label)

	var lv_text := "新习得!" if cur_lv == 0 else ("Lv.%d → Lv.%d" % [cur_lv, cur_lv + 1])
	var lv_label := _make_label(lv_text, 13)
	lv_label.modulate = Color("ffe082") if cur_lv == 0 else Color("9be7ff")
	top_meta.add_child(lv_label)

	# Centered bespoke vector SkillIcon
	var icon_holder := CenterContainer.new()
	icon_holder.custom_minimum_size = Vector2(0, 78)
	col.add_child(icon_holder)
	var icon := SKILL_ICON_SCRIPT.new() as Control
	icon.call("configure", up_id, accent)
	icon_holder.add_child(icon)

	# Skill title
	var name_label := _make_label(String(choice["name"]), 20)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.modulate = Color("f6f9ff")
	col.add_child(name_label)

	# Effect description
	var desc_label := _make_label(String(choice["description"]), 14)
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.custom_minimum_size = Vector2(0, 52)
	desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_label.modulate = Color("c5d4e8")
	col.add_child(desc_label)

	# Action button
	var btn := Button.new()
	btn.text = "[%d] 选择强化" % slot_num
	btn.custom_minimum_size = Vector2(0, 40)
	btn.pressed.connect(Callable(self, "_choose_upgrade").bind(up_id))
	col.add_child(btn)

	return card


func _choose_upgrade(upgrade_id: String) -> void:
	player.apply_upgrade(upgrade_id)
	current_upgrade_choices.clear()
	_get_tree_unpause()
	state = RunState.PLAYING
	overlay.visible = false
	_update_hud()


func _show_simple_overlay(heading: String, detail: String, actions: Array[Dictionary]) -> void:
	_clear_overlay()
	var title := _make_label(heading, 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_card.add_child(title)
	var description := _make_label(detail, 16)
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


func _check_scheduled_elites() -> void:
	var elite_times: Array = current_stage.get("elite_times", [60.0, 125.0])
	for idx in range(elite_times.size()):
		if spawned_elite_indices.has(idx):
			continue
		if elapsed >= float(elite_times[idx]):
			spawned_elite_indices[idx] = true
			_spawn_specific_enemy(PrototypeEnemy.Archetype.ELITE_WARDEN)


func _spawn_enemy() -> void:
	if get_tree().get_nodes_in_group("enemies").size() >= 42:
		return
	var enemy_type := _pick_enemy_archetype()
	_spawn_specific_enemy(enemy_type)


func _pick_enemy_archetype() -> int:
	var charger_t := float(current_stage.get("charger_unlock_time", 22.0))
	var caster_t := float(current_stage.get("caster_unlock_time", 34.0))
	var heavy_t := float(current_stage.get("heavy_unlock_time", 48.0))
	var roll := randf()
	if elapsed >= heavy_t and roll < 0.17:
		return PrototypeEnemy.Archetype.HEAVY_GUARD
	if elapsed >= caster_t and roll < 0.35:
		return PrototypeEnemy.Archetype.SPELLCASTER
	if elapsed >= charger_t and roll < 0.58:
		return PrototypeEnemy.Archetype.BEAST_CHARGER
	return PrototypeEnemy.Archetype.ASSASSIN


func _spawn_specific_enemy(enemy_type: int, custom_pos: Vector2 = Vector2.INF) -> PrototypeEnemy:
	var enemy := ENEMY_SCENE.instantiate() as PrototypeEnemy
	add_child(enemy)
	if custom_pos != Vector2.INF:
		enemy.global_position = custom_pos
	else:
		var angle := randf_range(0.0, TAU)
		var distance := randf_range(500.0, 660.0)
		var spawn_position := player.global_position + Vector2.from_angle(angle) * distance
		enemy.global_position = Vector2(clampf(spawn_position.x, -905.0, 905.0), clampf(spawn_position.y, -605.0, 605.0))

	var pressure := clampf(elapsed / RUN_DURATION, 0.0, 1.0)
	var hp_scale := float(current_stage.get("enemy_hp_scale", 1.0))
	var spd_scale := float(current_stage.get("enemy_speed_scale", 1.0))

	var base_hp := 3
	var base_spd := randf_range(76.0, 92.0)
	match enemy_type:
		PrototypeEnemy.Archetype.BEAST_CHARGER:
			base_hp = 5
			base_spd = randf_range(74.0, 86.0)
		PrototypeEnemy.Archetype.SPELLCASTER:
			base_hp = 4
			base_spd = randf_range(62.0, 72.0)
		PrototypeEnemy.Archetype.HEAVY_GUARD:
			base_hp = 11
			base_spd = randf_range(50.0, 58.0)
		PrototypeEnemy.Archetype.ELITE_WARDEN:
			base_hp = 34
			base_spd = 66.0
			floating_texts.append({
				"pos": enemy.global_position + Vector2(0, -34),
				"vel": Vector2(0, -24),
				"text": "⚠ 悬赏统领来袭！",
				"color": Color("ffd46b"),
				"size": 20,
				"timer": 1.35,
				"duration": 1.35,
			})

	var final_hp := maxi(int(round(float(base_hp) * hp_scale * (1.0 + pressure * 0.35))), 1)
	var final_spd := (base_spd + pressure * 16.0) * spd_scale
	enemy.configure(player, final_spd, final_hp, enemy_type)
	enemy.damaged.connect(_on_enemy_damaged)
	enemy.defeated.connect(_on_enemy_defeated)
	return enemy


func _on_enemy_damaged(world_position: Vector2, amount: int, source_tag: String, killed: bool) -> void:
	var num_col := Color("ffdce4")
	var spark_col := Color("ff4d6a")
	var font_sz := 17
	match source_tag:
		"storm":
			num_col = Color("8ceeff")
			spark_col = Color("6bd8ff")
			font_sz = 20
		"chongming":
			num_col = Color("96ffe8")
			spark_col = Color("52f2d0")
			font_sz = 16

	floating_texts.append({
		"pos": world_position + Vector2(randf_range(-10.0, 10.0), -16.0),
		"vel": Vector2(randf_range(-18.0, 18.0), -46.0),
		"text": "-%d" % amount,
		"color": num_col,
		"size": font_sz,
		"timer": 0.48,
		"duration": 0.48,
	})

	var spark_count := 6 if killed else 4
	for _i in range(spark_count):
		var a := randf_range(0.0, TAU)
		spark_particles.append({
			"pos": world_position,
			"vel": Vector2.from_angle(a) * randf_range(95.0, 210.0),
			"color": spark_col,
			"timer": 0.20,
			"duration": 0.20,
		})

	if killed:
		add_camera_shake(1.8)
	queue_redraw()


func _on_storm_triggered(_origin: Vector2, _radius: float, hit_count: int) -> void:
	add_camera_shake(minf(3.8 + float(hit_count) * 0.6, 7.5))


func _on_enemy_defeated(world_position: Vector2, value: int, is_elite: bool = false) -> void:
	defeated_count += 1
	var orb := ORB_SCRIPT.new() as PrototypeExperienceOrb
	orb.amount = value
	orb.global_position = world_position
	add_child(orb)
	defeat_effects.append({
		"pos": world_position,
		"timer": 0.34 if is_elite else 0.26,
		"duration": 0.34 if is_elite else 0.26,
		"max_radius": 52.0 if is_elite else 28.0,
		"color": Color("ffd36b") if is_elite else Color("ffdba4"),
	})
	if is_elite:
		add_camera_shake(7.5)
	queue_redraw()
	_update_hud()


func add_camera_shake(amount: float) -> void:
	camera_shake = minf(camera_shake + amount, 11.0)


func _init_weather_particles() -> void:
	weather_particles.clear()
	for _i in range(64):
		weather_particles.append({
			"pos": Vector2(randf_range(-960.0, 960.0), randf_range(-650.0, 650.0)),
			"size": randf_range(1.4, 3.0),
			"speed": randf_range(36.0, 78.0),
		})


func _update_visual_effects(delta: float) -> void:
	# Weather drift
	var weather_kind := String(current_stage.get("weather", "snow"))
	for wp in weather_particles:
		var p: Vector2 = wp["pos"]
		var spd := float(wp["speed"])
		if weather_kind == "sand":
			p += Vector2(spd * 2.4, spd * 0.35) * delta
		elif weather_kind == "ember":
			p += Vector2(sin(elapsed + p.y * 0.02) * 18.0, -spd * 0.85) * delta
		else:
			p += Vector2(-spd * 0.45, spd * 0.95) * delta
		if p.x > 960.0:
			p.x = -960.0
		elif p.x < -960.0:
			p.x = 960.0
		if p.y > 650.0:
			p.y = -650.0
		elif p.y < -650.0:
			p.y = 650.0
		wp["pos"] = p

	# Camera shake decay
	if player_camera != null:
		if camera_shake > 0.05 and state == RunState.PLAYING:
			player_camera.offset = Vector2(randf_range(-camera_shake, camera_shake), randf_range(-camera_shake, camera_shake))
			camera_shake = move_toward(camera_shake, 0.0, 26.0 * delta)
		else:
			player_camera.offset = Vector2.ZERO
			camera_shake = 0.0

	if not defeat_effects.is_empty():
		var next_fx: Array[Dictionary] = []
		for fx in defeat_effects:
			var t := float(fx["timer"]) - delta
			if t > 0.0:
				fx["timer"] = t
				next_fx.append(fx)
		defeat_effects = next_fx

	if not spark_particles.is_empty():
		var next_sp: Array[Dictionary] = []
		for sp in spark_particles:
			var t := float(sp["timer"]) - delta
			if t > 0.0:
				sp["timer"] = t
				sp["pos"] = Vector2(sp["pos"]) + Vector2(sp["vel"]) * delta
				next_sp.append(sp)
		spark_particles = next_sp

	if not floating_texts.is_empty():
		var next_ft: Array[Dictionary] = []
		for ft in floating_texts:
			var t := float(ft["timer"]) - delta
			if t > 0.0:
				ft["timer"] = t
				ft["pos"] = Vector2(ft["pos"]) + Vector2(ft["vel"]) * delta
				next_ft.append(ft)
		floating_texts = next_ft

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


func _on_health_changed(current: int, maximum: int) -> void:
	if current < maximum and state == RunState.PLAYING:
		add_camera_shake(6.8)
	_update_hud()
	if player.health <= 0 and state == RunState.PLAYING:
		_end_run(false)


func _update_hud() -> void:
	if not is_instance_valid(player) or not is_instance_valid(time_label):
		return
	stage_label.text = String(current_stage.get("title", "第 1 年"))
	stage_label.modulate = current_stage.get("accent_color", Color("82d4ff"))
	var remaining := maxi(ceili(RUN_DURATION - elapsed), 0)
	time_label.text = "时间 %02d:%02d" % [int(remaining / 60), remaining % 60]
	health_label.text = "生命 %d/%d" % [player.health, player.max_health]
	health_label.modulate = Color("ff8e96") if player.health <= 3 else Color.WHITE
	level_label.text = "等级 %d（%d/%d）" % [level, experience, experience_to_next]
	score_label.text = "击退 %d" % defeated_count
	var cm_tag := "｜虫鸣 %d剑" % player.chongming_blade_count if player.chongming_blade_count > 0 else ""
	if player.storm_skill_timer <= 0.0:
		storm_label.text = "夏岚 就绪%s" % cm_tag
		storm_label.modulate = Color("8de3ff")
	else:
		storm_label.text = "夏岚 %.1f秒%s" % [player.storm_skill_timer, cm_tag]
		storm_label.modulate = Color("ffd584")


func _clear_run_objects() -> void:
	defeat_effects.clear()
	spark_particles.clear()
	floating_texts.clear()
	for group_name in ["enemies", "experience_orbs", "projectiles", "enemy_projectiles"]:
		for node in get_tree().get_nodes_in_group(group_name):
			node.remove_from_group(group_name)
			node.queue_free()


func _get_tree_unpause() -> void:
	get_tree().paused = false
