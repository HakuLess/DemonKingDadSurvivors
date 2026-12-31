extends Node2D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy.tscn")
const ORB_SCRIPT: Script = preload("res://scripts/experience_orb.gd")
const SKILL_ICON_SCRIPT: Script = preload("res://scripts/skill_icon.gd")
const STAGE_CATALOG_SCRIPT: Script = preload("res://scripts/stage_catalog.gd")
const PROGRESSION_SCRIPT: Script = preload("res://scripts/progression_store.gd")
const TERRAIN_PILLAR_SCRIPT: Script = preload("res://scripts/terrain_pillar.gd")

enum RunState { TITLE, PLAYING, PAUSED, UPGRADING, ENDED }

const ORB_MAGNET_RADIUS: float = 102.0
const ORB_COLLECT_RADIUS: float = 28.0
const ORB_PULL_SPEED: float = 375.0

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
		"description": "出剑间隔缩短 17%，奇级剑芒穿透 +1",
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
		"id": "jian_lian",
		"category": "六剑·第四剑",
		"name": "第四剑·恋",
		"description": "张开绯紫剑丝网缠绕敌群，持续减速并绞杀",
		"accent": Color("f472d0"),
	},
	{
		"id": "jian_luoye",
		"category": "六剑·第五剑",
		"name": "第五剑·落叶",
		"description": "飘叶切风斩碎附近敌方弹幕，并追斩强敌",
		"accent": Color("b6f478"),
	},
	{
		"id": "yue_zhi_fei",
		"category": "六剑·第六剑",
		"name": "第六剑·月之扉",
		"description": "周期性斩出巨型银白满月剑弧横扫整列追兵",
		"accent": Color("d6ecff"),
	},
	{
		"id": "hell_nebula",
		"category": "暗灭·第四狱",
		"name": "第四狱·星云右眼",
		"description": "右眼绽放红星云，烙下厄运易伤与死亡爆破",
		"accent": Color("df58ff"),
	},
	{
		"id": "hell_minion",
		"category": "暗灭·第五狱",
		"name": "第五狱·黑铠魔奴",
		"description": "黑铠减免重击，召唤暗影魔奴自动追猎撕咬",
		"accent": Color("9b6bff"),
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
		"description": "移动速度提升 13%，更易规避地形与弹幕",
		"accent": Color("82e6f5"),
	},
]

var state: RunState = RunState.TITLE
var progression: RefCounted
var player: PrototypePlayer
var player_camera: Camera2D
var selected_year: int = 1
var current_stage: Dictionary = {}
var stage_duration: float = 150.0

var elapsed: float = 0.0
var spawn_timer: float = 0.0
var experience: int = 0
var experience_to_next: int = 5
var level: int = 1
var defeated_count: int = 0
var boss_spawned: bool = false
var active_boss: Node2D = null
var spawned_elite_indices: Dictionary = {}
var current_upgrade_choices: Array[String] = []
var terrain_zones: Array[Dictionary] = []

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

var boss_bar_panel: PanelContainer
var boss_name_label: Label
var boss_hp_bar: ProgressBar

var overlay: ColorRect
var overlay_panel: PanelContainer
var overlay_card: VBoxContainer


func _ready() -> void:
	randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	progression = PROGRESSION_SCRIPT.new(true)
	current_stage = STAGE_CATALOG_SCRIPT.get_year_config(selected_year)
	stage_duration = float(current_stage.get("duration", 150.0))
	_init_weather_particles()
	_build_ui()
	player = PLAYER_SCENE.instantiate() as PrototypePlayer
	add_child(player)
	player_camera = player.get_node_or_null("Camera2D") as Camera2D
	player.health_changed.connect(_on_health_changed)
	player.storm_triggered.connect(_on_storm_triggered)
	player.leaf_intercepted_orb.connect(_on_leaf_intercepted_orb)
	_update_hud()
	_show_start_screen()
	queue_redraw()


func _process(delta: float) -> void:
	_update_visual_effects(delta)
	if state != RunState.PLAYING:
		return
	elapsed += delta
	_process_terrain_zones(delta)
	_check_scheduled_elites()

	if not boss_spawned and elapsed >= stage_duration:
		_spawn_stage_boss()

	spawn_timer -= delta
	if spawn_timer <= 0.0:
		_spawn_enemy()
		var pressure := clampf(elapsed / maxf(stage_duration, 60.0), 0.0, 1.0)
		var rate_scale := float(current_stage.get("spawn_rate_scale", 1.0))
		if boss_spawned:
			rate_scale *= 0.45 # Keep focus on the Stage Boss
		spawn_timer = maxf(0.32, (1.72 - pressure * 1.06) / maxf(rate_scale, 0.2))

	_collect_experience(delta)
	_update_hud()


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
	var bg_col: Color = current_stage.get("bg_color", Color("151e2e"))
	var grid_col: Color = current_stage.get("grid_color", Color("212d42"))
	var border_col: Color = current_stage.get("border_color", Color("6c8eb8"))

	draw_rect(Rect2(Vector2(-1040, -740), Vector2(2080, 1480)), bg_col, true)
	for x in range(-960, 961, 80):
		draw_line(Vector2(x, -700), Vector2(x, 700), grid_col, 1.0)
	for y in range(-640, 641, 80):
		draw_line(Vector2(-1000, y), Vector2(1000, y), grid_col, 1.0)

	# Draw Stage Terrain Tactical Ground Zones
	for tz in terrain_zones:
		var zpos: Vector2 = tz["pos"]
		var zr := float(tz["radius"])
		var zkind := String(tz["kind"])
		if zkind == "frost":
			draw_circle(zpos, zr, Color(0.46, 0.80, 1.0, 0.14))
			draw_arc(zpos, zr, 0.0, TAU, 40, Color(0.68, 0.90, 1.0, 0.35), 2.0, true)
		elif zkind == "quicksand":
			draw_circle(zpos, zr, Color(0.84, 0.62, 0.32, 0.16))
			draw_arc(zpos, zr * 0.68, elapsed * 1.6, elapsed * 1.6 + 4.2, 24, Color(0.95, 0.76, 0.44, 0.36), 2.2, true)
			draw_arc(zpos, zr, -elapsed * 1.2, -elapsed * 1.2 + 4.8, 28, Color(0.95, 0.76, 0.44, 0.32), 1.8, true)
		elif zkind == "curse_rift":
			var pulse_p := clampf(1.0 - float(tz["timer"]) / 3.2, 0.0, 1.0)
			draw_circle(zpos, zr, Color(0.66, 0.20, 0.82, 0.14))
			draw_circle(zpos, zr * pulse_p, Color(0.88, 0.28, 0.68, 0.22))
			draw_arc(zpos, zr, 0.0, TAU, 36, Color(0.88, 0.38, 0.96, 0.48), 2.2, true)

	draw_rect(Rect2(Vector2(-940, -640), Vector2(1880, 1280)), border_col, false, 3.5)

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

	for fx in defeat_effects:
		var pos: Vector2 = fx["pos"]
		var progress: float = 1.0 - float(fx["timer"]) / float(fx["duration"])
		var max_r := float(fx.get("max_radius", 28.0))
		var radius := lerpf(8.0, max_r, progress)
		var col: Color = fx.get("color", Color("ffdba4"))
		draw_arc(pos, radius, 0.0, TAU, 28, Color(col.r, col.g, col.b, (1.0 - progress) * 0.82), 2.4, true)

	for sp in spark_particles:
		var spos: Vector2 = sp["pos"]
		var svel: Vector2 = sp["vel"]
		var salpha := clampf(float(sp["timer"]) / float(sp["duration"]), 0.0, 1.0)
		var scol: Color = sp["color"]
		draw_line(spos, spos - svel.normalized() * 7.5, Color(scol.r, scol.g, scol.b, salpha), 2.2)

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
	top_bar.custom_minimum_size = Vector2(790, 44)
	top_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.09, 0.14, 0.90), Color(0.36, 0.46, 0.62, 0.85), 14))
	root.add_child(top_bar)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	top_bar.add_child(row)
	stage_label = _make_label("第1年·冰封序曲", 15)
	time_label = _make_label("时间 02:30", 15)
	health_label = _make_label("生命 10/10", 15)
	level_label = _make_label("等级 1", 15)
	score_label = _make_label("击退 0", 15)
	storm_label = _make_label("夏岚 就绪", 15)
	row.add_child(stage_label)
	row.add_child(time_label)
	row.add_child(health_label)
	row.add_child(level_label)
	row.add_child(score_label)
	row.add_child(storm_label)

	# Stage Boss Top-Center Health Bar
	boss_bar_panel = PanelContainer.new()
	boss_bar_panel.position = Vector2(360, 68)
	boss_bar_panel.custom_minimum_size = Vector2(560, 54)
	boss_bar_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.11, 0.06, 0.12, 0.94), Color("ff5c7c"), 12))
	boss_bar_panel.visible = false
	root.add_child(boss_bar_panel)

	var boss_col := VBoxContainer.new()
	boss_col.add_theme_constant_override("separation", 4)
	boss_bar_panel.add_child(boss_col)
	boss_name_label = _make_label("⚔ 关底首领", 16)
	boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name_label.modulate = Color("ffd88a")
	boss_col.add_child(boss_name_label)

	boss_hp_bar = ProgressBar.new()
	boss_hp_bar.custom_minimum_size = Vector2(0, 14)
	boss_hp_bar.show_percentage = false
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.16, 0.10, 0.18, 0.95)
	bar_bg.set_corner_radius_all(4)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color("ff3d68")
	bar_fill.set_corner_radius_all(4)
	boss_hp_bar.add_theme_stylebox_override("background", bar_bg)
	boss_hp_bar.add_theme_stylebox_override("fill", bar_fill)
	boss_col.add_child(boss_hp_bar)

	overlay = ColorRect.new()
	overlay.color = Color(0.03, 0.04, 0.08, 0.82)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	overlay_panel = PanelContainer.new()
	overlay_panel.custom_minimum_size = Vector2(880, 0)
	overlay_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.10, 0.16, 0.97), Color(0.42, 0.54, 0.74, 0.9), 20))
	center.add_child(overlay_panel)

	overlay_card = VBoxContainer.new()
	overlay_card.add_theme_constant_override("separation", 12)
	overlay_panel.add_child(overlay_card)


func _make_panel_style(bg: Color, border: Color, pad: int) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	st.content_margin_left = float(pad)
	st.content_margin_right = float(pad)
	st.content_margin_top = float(maxi(pad - 4, 7))
	st.content_margin_bottom = float(maxi(pad - 4, 7))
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
	boss_bar_panel.visible = false
	current_stage = STAGE_CATALOG_SCRIPT.get_year_config(selected_year)
	_clear_overlay()
	overlay_panel.custom_minimum_size = Vector2(900, 0)

	# Header bar with Meta-Progression Essence & Talent Screen switch
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 14)
	overlay_card.add_child(top_row)

	var title := _make_label("魔王奶爸 · 十八年编年战役", 26)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.modulate = Color("eef6ff")
	top_row.add_child(title)

	var essence_val := int(progression.get("essence"))
	var essence_lbl := _make_label("✦ 魔血记忆晶核：%d" % essence_val, 16)
	essence_lbl.modulate = Color("ffd875")
	top_row.add_child(essence_lbl)

	var talent_btn := Button.new()
	talent_btn.text = "⚔ 双途天赋殿堂（六剑 × 暗灭六狱）"
	talent_btn.custom_minimum_size = Vector2(260, 38)
	talent_btn.pressed.connect(_show_talent_screen)
	top_row.add_child(talent_btn)

	var sub := _make_label("独立年份关卡 + 阶梯时长 + 特色地形掩体 + 关底首领决战｜局外双途天赋跨年永久保留", 14)
	sub.modulate = Color("9ab4d4")
	overlay_card.add_child(sub)

	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 7)
	overlay_card.add_child(grid)

	var years_list: Array = STAGE_CATALOG_SCRIPT.get_years()
	for cfg_var in years_list:
		var cfg: Dictionary = cfg_var
		var y := int(cfg["year"])
		var playable := bool(cfg["playable"])
		var cleared := bool(progression.call("is_year_cleared", y))
		var dur_str := String(STAGE_CATALOG_SCRIPT.format_duration(float(cfg["duration"])))
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(136, 42)
		var badge := "✓" if cleared else ("★" if playable else "待定")
		btn.text = "第%d年 %s (%s)" % [y, badge, dur_str]
		if y == selected_year:
			btn.modulate = Color("8ce8ff") if playable else Color("ffd48a")
		elif not playable:
			btn.modulate = Color(0.60, 0.65, 0.75, 0.72)
		btn.pressed.connect(Callable(self, "_select_year").bind(y))
		grid.add_child(btn)

	var accent: Color = current_stage.get("accent_color", Color("82d4ff"))
	var detail_box := PanelContainer.new()
	detail_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.07, 0.12, 0.95), accent, 14))
	overlay_card.add_child(detail_box)

	var detail_col := VBoxContainer.new()
	detail_col.add_theme_constant_override("separation", 5)
	detail_box.add_child(detail_col)

	var boss_dict: Dictionary = current_stage.get("boss", {})
	var boss_name := String(boss_dict.get("name", "待定"))
	var stage_heading := _make_label("%s  [%s]  ｜  关底首领：%s" % [current_stage["title"], current_stage["status_tag"], boss_name], 18)
	stage_heading.modulate = accent
	detail_col.add_child(stage_heading)

	var terrain_line := _make_label("特色地形：%s" % String(current_stage.get("terrain_label", "")), 14)
	terrain_line.modulate = Color("9be4ff")
	detail_col.add_child(terrain_line)

	var stage_desc := _make_label(String(current_stage["summary"]), 14)
	stage_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stage_desc.modulate = Color("d4e2f4")
	detail_col.add_child(stage_desc)

	var start_btn := Button.new()
	start_btn.custom_minimum_size = Vector2(0, 44)
	if bool(current_stage["playable"]):
		start_btn.text = "踏入战场｜挑战「%s」" % String(current_stage["title"])
		start_btn.pressed.connect(Callable(self, "_start_run").bind(selected_year))
	else:
		start_btn.text = "该年份原著事件与首领待细化（当前可游玩第 1 / 2 / 3 / 5 / 18 年）"
		start_btn.disabled = true
	overlay_card.add_child(start_btn)
	queue_redraw()


func _show_talent_screen() -> void:
	state = RunState.TITLE
	_clear_overlay()
	overlay_panel.custom_minimum_size = Vector2(980, 0)

	var header := HBoxContainer.new()
	overlay_card.add_child(header)
	var title := _make_label("双途天赋殿堂｜六剑剑心 × 暗灭六狱（跨年份永久继承）", 23)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.modulate = Color("f2f7ff")
	header.add_child(title)

	var essence_val := int(progression.get("essence"))
	var essence_lbl := _make_label("✦ 可用晶核：%d" % essence_val, 18)
	essence_lbl.modulate = Color("ffd875")
	header.add_child(essence_lbl)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 16)
	overlay_card.add_child(columns)

	var left_box := _build_talent_track_panel("【左路 · 六剑剑心】人类武技基石", "six_swords", Color("66ccff"))
	var right_box := _build_talent_track_panel("【右路 · 暗灭六狱】魔剑锁链解封", "anmie_hells", Color("ff4f79"))
	columns.add_child(left_box)
	columns.add_child(right_box)

	var bottom_row := HBoxContainer.new()
	bottom_row.alignment = BoxContainer.ALIGNMENT_END
	bottom_row.add_theme_constant_override("separation", 14)
	overlay_card.add_child(bottom_row)

	var refund_btn := Button.new()
	refund_btn.text = "重置洗点（全额退还晶核）"
	refund_btn.custom_minimum_size = Vector2(210, 40)
	refund_btn.pressed.connect(_on_refund_talents)
	bottom_row.add_child(refund_btn)

	var back_btn := Button.new()
	back_btn.text = "返回十八年编年选关"
	back_btn.custom_minimum_size = Vector2(220, 40)
	back_btn.pressed.connect(_show_start_screen)
	bottom_row.add_child(back_btn)


func _build_talent_track_panel(heading_text: String, track_id: String, border_col: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.07, 0.12, 0.96), border_col, 12))

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	panel.add_child(col)

	var h := _make_label(heading_text, 16)
	h.modulate = border_col
	col.add_child(h)

	var defs: Array = PROGRESSION_SCRIPT.get_talent_defs()
	for def_var in defs:
		var def: Dictionary = def_var
		if String(def["track"]) != track_id:
			continue
		var tid := String(def["id"])
		var lv := int(progression.call("get_level", tid))
		var max_lv := int(def["max_level"])
		var cost := int(progression.call("get_upgrade_cost", tid))
		var can_buy := bool(progression.call("can_upgrade", tid))

		var item_row := HBoxContainer.new()
		item_row.add_theme_constant_override("separation", 9)
		col.add_child(item_row)

		var icon := SKILL_ICON_SCRIPT.new() as Control
		icon.call("configure", String(def["icon"]), def["accent"], 40.0)
		item_row.add_child(icon)

		var text_col := VBoxContainer.new()
		text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_col.add_theme_constant_override("separation", 1)
		item_row.add_child(text_col)

		var n_lbl := _make_label("%s  (Lv.%d/%d)" % [def["name"], lv, max_lv], 14)
		n_lbl.modulate = Color("eef6ff") if lv > 0 else Color("c8d6ea")
		text_col.add_child(n_lbl)

		var d_lbl := _make_label(String(def["desc"]), 11)
		d_lbl.modulate = Color("94a8c4")
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text_col.add_child(d_lbl)

		var buy_btn := Button.new()
		buy_btn.custom_minimum_size = Vector2(86, 34)
		if lv >= max_lv:
			buy_btn.text = "已满级"
			buy_btn.disabled = true
		else:
			buy_btn.text = "+1 (%d✦)" % cost
			buy_btn.disabled = not can_buy
			buy_btn.pressed.connect(Callable(self, "_on_buy_talent").bind(tid))
		item_row.add_child(buy_btn)

	return panel


func _on_buy_talent(talent_id: String) -> void:
	progression.call("upgrade_talent", talent_id)
	_show_talent_screen()


func _on_refund_talents() -> void:
	progression.call("refund_all")
	_show_talent_screen()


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
	stage_duration = float(current_stage.get("duration", 150.0))

	_get_tree_unpause()
	_clear_run_objects()
	state = RunState.PLAYING
	elapsed = 0.0
	spawn_timer = 0.55
	experience = 0
	experience_to_next = 5
	level = 1
	defeated_count = 0
	boss_spawned = false
	active_boss = null
	boss_bar_panel.visible = false
	camera_shake = 0.0
	spawned_elite_indices.clear()
	current_upgrade_choices.clear()

	var mods: Dictionary = progression.call("build_player_modifiers")
	player.reset_for_run(mods)
	player.controls_enabled = true
	_build_stage_terrain()
	overlay.visible = false
	_update_hud()
	queue_redraw()


func _build_stage_terrain() -> void:
	terrain_zones.clear()
	var theme := String(current_stage.get("terrain_theme", "ice_city"))
	var pillar_spots := [
		Vector2(-310, -195),
		Vector2(315, -185),
		Vector2(-330, 210),
		Vector2(325, 205),
		Vector2(0, -330),
		Vector2(0, 330),
	]
	for idx in range(pillar_spots.size()):
		var pillar := TERRAIN_PILLAR_SCRIPT.new() as StaticBody2D
		add_child(pillar)
		var r := 29.0 if idx < 4 else 25.0
		pillar.call("configure", pillar_spots[idx], theme, r)

	var zone_kind := "frost"
	if theme == "sand_cavern":
		zone_kind = "quicksand"
	elif theme == "wailing_ridge" or theme == "doomsday_altar":
		zone_kind = "curse_rift"

	var zone_spots := [
		Vector2(-190, 10),
		Vector2(205, -15),
		Vector2(-15, -195),
		Vector2(20, 195),
	]
	for idx in range(zone_spots.size()):
		terrain_zones.append({
			"pos": zone_spots[idx],
			"radius": 92.0,
			"kind": zone_kind,
			"timer": 1.6 + float(idx) * 0.65,
		})


func _process_terrain_zones(delta: float) -> void:
	player.terrain_speed_factor = 1.0
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(candidate):
			candidate.set("terrain_speed_factor", 1.0)

	for i in range(terrain_zones.size()):
		var tz: Dictionary = terrain_zones[i]
		var zpos: Vector2 = tz["pos"]
		var zr := float(tz["radius"])
		var zr_sq := zr * zr
		var zkind := String(tz["kind"])

		var player_inside := player.global_position.distance_squared_to(zpos) <= zr_sq
		if zkind == "frost":
			if player_inside:
				player.terrain_speed_factor = 1.12
			for candidate in get_tree().get_nodes_in_group("enemies"):
				var e := candidate as Node2D
				if e != null and e.global_position.distance_squared_to(zpos) <= zr_sq:
					e.set("terrain_speed_factor", 0.68)
		elif zkind == "quicksand":
			if player_inside:
				player.terrain_speed_factor = 0.80
				player.global_position = player.global_position.move_toward(zpos, 32.0 * delta)
			for candidate in get_tree().get_nodes_in_group("enemies"):
				var e := candidate as Node2D
				if e != null and e.global_position.distance_squared_to(zpos) <= zr_sq:
					e.set("terrain_speed_factor", 0.66)
		elif zkind == "curse_rift":
			var t := float(tz["timer"]) - delta
			if t <= 0.0:
				t = 3.2
				defeat_effects.append({
					"pos": zpos,
					"timer": 0.30,
					"duration": 0.30,
					"max_radius": zr,
					"color": Color("df58ff"),
				})
				if player_inside:
					player.take_damage(1)
				for candidate in get_tree().get_nodes_in_group("enemies"):
					var e := candidate as Node2D
					if e != null and e.global_position.distance_squared_to(zpos) <= zr_sq:
						e.call("take_damage", 4, Vector2.ZERO, "curse_blast")
			tz["timer"] = t
			terrain_zones[i] = tz


func _spawn_stage_boss() -> void:
	boss_spawned = true
	var boss_cfg: Dictionary = current_stage.get("boss", {})
	var boss := ENEMY_SCENE.instantiate() as PrototypeEnemy
	add_child(boss)
	var angle := randf_range(0.0, TAU)
	var pos := player.global_position + Vector2.from_angle(angle) * 410.0
	boss.global_position = Vector2(clampf(pos.x, -820.0, 820.0), clampf(pos.y, -520.0, 520.0))
	boss.configure_as_boss(player, boss_cfg)
	boss.damaged.connect(_on_enemy_damaged)
	boss.curse_exploded.connect(_on_curse_exploded)
	boss.boss_health_changed.connect(_on_boss_health_changed)
	boss.defeated.connect(_on_stage_boss_defeated)
	active_boss = boss

	boss_bar_panel.visible = true
	_on_boss_health_changed(boss.health, boss.max_health, boss.boss_title)
	add_camera_shake(8.5)
	floating_texts.append({
		"pos": player.global_position + Vector2(0, -56),
		"vel": Vector2(0, -20),
		"text": "⚔ 关底首领降临：%s！" % boss.boss_title,
		"color": Color("ffd86b"),
		"size": 22,
		"timer": 1.8,
		"duration": 1.8,
	})


func _on_boss_health_changed(current: int, maximum: int, boss_name: String) -> void:
	boss_name_label.text = "⚔ %s  (%d / %d)" % [boss_name, maxi(current, 0), maximum]
	boss_hp_bar.max_value = float(maxi(maximum, 1))
	boss_hp_bar.value = float(maxi(current, 0))


func _on_stage_boss_defeated(world_position: Vector2, value: int, _is_elite: bool) -> void:
	defeated_count += 1
	player.on_enemy_killed()
	defeat_effects.append({
		"pos": world_position,
		"timer": 0.45,
		"duration": 0.45,
		"max_radius": 88.0,
		"color": Color("ffe078"),
	})
	boss_bar_panel.visible = false
	active_boss = null
	if state == RunState.PLAYING:
		_end_run(true, value)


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
			{"label": "返回编年 / 双途天赋", "action": _return_to_title},
		]
	)


func _return_to_title() -> void:
	_get_tree_unpause()
	_clear_run_objects()
	boss_bar_panel.visible = false
	player.controls_enabled = false
	player.reset_for_run()
	_show_start_screen()


func _resume_run() -> void:
	_get_tree_unpause()
	state = RunState.PLAYING
	overlay.visible = false


func _end_run(won: bool, _bonus_xp: int = 0) -> void:
	state = RunState.ENDED
	player.controls_enabled = false
	boss_bar_panel.visible = false
	get_tree().paused = true
	overlay_panel.custom_minimum_size = Vector2(540, 0)

	var boss_dict: Dictionary = current_stage.get("boss", {})
	var clear_bonus := int(boss_dict.get("clear_essence", 4))
	var earned := int(progression.call("record_run_result", selected_year, won, defeated_count, elapsed, clear_bonus))
	var total_essence := int(progression.get("essence"))

	var heading := "斩破首领，护住小面包！" if won else "暂退休整，魔血未熄"
	var stage_name := String(current_stage.get("title", "第 1 年"))
	var detail := "通关「%s」！击退 %d 名敌人。\n获得 ✦ 魔血记忆晶核 +%d（当前持有 %d），可在【双途天赋】永久强化六剑与暗灭六狱！" % [stage_name, defeated_count, earned, total_essence] if won else "在「%s」奋战击退 %d 名敌人。\n结算获得 ✦ 魔血记忆晶核 +%d（当前持有 %d），去点亮双途天赋后再战！" % [stage_name, defeated_count, earned, total_essence]

	var buttons: Array[Dictionary] = [
		{"label": "⚔ 前往双途天赋加点（持有 %d✦）" % total_essence, "action": _open_talents_from_end},
		{"label": "再战「%s」" % stage_name, "action": Callable(self, "_start_run").bind(selected_year)},
		{"label": "返回十八年编年选关", "action": _return_to_title},
	]
	_show_simple_overlay(heading, detail, buttons)


func _open_talents_from_end() -> void:
	_get_tree_unpause()
	_clear_run_objects()
	player.controls_enabled = false
	player.reset_for_run()
	_show_talent_screen()


func _open_upgrade(forced_ids: Array[String] = []) -> void:
	state = RunState.UPGRADING
	get_tree().paused = true
	_clear_overlay()
	overlay_panel.custom_minimum_size = Vector2(860, 0)

	var heading := _make_label("六剑 × 暗灭觉醒！选择一项强化（等级 %d）" % level, 24)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.modulate = Color("f4f8ff")
	overlay_card.add_child(heading)

	var hint := _make_label("双路线并行构筑｜横向选择卡牌或按数字键 [1] [2] [3]", 14)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate = Color("9ab0cc")
	overlay_card.add_child(hint)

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
	card.custom_minimum_size = Vector2(254, 306)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.08, 0.13, 0.98), accent, 16))

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)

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

	var icon_holder := CenterContainer.new()
	icon_holder.custom_minimum_size = Vector2(0, 78)
	col.add_child(icon_holder)
	var icon := SKILL_ICON_SCRIPT.new() as Control
	icon.call("configure", up_id, accent, 68.0)
	icon_holder.add_child(icon)

	var name_label := _make_label(String(choice["name"]), 20)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.modulate = Color("f6f9ff")
	col.add_child(name_label)

	var desc_label := _make_label(String(choice["description"]), 14)
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.custom_minimum_size = Vector2(0, 52)
	desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_label.modulate = Color("c5d4e8")
	col.add_child(desc_label)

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
	var title := _make_label(heading, 25)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_card.add_child(title)
	var description := _make_label(detail, 15)
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	overlay_card.add_child(description)
	for action_info in actions:
		var button := Button.new()
		button.text = String(action_info["label"])
		button.custom_minimum_size = Vector2(0, 42)
		var callback: Callable = action_info["action"]
		button.pressed.connect(callback)
		overlay_card.add_child(button)


func _check_scheduled_elites() -> void:
	var elite_times: Array = current_stage.get("elite_times", [60.0])
	for idx in range(elite_times.size()):
		if spawned_elite_indices.has(idx):
			continue
		if elapsed >= float(elite_times[idx]):
			spawned_elite_indices[idx] = true
			_spawn_specific_enemy(PrototypeEnemy.Archetype.ELITE_WARDEN)


func _spawn_enemy() -> void:
	if get_tree().get_nodes_in_group("enemies").size() >= 42:
		return
	_spawn_specific_enemy(_pick_enemy_archetype())


func _pick_enemy_archetype() -> int:
	var charger_t := float(current_stage.get("charger_unlock_time", 18.0))
	var caster_t := float(current_stage.get("caster_unlock_time", 30.0))
	var heavy_t := float(current_stage.get("heavy_unlock_time", 44.0))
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

	var pressure := clampf(elapsed / maxf(stage_duration, 60.0), 0.0, 1.0)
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
	enemy.curse_exploded.connect(_on_curse_exploded)
	enemy.defeated.connect(_on_enemy_defeated)
	return enemy


func _on_curse_exploded(world_position: Vector2, blast_damage: int) -> void:
	defeat_effects.append({
		"pos": world_position,
		"timer": 0.32,
		"duration": 0.32,
		"max_radius": 78.0,
		"color": Color("ff3d7f"),
	})
	add_camera_shake(4.0)
	var r_sq := 78.0 * 78.0
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate):
			continue
		var e := candidate as Node2D
		if e != null and e.global_position.distance_squared_to(world_position) <= r_sq:
			e.call("take_damage", blast_damage, world_position.direction_to(e.global_position) * 180.0, "curse_blast")


func _on_leaf_intercepted_orb(world_position: Vector2) -> void:
	defeat_effects.append({
		"pos": world_position,
		"timer": 0.22,
		"duration": 0.22,
		"max_radius": 22.0,
		"color": Color("b8f77c"),
	})
	floating_texts.append({
		"pos": world_position + Vector2(0, -8),
		"vel": Vector2(0, -32),
		"text": "斩弹!",
		"color": Color("c8ff8e"),
		"size": 15,
		"timer": 0.42,
		"duration": 0.42,
	})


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
		"lian":
			num_col = Color("f8a6e8")
			spark_col = Color("f068d0")
			font_sz = 15
		"luoye":
			num_col = Color("d2ff96")
			spark_col = Color("b6f478")
			font_sz = 18
		"moon":
			num_col = Color("e4f4ff")
			spark_col = Color("9ed4ff")
			font_sz = 22
		"curse_blast":
			num_col = Color("ff80b5")
			spark_col = Color("ff2e6e")
			font_sz = 20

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
	player.on_enemy_killed()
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
	var eff_magnet := ORB_MAGNET_RADIUS + player.magnet_bonus
	var magnet_sq := eff_magnet * eff_magnet
	var collect_sq := ORB_COLLECT_RADIUS * ORB_COLLECT_RADIUS
	for candidate in get_tree().get_nodes_in_group("experience_orbs"):
		if not is_instance_valid(candidate):
			continue
		var orb := candidate as PrototypeExperienceOrb
		if orb == null:
			continue
		var dist_sq := orb.global_position.distance_squared_to(player.global_position)
		if dist_sq <= collect_sq:
			orb.remove_from_group("experience_orbs")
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
	if boss_spawned:
		time_label.text = "⚔ 首领决战"
		time_label.modulate = Color("ff7c96")
	else:
		var remaining := maxi(ceili(stage_duration - elapsed), 0)
		time_label.text = "时间 %02d:%02d" % [int(remaining / 60), remaining % 60]
		time_label.modulate = Color.WHITE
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
	spark_particles.clear()
	floating_texts.clear()
	terrain_zones.clear()
	for group_name in ["enemies", "experience_orbs", "projectiles", "enemy_projectiles", "terrain_pillars", "stage_boss"]:
		for node in get_tree().get_nodes_in_group(group_name):
			node.remove_from_group(group_name)
			node.queue_free()


func _get_tree_unpause() -> void:
	get_tree().paused = false
