extends Node2D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy.tscn")
const ORB_SCRIPT: Script = preload("res://scripts/experience_orb.gd")
const SKILL_ICON_SCRIPT: Script = preload("res://scripts/skill_icon.gd")
const STAGE_CATALOG_SCRIPT: Script = preload("res://scripts/stage_catalog.gd")
const PROGRESSION_SCRIPT: Script = preload("res://scripts/progression_store.gd")
const TERRAIN_PILLAR_SCRIPT: Script = preload("res://scripts/terrain_pillar.gd")
const CHARACTER_CATALOG_SCRIPT: Script = preload("res://scripts/character_catalog.gd")
const CHARACTER_PORTRAIT_SCRIPT: Script = preload("res://scripts/character_portrait.gd")
const STORY_CATALOG_SCRIPT: Script = preload("res://scripts/story_catalog.gd")
const SOUND_MANAGER_SCRIPT: Script = preload("res://scripts/sound_manager.gd")

enum RunState { TITLE, PLAYING, PAUSED, UPGRADING, ENDED, DIALOGUE }

const ORB_MAGNET_RADIUS: float = 102.0
const ORB_COLLECT_RADIUS: float = 28.0
const ORB_PULL_SPEED: float = 375.0
const DIALOGUE_CHARS_PER_SEC: float = 52.0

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
		"description": "移动速度 +13%，【踏雪瞬步】冷却缩短 10%",
		"accent": Color("82e6f5"),
	},
]

const EVOLUTION_POOL: Array[Dictionary] = [
	{
		"id": "evo_eclipse",
		"is_evolution": true,
		"category": "★ 双途奥义 · 觉醒",
		"name": "奥义 · 虚无噬月",
		"description": "【月之扉 × 星云右眼】斩出黑红噬月巨弧，途中牵引聚怪并在终点引爆星云黑洞！",
		"accent": Color("ff3d7f"),
	},
	{
		"id": "evo_blood_web",
		"is_evolution": true,
		"category": "★ 双途奥义 · 觉醒",
		"name": "奥义 · 血狱剑网",
		"description": "【第四剑·恋 × 第二剑·虫鸣】剑丝连结飞旋细剑化为血狱绞杀轮，高频切割并爆裂流血！",
		"accent": Color("ff529a"),
	},
	{
		"id": "evo_black_tempest",
		"is_evolution": true,
		"category": "★ 双途奥义 · 觉醒",
		"name": "奥义 · 黑岚断界",
		"description": "【第三剑·夏岚 × 第五剑·落叶】黑炎风暴席卷抹除弹幕，并向四周迸射 6 道黑炎追魂叶！",
		"accent": Color("ff8c42"),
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
var last_run_won: bool = false
var last_run_earned_essence: int = 0
var last_run_diff_cfg: Dictionary = {}
var spawned_elite_indices: Dictionary = {}
var triggered_wave_indices: Dictionary = {}
var current_upgrade_choices: Array[String] = []
var terrain_zones: Array[Dictionary] = []
var rerolls_left: int = 2
var sound_manager: Node = null

# Steam-grade Battlefield Micro-Objectives (Relic Chests, Chain Trial Shrines, Field Pickups)
var relic_chests: Array[Dictionary] = []
var relic_chests_opened: int = 0
var active_trial: Dictionary = {}
var trial_next_time: float = 24.0
var trials_completed: int = 0
var trial_bonus_essence: int = 0
var field_pickups: Array[Dictionary] = []
var pickup_spawn_timer: float = 19.0
var pickup_toggle_idx: int = 0
var wave_surges_triggered: int = 0
var wave_alert_timer: float = 0.0

# Story beat tracking (intro / mid / pre_boss / victory)
var run_story_active: bool = true
var story_intro_shown: bool = false
var story_mid_shown: bool = false
var story_pre_boss_shown: bool = false
var story_victory_shown: bool = false
var pending_victory_bonus_xp: int = 0
var current_story_beat_id: String = ""
var active_story_lines: Array = []
var active_story_index: int = 0
var story_left_char: String = "baichi"
var story_right_char: String = "bread_baby"
var story_left_expr: String = "calm"
var story_right_expr: String = "calm"
var story_char_progress: float = 0.0
var story_float_phase: float = 0.0

var camera_shake: float = 0.0
var camera_kick_offset: Vector2 = Vector2.ZERO
var hitstop_end_usec: int = 0
var hitstop_frames_left: int = 0
var combo_count: int = 0
var max_combo: int = 0
var combo_timer: float = 0.0
var resonance_blast_count: int = 0
var resonance_bark_shown: bool = false
var hurt_vignette_alpha: float = 0.0
var low_hp_pulse_phase: float = 0.0
var ground_decor: Array[Dictionary] = []
var ground_scars: Array[Dictionary] = []
var slash_effects: Array[Dictionary] = []
var shatter_shards: Array[Dictionary] = []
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
var combo_panel: PanelContainer
var combo_label: Label
var banter_panel: PanelContainer
var banter_portrait: Control
var banter_speaker_label: Label
var banter_text_label: Label
var banter_timer: float = 0.0
var banter_show_count: int = 0
var wave_alert_panel: PanelContainer
var wave_alert_label: Label
var build_dock_panel: PanelContainer
var build_dock_row: HBoxContainer
var dash_status_label: Label
var mute_btn: Button
var hurt_border_top: ColorRect
var hurt_border_bottom: ColorRect
var hurt_border_left: ColorRect
var hurt_border_right: ColorRect

var overlay: ColorRect
var overlay_panel: PanelContainer
var overlay_card: VBoxContainer

# Visual-Novel Story Dialogue UI nodes
var dialogue_root: Control
var dialogue_chapter_label: Label
var dialogue_progress_label: Label
var dialogue_left_portrait: Control
var dialogue_right_portrait: Control
var dialogue_box_panel: PanelContainer
var dialogue_speaker_label: Label
var dialogue_title_label: Label
var dialogue_text_label: Label
var dialogue_next_btn: Button


func _ready() -> void:
	randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	progression = PROGRESSION_SCRIPT.new(true)
	sound_manager = SOUND_MANAGER_SCRIPT.new()
	add_child(sound_manager)
	current_stage = STAGE_CATALOG_SCRIPT.get_year_config(selected_year)
	stage_duration = float(current_stage.get("duration", 150.0))
	_init_weather_particles()
	_build_ui()
	player = PLAYER_SCENE.instantiate() as PrototypePlayer
	add_child(player)
	player_camera = player.get_node_or_null("Camera2D") as Camera2D
	player.health_changed.connect(_on_health_changed)
	player.damage_taken.connect(_on_player_damage_taken)
	player.storm_triggered.connect(_on_storm_triggered)
	player.leaf_intercepted_orb.connect(_on_leaf_intercepted_orb)
	player.sword_fired.connect(_on_player_sword_fired)
	player.dash_executed.connect(_on_player_dash_executed)
	player.perfect_dodge_triggered.connect(_on_player_perfect_dodge)
	player.evolution_awakened.connect(_on_player_evolution_awakened)
	player.eclipse_blast_requested.connect(_on_eclipse_blast_requested)
	_update_hud()
	_refresh_build_dock()
	_show_start_screen()
	queue_redraw()


func _get_difficulty_cfg() -> Dictionary:
	if progression != null and progression.has_method("get_difficulty_config"):
		var cfg: Dictionary = progression.call("get_difficulty_config")
		return cfg
	return {
		"id": "normal",
		"name": "标准历练",
		"short": "普通",
		"enemy_hp_mult": 1.0,
		"enemy_damage_mult": 1.0,
		"enemy_speed_mult": 1.0,
		"spawn_rate_mult": 1.0,
		"essence_mult": 1.0,
	}


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _trigger_hit_stop(frames: int = 2, scale_val: float = 0.24) -> void:
	if state != RunState.PLAYING:
		return
	hitstop_frames_left = maxi(hitstop_frames_left, frames)
	hitstop_end_usec = Time.get_ticks_usec() + 34000
	Engine.time_scale = clampf(scale_val, 0.15, 1.0)


func _restore_time_scale() -> void:
	hitstop_frames_left = 0
	hitstop_end_usec = 0
	if Engine.time_scale != 1.0:
		Engine.time_scale = 1.0


func _process(delta: float) -> void:
	if hitstop_frames_left > 0 or Engine.time_scale < 0.99:
		hitstop_frames_left -= 1
		if hitstop_frames_left <= 0 or Time.get_ticks_usec() >= hitstop_end_usec or state != RunState.PLAYING:
			_restore_time_scale()
	_update_visual_effects(delta)
	if state == RunState.DIALOGUE:
		_update_dialogue_typewriter(delta)
		return
	if state != RunState.PLAYING:
		return

	elapsed += delta
	_process_terrain_zones(delta)
	_check_scheduled_elites()
	_check_wave_surges()
	_process_battlefield_objectives(delta)

	# Mid-stage Story Dialogue Trigger (at 50% stage duration)
	if run_story_active and not story_mid_shown and not boss_spawned and elapsed >= stage_duration * 0.5 and elapsed < stage_duration:
		story_mid_shown = true
		if _start_story_beat("mid"):
			_update_hud()
			return

	# Stage Boss Arrival + Pre-Boss Story Dialogue Trigger
	if not boss_spawned and elapsed >= stage_duration:
		_spawn_stage_boss()
		if run_story_active and not story_pre_boss_shown:
			story_pre_boss_shown = true
			if _start_story_beat("pre_boss"):
				_update_hud()
				return

	spawn_timer -= delta
	if spawn_timer <= 0.0:
		_spawn_enemy()
		var pressure := clampf(elapsed / maxf(stage_duration, 60.0), 0.0, 1.0)
		var diff_cfg := _get_difficulty_cfg()
		var rate_scale := float(current_stage.get("spawn_rate_scale", 1.0)) * float(diff_cfg.get("spawn_rate_mult", 1.0))
		if boss_spawned:
			rate_scale *= 0.45
		spawn_timer = maxf(0.26, (1.72 - pressure * 1.06) / maxf(rate_scale, 0.2))

	_collect_experience(delta)
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and state == RunState.PLAYING:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and is_instance_valid(player):
			var mouse_dir := (get_global_mouse_position() - player.global_position).normalized()
			player.try_dash(mouse_dir)
			get_viewport().set_input_as_handled()
			return

	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var key_event := event as InputEventKey
	if key_event.keycode == KEY_M:
		_on_toggle_mute()
		get_viewport().set_input_as_handled()
		return

	if state == RunState.DIALOGUE:
		if key_event.keycode == KEY_SPACE or key_event.keycode == KEY_ENTER:
			_advance_story_line()
			get_viewport().set_input_as_handled()
		elif key_event.keycode == KEY_TAB or key_event.keycode == KEY_ESCAPE:
			_skip_story_beat()
			get_viewport().set_input_as_handled()
		return

	if key_event.keycode == KEY_ESCAPE:
		if state == RunState.PLAYING:
			_pause_run()
		elif state == RunState.PAUSED:
			_resume_run()
	elif state == RunState.PLAYING:
		if (key_event.keycode == KEY_SPACE or key_event.keycode == KEY_SHIFT) and is_instance_valid(player):
			player.try_dash()
			get_viewport().set_input_as_handled()
	elif state == RunState.UPGRADING:
		if key_event.keycode == KEY_1 and current_upgrade_choices.size() >= 1:
			_choose_upgrade(current_upgrade_choices[0])
		elif key_event.keycode == KEY_2 and current_upgrade_choices.size() >= 2:
			_choose_upgrade(current_upgrade_choices[1])
		elif key_event.keycode == KEY_3 and current_upgrade_choices.size() >= 3:
			_choose_upgrade(current_upgrade_choices[2])
		elif key_event.keycode == KEY_R:
			_reroll_upgrade_choices()


func _draw() -> void:
	var bg_col: Color = current_stage.get("bg_color", Color("151e2e"))
	var grid_col: Color = current_stage.get("grid_color", Color("212d42"))
	var border_col: Color = current_stage.get("border_color", Color("6c8eb8"))
	var accent_col: Color = current_stage.get("accent_color", Color("82d4ff"))
	var theme := String(current_stage.get("terrain_theme", "ice_city"))

	draw_rect(Rect2(Vector2(-1040, -740), Vector2(2080, 1480)), bg_col, true)
	var subtle_grid := Color(grid_col.r, grid_col.g, grid_col.b, 0.42)
	for x in range(-960, 961, 120):
		draw_line(Vector2(x, -700), Vector2(x, 700), subtle_grid, 1.0)
	for y in range(-640, 641, 120):
		draw_line(Vector2(-1000, y), Vector2(1000, y), subtle_grid, 1.0)

	# Thematic Arena Centerpiece Landmark Crest + Scattered Environmental Ground Details
	_draw_arena_centerpiece(theme, grid_col, accent_col)
	for gd in ground_decor:
		var gpos: Vector2 = gd["pos"]
		var grot := float(gd["rot"])
		var gsz := float(gd["size"])
		var gkind := String(gd["kind"])
		var dir := Vector2.from_angle(grot)
		var perp := dir.orthogonal()
		match gkind:
			"ice_crack":
				var p_mid := gpos + dir * (gsz * 0.45) + perp * (gsz * 0.16)
				var p_end := gpos + dir * gsz
				draw_polyline(PackedVector2Array([gpos - dir * (gsz * 0.35), p_mid, p_end]), Color(0.58, 0.84, 1.0, 0.20), 1.6, true)
				draw_line(p_mid, p_mid + (dir + perp).normalized() * (gsz * 0.36), Color(0.72, 0.92, 1.0, 0.16), 1.2)
			"sand_slab":
				var poly := PackedVector2Array([
					gpos - dir * gsz - perp * (gsz * 0.55),
					gpos + dir * gsz - perp * (gsz * 0.45),
					gpos + dir * (gsz * 0.85) + perp * (gsz * 0.58),
					gpos - dir * (gsz * 0.92) + perp * (gsz * 0.50),
				])
				draw_colored_polygon(poly, Color(0.30, 0.22, 0.16, 0.28))
				draw_line(gpos - dir * (gsz * 0.5), gpos + dir * (gsz * 0.55), Color(0.96, 0.48, 0.20, 0.16), 1.5)
			"rune_tile":
				draw_arc(gpos, gsz * 0.65, grot, grot + 4.2, 16, Color(0.76, 0.46, 1.0, 0.18), 1.6, true)
				draw_line(gpos - dir * (gsz * 0.45), gpos + dir * (gsz * 0.45), Color(0.84, 0.56, 1.0, 0.16), 1.4)
			"sword_relic":
				draw_line(gpos - dir * (gsz * 0.55), gpos + dir * (gsz * 0.65), Color(0.78, 0.88, 1.0, 0.24), 2.4)
				draw_line(gpos + dir * (gsz * 0.28) - perp * 6.0, gpos + dir * (gsz * 0.28) + perp * 6.0, Color(1.0, 0.84, 0.48, 0.26), 2.0)
			_:
				draw_arc(gpos, gsz * 0.6, grot, grot + 3.6, 16, Color(1.0, 0.36, 0.54, 0.20), 1.8, true)

	# Fading Sword Scars carved onto the battlefield floor
	for sc in ground_scars:
		var spos: Vector2 = sc["pos"]
		var sdir: Vector2 = sc["dir"]
		var slen := float(sc["len"])
		var sa := clampf(float(sc["timer"]) / float(sc["duration"]), 0.0, 1.0)
		var scol: Color = sc["color"]
		draw_line(spos - sdir * slen, spos + sdir * slen, Color(0.03, 0.04, 0.08, sa * 0.52), 3.4)
		draw_line(spos - sdir * (slen * 0.82), spos + sdir * (slen * 0.82), Color(scol.r, scol.g, scol.b, sa * 0.32), 1.5)

	for tz in terrain_zones:
		var zpos: Vector2 = tz["pos"]
		var zr := float(tz["radius"])
		var zkind := String(tz["kind"])
		if zkind == "frost":
			draw_circle(zpos, zr, Color(0.46, 0.80, 1.0, 0.14))
			draw_arc(zpos, zr, 0.0, TAU, 40, Color(0.68, 0.90, 1.0, 0.35), 2.0, true)
			draw_arc(zpos, zr * 0.62, -elapsed * 0.6, -elapsed * 0.6 + 4.4, 24, Color(0.82, 0.95, 1.0, 0.22), 1.5, true)
		elif zkind == "quicksand":
			draw_circle(zpos, zr, Color(0.84, 0.62, 0.32, 0.16))
			draw_arc(zpos, zr * 0.68, elapsed * 1.6, elapsed * 1.6 + 4.2, 24, Color(0.95, 0.76, 0.44, 0.36), 2.2, true)
			draw_arc(zpos, zr, -elapsed * 1.2, -elapsed * 1.2 + 4.8, 28, Color(0.95, 0.76, 0.44, 0.32), 1.8, true)
		elif zkind == "curse_rift":
			var pulse_p := clampf(1.0 - float(tz["timer"]) / 3.2, 0.0, 1.0)
			draw_circle(zpos, zr, Color(0.66, 0.20, 0.82, 0.14))
			draw_circle(zpos, zr * pulse_p, Color(0.88, 0.28, 0.68, 0.22))
			draw_arc(zpos, zr, 0.0, TAU, 36, Color(0.88, 0.38, 0.96, 0.48), 2.2, true)

	draw_rect(Rect2(Vector2(-940, -640), Vector2(1880, 1280)), border_col, false, 4.0)
	draw_rect(Rect2(Vector2(-932, -632), Vector2(1864, 1264)), Color(accent_col.r, accent_col.g, accent_col.b, 0.25), false, 1.5)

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
		var radius := lerpf(8.0, max_r, ease(progress, 0.45))
		var col: Color = fx.get("color", Color("ffdba4"))
		draw_circle(pos, radius, Color(col.r, col.g, col.b, (1.0 - progress) * 0.14))
		draw_arc(pos, radius, 0.0, TAU, 36, Color(col.r, col.g, col.b, (1.0 - progress) * 0.86), 3.0, true)

	# Tumbling Shatter Shards on Enemy Kills
	for sh in shatter_shards:
		var sh_pos: Vector2 = sh["pos"]
		var sh_ang := float(sh["rot"])
		var sh_sz := float(sh["size"])
		var sh_a := clampf(float(sh["timer"]) / float(sh["duration"]), 0.0, 1.0)
		var sh_col: Color = sh["color"]
		var d1 := Vector2.from_angle(sh_ang) * sh_sz
		var d2 := Vector2.from_angle(sh_ang + 2.2) * (sh_sz * 0.78)
		var d3 := Vector2.from_angle(sh_ang + 4.3) * (sh_sz * 0.85)
		draw_colored_polygon(
			PackedVector2Array([sh_pos + d1, sh_pos + d2, sh_pos + d3]),
			Color(sh_col.r, sh_col.g, sh_col.b, sh_a * 0.92)
		)

	# Directional Angled Sword-Cut Gashes (Slash Impacts)
	for sl in slash_effects:
		var sl_pos: Vector2 = sl["pos"]
		var sl_ang := float(sl["angle"])
		var sl_len := float(sl["length"])
		var sl_p := 1.0 - clampf(float(sl["timer"]) / float(sl["duration"]), 0.0, 1.0)
		var sl_a := 1.0 - sl_p
		var sl_col: Color = sl["color"]
		var dir := Vector2.from_angle(sl_ang)
		var norm := dir.orthogonal()
		var half_l := sl_len * lerpf(0.55, 1.12, ease(sl_p, 0.35))
		var half_w := maxf(1.4, float(sl["width"]) * (1.0 - sl_p * 0.75))
		draw_colored_polygon(
			PackedVector2Array([
				sl_pos - dir * half_l,
				sl_pos + norm * half_w,
				sl_pos + dir * half_l,
				sl_pos - norm * half_w,
			]),
			Color(sl_col.r, sl_col.g, sl_col.b, sl_a * 0.92)
		)
		draw_line(sl_pos - dir * (half_l * 0.78), sl_pos + dir * (half_l * 0.78), Color(1.0, 1.0, 1.0, sl_a * 0.95), maxf(1.2, half_w * 0.45))
		if bool(sl.get("cross", false)):
			var cdir := Vector2.from_angle(sl_ang + 1.18)
			draw_line(sl_pos - cdir * (half_l * 0.56), sl_pos + cdir * (half_l * 0.56), Color(sl_col.r, sl_col.g, sl_col.b, sl_a * 0.80), maxf(1.4, half_w * 0.55))

	for sp in spark_particles:
		var spos: Vector2 = sp["pos"]
		var svel: Vector2 = sp["vel"]
		var salpha := clampf(float(sp["timer"]) / float(sp["duration"]), 0.0, 1.0)
		var scol: Color = sp["color"]
		draw_line(spos, spos - svel.normalized() * 8.5, Color(scol.r, scol.g, scol.b, salpha), 2.3)

	var font := ThemeDB.fallback_font
	if font != null:
		# 1. Chain Trial Shrine (锁链试炼阵) on arena floor
		if not active_trial.is_empty():
			var tpos: Vector2 = active_trial["pos"]
			var tr := float(active_trial["radius"])
			var prog := clampf(float(active_trial["progress"]) / 100.0, 0.0, 1.0)
			var pulse := 0.5 + 0.5 * sin(elapsed * 5.2)
			draw_circle(tpos, tr, Color(0.95, 0.22, 0.44, 0.11 + prog * 0.14))
			draw_arc(tpos, tr, 0.0, TAU, 56, Color(1.0, 0.44, 0.62, 0.52 + pulse * 0.25), 2.4, true)
			draw_arc(tpos, tr - 7.0, -PI * 0.5, -PI * 0.5 + TAU * prog, 48, Color("ffd86b"), 4.6, true)
			for k in range(6):
				var ka := elapsed * 0.9 + TAU * float(k) / 6.0
				draw_line(tpos + Vector2.from_angle(ka) * (tr * 0.38), tpos + Vector2.from_angle(ka + 1.8) * (tr * 0.82), Color(1.0, 0.62, 0.38, 0.28), 1.5)
			var trial_txt := "⚔ 锁链试炼阵 %d%%（驻留蓄能获免费强化）" % int(round(prog * 100.0))
			draw_string_outline(font, tpos + Vector2(0, -tr - 12.0), trial_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 15, 3, Color(0.04, 0.05, 0.09, 0.92))
			draw_string(font, tpos + Vector2(0, -tr - 12.0), trial_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 15, Color("ffe28a"))
			if is_instance_valid(player) and player.global_position.distance_to(tpos) > tr + 40.0:
				var pdir := player.global_position.direction_to(tpos)
				var pside := pdir.orthogonal()
				var tip := player.global_position + pdir * 78.0
				draw_colored_polygon(PackedVector2Array([tip, tip - pdir * 12.0 + pside * 6.5, tip - pdir * 12.0 - pside * 6.5]), Color(1.0, 0.52, 0.66, 0.88))

		# 2. Field Supply Pickups (星芒磁吸核 & 温热牛奶面包)
		for pk in field_pickups:
			var ppos: Vector2 = pk["pos"]
			var pkind := String(pk["kind"])
			var bob := sin(elapsed * 4.2 + ppos.x * 0.03) * 3.0
			if pkind == "magnet_star":
				draw_circle(ppos, 16.0, Color(0.38, 0.86, 1.0, 0.22))
				var pts := PackedVector2Array()
				for si in range(8):
					var sr := (13.0 if si % 2 == 0 else 5.4)
					var sa := elapsed * 1.8 + TAU * float(si) / 8.0
					pts.append(ppos + Vector2(0, bob) + Vector2.from_angle(sa) * sr)
				draw_colored_polygon(pts, Color("7ef6ff"))
				draw_circle(ppos + Vector2(0, bob), 3.6, Color.WHITE)
			else:
				draw_circle(ppos, 16.0, Color(1.0, 0.62, 0.74, 0.22))
				draw_circle(ppos + Vector2(0, bob + 1.0), 9.5, Color("f5c07a"))
				draw_arc(ppos + Vector2(0, bob - 1.5), 8.2, PI, TAU, 14, Color("fff3dc"), 3.6, true)
				draw_line(ppos + Vector2(-4, bob), ppos + Vector2(4, bob), Color("ff5c7c"), 2.2)
				draw_line(ppos + Vector2(0, bob - 4), ppos + Vector2(0, bob + 4), Color("ff5c7c"), 2.2)

		# 3. Elite Relic Chests (暗灭遗匣) + Directional Pointer Arrow
		for ch in relic_chests:
			var cpos: Vector2 = ch["pos"]
			var pulse_r := 22.0 + sin(elapsed * 5.0) * 3.5
			draw_rect(Rect2(cpos + Vector2(-9, -62), Vector2(18, 56)), Color(1.0, 0.82, 0.36, 0.18), true)
			draw_circle(cpos, pulse_r, Color(1.0, 0.78, 0.32, 0.22))
			draw_arc(cpos, pulse_r, 0.0, TAU, 32, Color("ffd86b"), 2.2, true)
			draw_rect(Rect2(cpos + Vector2(-13, -10), Vector2(26, 19)), Color("2a1420"), true)
			draw_rect(Rect2(cpos + Vector2(-13, -10), Vector2(26, 19)), Color("ffd46b"), false, 2.2)
			draw_line(cpos + Vector2(-13, -2), cpos + Vector2(13, -2), Color("ffd46b"), 2.0)
			draw_circle(cpos + Vector2(0, -2), 3.4, Color("ff2e58"))
			draw_string_outline(font, cpos + Vector2(0, -18), "★暗灭遗匣", HORIZONTAL_ALIGNMENT_CENTER, -1, 13, 3, Color(0.04, 0.05, 0.09, 0.94))
			draw_string(font, cpos + Vector2(0, -18), "★暗灭遗匣", HORIZONTAL_ALIGNMENT_CENTER, -1, 13, Color("ffe694"))
			if is_instance_valid(player) and player.global_position.distance_to(cpos) > 190.0:
				var cdir := player.global_position.direction_to(cpos)
				var cside := cdir.orthogonal()
				var ctip := player.global_position + cdir * 66.0
				draw_colored_polygon(PackedVector2Array([ctip, ctip - cdir * 13.0 + cside * 7.0, ctip - cdir * 13.0 - cside * 7.0]), Color("ffd86b"))

		for ft in floating_texts:
			var fpos: Vector2 = ft["pos"]
			var falpha := clampf(float(ft["timer"]) / float(ft["duration"]), 0.0, 1.0)
			var fcol: Color = ft["color"]
			var fsize := int(ft["size"])
			var text := String(ft["text"])
			draw_string_outline(font, fpos, text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize, 3, Color(0.04, 0.05, 0.09, falpha * 0.92))
			draw_string(font, fpos, text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize, Color(fcol.r, fcol.g, fcol.b, falpha))


func _draw_arena_centerpiece(theme: String, grid_col: Color, accent: Color) -> void:
	var c_outer := Color(accent.r, accent.g, accent.b, 0.14)
	var c_inner := Color(grid_col.r, grid_col.g, grid_col.b, 0.55)
	draw_arc(Vector2.ZERO, 118.0, 0.0, TAU, 64, c_outer, 2.2, true)
	draw_arc(Vector2.ZERO, 86.0, 0.0, TAU, 48, c_inner, 1.6, true)
	var spokes := 6 if (theme == "ice_city" or theme == "snow_peak") else 8
	for i in range(spokes):
		var a := TAU * float(i) / float(spokes)
		var p0 := Vector2.from_angle(a) * 34.0
		var p1 := Vector2.from_angle(a) * 118.0
		draw_line(p0, p1, c_outer, 1.5)
	draw_arc(Vector2.ZERO, 34.0, elapsed * 0.25, elapsed * 0.25 + 4.6, 28, c_outer, 2.0, true)


func _build_ui() -> void:
	hud_layer = CanvasLayer.new()
	add_child(hud_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	hud_layer.add_child(root)

	# Screen-edge Hurt / Low-HP Crimson Danger Frame
	hurt_border_top = ColorRect.new()
	hurt_border_top.position = Vector2(0, 0)
	hurt_border_top.size = Vector2(1280, 18)
	hurt_border_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hurt_border_top.color = Color(0.95, 0.14, 0.28, 0.0)
	root.add_child(hurt_border_top)

	hurt_border_bottom = ColorRect.new()
	hurt_border_bottom.position = Vector2(0, 702)
	hurt_border_bottom.size = Vector2(1280, 18)
	hurt_border_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hurt_border_bottom.color = Color(0.95, 0.14, 0.28, 0.0)
	root.add_child(hurt_border_bottom)

	hurt_border_left = ColorRect.new()
	hurt_border_left.position = Vector2(0, 18)
	hurt_border_left.size = Vector2(18, 684)
	hurt_border_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hurt_border_left.color = Color(0.95, 0.14, 0.28, 0.0)
	root.add_child(hurt_border_left)

	hurt_border_right = ColorRect.new()
	hurt_border_right.position = Vector2(1262, 18)
	hurt_border_right.size = Vector2(18, 684)
	hurt_border_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hurt_border_right.color = Color(0.95, 0.14, 0.28, 0.0)
	root.add_child(hurt_border_right)

	var top_bar := PanelContainer.new()
	top_bar.position = Vector2(16, 14)
	top_bar.custom_minimum_size = Vector2(800, 44)
	top_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.09, 0.14, 0.90), Color(0.36, 0.46, 0.62, 0.85), 14))
	root.add_child(top_bar)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 15)
	top_bar.add_child(row)
	stage_label = _make_label("第1年·冰封序曲 [普通]", 15)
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

	mute_btn = Button.new()
	mute_btn.text = "🔊 音效 [M]"
	mute_btn.custom_minimum_size = Vector2(96, 28)
	mute_btn.pressed.connect(_on_toggle_mute)
	row.add_child(mute_btn)

	# Wave Surge / Tactical Event Top-Center Alert Banner
	wave_alert_panel = PanelContainer.new()
	wave_alert_panel.position = Vector2(410, 66)
	wave_alert_panel.custom_minimum_size = Vector2(460, 40)
	wave_alert_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wave_alert_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.18, 0.05, 0.09, 0.94), Color("ff5c7c"), 10))
	wave_alert_panel.visible = false
	root.add_child(wave_alert_panel)

	wave_alert_label = _make_label("⚠ 群狼合围！利用【踏雪瞬步】撕开缺口！", 15)
	wave_alert_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_alert_label.modulate = Color("ffe39e")
	wave_alert_panel.add_child(wave_alert_label)

	# Bottom-Left Equipped Build & Active Dash Dock (Steam Survivors-style Build Visibility)
	build_dock_panel = PanelContainer.new()
	build_dock_panel.position = Vector2(16, 658)
	build_dock_panel.custom_minimum_size = Vector2(420, 46)
	build_dock_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	build_dock_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.07, 0.13, 0.90), Color(0.36, 0.50, 0.70, 0.85), 8))
	build_dock_panel.visible = false
	root.add_child(build_dock_panel)

	build_dock_row = HBoxContainer.new()
	build_dock_row.add_theme_constant_override("separation", 8)
	build_dock_panel.add_child(build_dock_row)

	dash_status_label = _make_label("⚡[Space]瞬步 就绪", 13)
	dash_status_label.modulate = Color("7ef6ff")
	build_dock_row.add_child(dash_status_label)

	# Stage Boss Top-Center Health Bar
	boss_bar_panel = PanelContainer.new()
	boss_bar_panel.position = Vector2(360, 66)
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

	# Dynamic Combo Slash Badge (top-right under HUD/banner)
	combo_panel = PanelContainer.new()
	combo_panel.position = Vector2(1056, 62)
	combo_panel.custom_minimum_size = Vector2(204, 38)
	combo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combo_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.12, 0.06, 0.10, 0.92), Color("ff5c7c"), 10))
	combo_panel.visible = false
	root.add_child(combo_panel)

	combo_label = _make_label("🔥 连斩 x2 · 锋芒初露", 15)
	combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combo_label.modulate = Color("ffe39e")
	combo_panel.add_child(combo_label)

	# Non-Pausing Live Tactical Battle Banter Toast (top-left under HUD bar, clear of Boss HP bar!)
	banter_panel = PanelContainer.new()
	banter_panel.position = Vector2(16, 68)
	banter_panel.custom_minimum_size = Vector2(328, 76)
	banter_panel.size = Vector2(328, 76)
	banter_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banter_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.08, 0.14, 0.93), Color("7cc8ff"), 8))
	banter_panel.visible = false
	root.add_child(banter_panel)

	var banter_row := HBoxContainer.new()
	banter_row.add_theme_constant_override("separation", 10)
	banter_panel.add_child(banter_row)

	banter_portrait = CHARACTER_PORTRAIT_SCRIPT.new() as Control
	banter_portrait.custom_minimum_size = Vector2(50, 62)
	banter_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banter_row.add_child(banter_portrait)

	var banter_col := VBoxContainer.new()
	banter_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banter_col.add_theme_constant_override("separation", 2)
	banter_row.add_child(banter_col)

	banter_speaker_label = _make_label("白痴", 13)
	banter_speaker_label.modulate = Color("8ce8ff")
	banter_col.add_child(banter_speaker_label)

	banter_text_label = _make_label("", 12)
	banter_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banter_text_label.modulate = Color("eef5ff")
	banter_col.add_child(banter_text_label)

	# Visual-Novel Story Dialogue Cutscene Layer
	_build_dialogue_ui(root)

	overlay = ColorRect.new()
	overlay.color = Color(0.03, 0.04, 0.08, 0.84)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	overlay_panel = PanelContainer.new()
	overlay_panel.custom_minimum_size = Vector2(880, 0)
	overlay_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.10, 0.16, 0.97), Color(0.42, 0.54, 0.74, 0.9), 18))
	center.add_child(overlay_panel)

	overlay_card = VBoxContainer.new()
	overlay_card.add_theme_constant_override("separation", 10)
	overlay_panel.add_child(overlay_card)


func _build_dialogue_ui(root: Control) -> void:
	dialogue_root = Control.new()
	dialogue_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialogue_root.mouse_filter = Control.MOUSE_FILTER_STOP
	dialogue_root.visible = false
	dialogue_root.gui_input.connect(_on_dialogue_backdrop_input)
	root.add_child(dialogue_root)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.08, 0.48)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialogue_root.add_child(dim)

	# Cinematic top letterbox bar
	var top_letterbox := PanelContainer.new()
	top_letterbox.position = Vector2(0, 0)
	top_letterbox.size = Vector2(1280, 48)
	var lb_style := StyleBoxFlat.new()
	lb_style.bg_color = Color(0.04, 0.05, 0.10, 0.94)
	lb_style.border_color = Color(0.32, 0.46, 0.68, 0.65)
	lb_style.border_width_bottom = 2
	lb_style.content_margin_left = 24.0
	lb_style.content_margin_right = 24.0
	lb_style.content_margin_top = 8.0
	lb_style.content_margin_bottom = 8.0
	top_letterbox.add_theme_stylebox_override("panel", lb_style)
	dialogue_root.add_child(top_letterbox)

	var top_hbox := HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 16)
	top_letterbox.add_child(top_hbox)

	dialogue_chapter_label = _make_label("📖 第 1 年 · 开场", 17)
	dialogue_chapter_label.modulate = Color("bfe6ff")
	dialogue_chapter_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hbox.add_child(dialogue_chapter_label)

	# Large Frameless《风色幻想》Standing Tachie Portraits above the dialogue box
	dialogue_left_portrait = CHARACTER_PORTRAIT_SCRIPT.new() as Control
	dialogue_left_portrait.position = Vector2(54, 88)
	dialogue_left_portrait.size = Vector2(296, 395)
	dialogue_left_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialogue_root.add_child(dialogue_left_portrait)

	dialogue_right_portrait = CHARACTER_PORTRAIT_SCRIPT.new() as Control
	dialogue_right_portrait.position = Vector2(930, 88)
	dialogue_right_portrait.size = Vector2(296, 395)
	dialogue_right_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialogue_root.add_child(dialogue_right_portrait)

	# Bottom Visual-Novel Dialogue Box
	dialogue_box_panel = PanelContainer.new()
	dialogue_box_panel.position = Vector2(54, 472)
	dialogue_box_panel.size = Vector2(1172, 218)
	dialogue_box_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.07, 0.13, 0.96), Color("7cc8ff"), 20))
	dialogue_root.add_child(dialogue_box_panel)

	var box_col := VBoxContainer.new()
	box_col.add_theme_constant_override("separation", 10)
	dialogue_box_panel.add_child(box_col)

	var speaker_row := HBoxContainer.new()
	speaker_row.add_theme_constant_override("separation", 12)
	box_col.add_child(speaker_row)

	dialogue_speaker_label = _make_label("白痴", 22)
	dialogue_speaker_label.modulate = Color("8ce8ff")
	speaker_row.add_child(dialogue_speaker_label)

	dialogue_title_label = _make_label("【无名奶爸 · 暗灭宿主】", 15)
	dialogue_title_label.modulate = Color("9ab4d4")
	dialogue_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speaker_row.add_child(dialogue_title_label)

	dialogue_progress_label = _make_label("对话 1 / 3", 14)
	dialogue_progress_label.modulate = Color("9ab0cc")
	speaker_row.add_child(dialogue_progress_label)

	var skip_box_btn := Button.new()
	skip_box_btn.text = "⏭ 跳过剧情 [Tab]"
	skip_box_btn.custom_minimum_size = Vector2(146, 30)
	skip_box_btn.pressed.connect(_skip_story_beat)
	speaker_row.add_child(skip_box_btn)

	dialogue_text_label = _make_label("", 19)
	dialogue_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dialogue_text_label.modulate = Color("f2f6ff")
	box_col.add_child(dialogue_text_label)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 12)
	box_col.add_child(btn_row)

	var hint_lbl := _make_label("原著脉络改编过场｜点击画面或按 Space 继续", 13)
	hint_lbl.modulate = Color("7e94b4")
	hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_row.add_child(hint_lbl)

	dialogue_next_btn = Button.new()
	dialogue_next_btn.text = "▶ 下一句 [Space]"
	dialogue_next_btn.custom_minimum_size = Vector2(166, 36)
	dialogue_next_btn.pressed.connect(_advance_story_line)
	btn_row.add_child(dialogue_next_btn)


func _on_dialogue_backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_advance_story_line()


func _start_story_beat(beat_id: String) -> bool:
	var beat: Dictionary = STORY_CATALOG_SCRIPT.get_story_beat(selected_year, beat_id)
	if beat.is_empty():
		return false
	var lines: Array = beat.get("lines", [])
	if lines.is_empty():
		return false

	current_story_beat_id = beat_id
	active_story_lines = lines
	active_story_index = 0
	story_left_char = String(beat.get("left_default", "baichi"))
	story_right_char = String(beat.get("right_default", "bread_baby"))
	story_left_expr = "calm"
	story_right_expr = "calm"

	_restore_time_scale()
	state = RunState.DIALOGUE
	player.controls_enabled = false
	get_tree().paused = true
	overlay.visible = false
	banter_panel.visible = false
	dialogue_root.visible = true
	dialogue_chapter_label.text = "📖 %s" % String(beat.get("chapter_tag", "剧情演出"))
	_present_current_story_line()
	return true


func _present_current_story_line() -> void:
	if active_story_index < 0 or active_story_index >= active_story_lines.size():
		_finish_story_beat()
		return

	var line: Dictionary = active_story_lines[active_story_index]
	var side := String(line.get("side", "left"))
	var char_id := String(line.get("char_id", "baichi"))
	var expr := String(line.get("expr", "calm"))
	var text := String(line.get("text", ""))

	if side == "left":
		story_left_char = char_id
		story_left_expr = expr
	else:
		story_right_char = char_id
		story_right_expr = expr

	var has_nebula := player != null and player.nebula_eye_level > 0
	dialogue_left_portrait.call("configure", story_left_char, story_left_expr, side == "left", Vector2(296, 395), false, has_nebula, true)
	dialogue_right_portrait.call("configure", story_right_char, story_right_expr, side == "right", Vector2(296, 395), false, has_nebula, true)
	dialogue_left_portrait.position.y = 84.0 if side == "left" else 98.0
	dialogue_right_portrait.position.y = 84.0 if side == "right" else 98.0

	var speaker_profile: Dictionary = CHARACTER_CATALOG_SCRIPT.get_character(char_id)
	var accent: Color = speaker_profile.get("accent", Color("82d4ff"))
	dialogue_speaker_label.text = String(speaker_profile.get("name", char_id))
	dialogue_speaker_label.modulate = accent
	dialogue_title_label.text = "【%s】" % String(speaker_profile.get("title", ""))
	dialogue_box_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.07, 0.13, 0.96), accent, 20))

	dialogue_text_label.text = text
	story_char_progress = 0.0
	dialogue_text_label.visible_characters = 1
	dialogue_progress_label.text = "对话 %d / %d" % [active_story_index + 1, active_story_lines.size()]
	var is_last := active_story_index >= active_story_lines.size() - 1
	if is_last and current_story_beat_id == "victory":
		dialogue_next_btn.text = "🏆 完成本年结算 [Space]"
	else:
		dialogue_next_btn.text = "⚔ 开始战斗 [Space]" if is_last else "▶ 下一句 [Space]"


func _update_dialogue_typewriter(delta: float) -> void:
	story_float_phase += delta * 2.6
	if dialogue_left_portrait != null and dialogue_right_portrait != null:
		var left_active := bool(dialogue_left_portrait.get("active_speaker"))
		var bob := sin(story_float_phase) * 3.0
		dialogue_left_portrait.position.y = (84.0 + bob) if left_active else 98.0
		dialogue_right_portrait.position.y = 98.0 if left_active else (84.0 + bob)
	var total_chars := dialogue_text_label.get_total_character_count()
	if dialogue_text_label.visible_characters >= 0 and dialogue_text_label.visible_characters < total_chars:
		story_char_progress += delta * DIALOGUE_CHARS_PER_SEC
		dialogue_text_label.visible_characters = mini(1 + int(story_char_progress), total_chars)
		if dialogue_text_label.visible_characters >= total_chars:
			dialogue_text_label.visible_characters = -1


func _advance_story_line() -> void:
	if state != RunState.DIALOGUE:
		return
	var total_chars := dialogue_text_label.get_total_character_count()
	if dialogue_text_label.visible_characters >= 0 and dialogue_text_label.visible_characters < total_chars:
		dialogue_text_label.visible_characters = -1
		return
	active_story_index += 1
	if active_story_index >= active_story_lines.size():
		_finish_story_beat()
	else:
		_present_current_story_line()


func _skip_story_beat() -> void:
	if state != RunState.DIALOGUE:
		return
	_finish_story_beat()


func _finish_story_beat() -> void:
	var finished_beat := current_story_beat_id
	dialogue_root.visible = false
	active_story_lines.clear()
	current_story_beat_id = ""
	if finished_beat == "victory":
		_end_run(true, pending_victory_bonus_xp)
		return
	_get_tree_unpause()
	state = RunState.PLAYING
	player.controls_enabled = true
	_update_hud()


func _show_battle_banter(trigger_kind: String) -> void:
	if banter_panel == null or state != RunState.PLAYING:
		return
	var bark: Dictionary = STORY_CATALOG_SCRIPT.get_battle_bark(selected_year, trigger_kind)
	if bark.is_empty():
		return
	var cid := String(bark.get("char_id", "baichi"))
	var expr := String(bark.get("expr", "calm"))
	var prof: Dictionary = CHARACTER_CATALOG_SCRIPT.get_character(cid)
	var accent: Color = prof.get("accent", Color("7cc8ff"))
	var has_nebula := player != null and player.nebula_eye_level > 0
	banter_portrait.call("configure", cid, expr, true, Vector2(50, 62), false, has_nebula, false)
	banter_speaker_label.text = String(bark.get("speaker", prof.get("name", cid)))
	banter_speaker_label.modulate = accent
	banter_text_label.text = String(bark.get("text", ""))
	banter_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.08, 0.14, 0.94), accent, 8))
	banter_panel.modulate.a = 1.0
	banter_panel.visible = true
	banter_timer = 3.1
	banter_show_count += 1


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
	dialogue_root.visible = false
	overlay.visible = true
	for child in overlay_card.get_children():
		child.free()


func _show_start_screen() -> void:
	state = RunState.TITLE
	boss_bar_panel.visible = false
	hurt_vignette_alpha = 0.0
	_apply_hurt_frame_alpha(0.0)
	current_stage = STAGE_CATALOG_SCRIPT.get_year_config(selected_year)
	_clear_overlay()
	overlay_panel.custom_minimum_size = Vector2(960, 0)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	overlay_card.add_child(top_row)

	var title := _make_label("魔王奶爸 · 十八年编年战役", 25)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.modulate = Color("eef6ff")
	top_row.add_child(title)

	var essence_val := int(progression.get("essence"))
	var essence_lbl := _make_label("✦ 晶核：%d" % essence_val, 16)
	essence_lbl.modulate = Color("ffd875")
	top_row.add_child(essence_lbl)

	var gallery_btn := Button.new()
	gallery_btn.text = "📖 人物形象图鉴（10人）"
	gallery_btn.custom_minimum_size = Vector2(188, 36)
	gallery_btn.pressed.connect(_show_character_gallery)
	top_row.add_child(gallery_btn)

	var talent_btn := Button.new()
	talent_btn.text = "⚔ 双途天赋殿堂"
	talent_btn.custom_minimum_size = Vector2(168, 36)
	talent_btn.pressed.connect(_show_talent_screen)
	top_row.add_child(talent_btn)

	# Difficulty & Story Toggle Bar
	var diff_box := PanelContainer.new()
	var active_diff := _get_difficulty_cfg()
	var diff_accent: Color = active_diff.get("accent", Color("82d4ff"))
	diff_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.07, 0.12, 0.94), diff_accent, 10))
	overlay_card.add_child(diff_box)

	var diff_col := VBoxContainer.new()
	diff_col.add_theme_constant_override("separation", 4)
	diff_box.add_child(diff_col)

	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 8)
	diff_col.add_child(diff_row)

	var diff_title := _make_label("挑战难度：", 14)
	diff_title.modulate = Color("d8e6f8")
	diff_row.add_child(diff_title)

	var diff_defs: Array = PROGRESSION_SCRIPT.get_difficulty_defs()
	var cur_diff_id := String(active_diff.get("id", "normal"))
	for d_var in diff_defs:
		var d: Dictionary = d_var
		var did := String(d["id"])
		var d_btn := Button.new()
		d_btn.custom_minimum_size = Vector2(138, 32)
		var mark := "● " if did == cur_diff_id else ""
		d_btn.text = "%s%s (%s)" % [mark, d["name"], d["short"]]
		if did == cur_diff_id:
			d_btn.modulate = d["accent"]
		d_btn.pressed.connect(Callable(self, "_on_select_difficulty_title").bind(did))
		diff_row.add_child(d_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	diff_row.add_child(spacer)

	var story_on := bool(progression.get("story_auto_play"))
	var story_btn := Button.new()
	story_btn.custom_minimum_size = Vector2(154, 32)
	story_btn.text = "剧情对话：开启 ✓" if story_on else "剧情对话：跳过"
	story_btn.modulate = Color("9be7ff") if story_on else Color("98a4b8")
	story_btn.pressed.connect(_on_toggle_story_auto_play)
	diff_row.add_child(story_btn)

	var diff_desc := _make_label("当前难度效果：%s" % String(active_diff.get("desc", "")), 12)
	diff_desc.modulate = diff_accent
	diff_col.add_child(diff_desc)

	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	overlay_card.add_child(grid)

	var years_list: Array = STAGE_CATALOG_SCRIPT.get_years()
	for cfg_var in years_list:
		var cfg: Dictionary = cfg_var
		var y := int(cfg["year"])
		var playable := bool(cfg["playable"])
		var cleared := bool(progression.call("is_year_cleared", y))
		var dur_str := String(STAGE_CATALOG_SCRIPT.format_duration(float(cfg["duration"])))
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(146, 38)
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
	detail_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.07, 0.12, 0.95), accent, 12))
	overlay_card.add_child(detail_box)

	var detail_col := VBoxContainer.new()
	detail_col.add_theme_constant_override("separation", 4)
	detail_box.add_child(detail_col)

	var boss_dict: Dictionary = current_stage.get("boss", {})
	var boss_name := String(boss_dict.get("name", "待定"))
	var stage_heading := _make_label("%s  [%s]  ｜  关底首领：%s" % [current_stage["title"], current_stage["status_tag"], boss_name], 17)
	stage_heading.modulate = accent
	detail_col.add_child(stage_heading)

	var terrain_line := _make_label("主动身法：[Space/右键] 踏雪瞬步 & 刹那见切  ｜  双途共鸣奥义 + 暗灭遗匣 + 锁链试炼阵  ｜  特色地形：%s" % String(current_stage.get("terrain_label", "")), 13)
	terrain_line.modulate = Color("9be4ff")
	detail_col.add_child(terrain_line)

	var stage_desc := _make_label(String(current_stage["summary"]), 13)
	stage_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stage_desc.modulate = Color("d4e2f4")
	detail_col.add_child(stage_desc)

	var start_btn := Button.new()
	start_btn.custom_minimum_size = Vector2(0, 42)
	if bool(current_stage["playable"]):
		start_btn.text = "踏入战场｜以【%s】难度挑战「%s」" % [active_diff["name"], String(current_stage["title"])]
		start_btn.pressed.connect(Callable(self, "_start_run").bind(selected_year, true))
	else:
		start_btn.text = "该年份原著事件与首领待细化（当前可游玩第 1 / 2 / 3 / 5 / 18 年）"
		start_btn.disabled = true
	overlay_card.add_child(start_btn)
	queue_redraw()


func _on_select_difficulty_title(diff_id: String) -> void:
	progression.call("set_difficulty", diff_id)
	_update_hud()
	_show_start_screen()


func _on_toggle_story_auto_play() -> void:
	var cur := bool(progression.get("story_auto_play"))
	progression.call("set_story_auto_play", not cur)
	_show_start_screen()


func _show_character_gallery() -> void:
	state = RunState.TITLE
	_clear_overlay()
	overlay_panel.custom_minimum_size = Vector2(1060, 0)

	var header := HBoxContainer.new()
	overlay_card.add_child(header)
	var title := _make_label("📖《魔王奶爸》小说登场人物形象档案（支持按角色单独调整）", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.modulate = Color("f2f7ff")
	header.add_child(title)

	var back_btn := Button.new()
	back_btn.text = "返回十八年编年选关"
	back_btn.custom_minimum_size = Vector2(190, 36)
	back_btn.pressed.connect(_show_start_screen)
	header.add_child(back_btn)

	var sub := _make_label("题材依据：盘古混沌小说《魔王奶爸》（不含同名日漫设定）。原著未详述五官服饰的角色已标记【待确认/可调】，可逐个指定修改。", 13)
	sub.modulate = Color("9ab4d4")
	overlay_card.add_child(sub)

	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	overlay_card.add_child(grid)

	var profiles: Array = CHARACTER_CATALOG_SCRIPT.get_all_characters()
	var has_nebula := int(progression.call("get_level", "hell_4_nebula")) > 0
	for p_var in profiles:
		var prof: Dictionary = p_var
		var cid := String(prof["id"])
		var accent: Color = prof["accent"]

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(196, 250)
		card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.07, 0.12, 0.96), accent, 9))
		grid.add_child(card)

		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		card.add_child(col)

		var port_center := CenterContainer.new()
		col.add_child(port_center)
		var portrait := CHARACTER_PORTRAIT_SCRIPT.new() as Control
		portrait.call("configure", cid, "calm", true, Vector2(96, 110), false, has_nebula)
		port_center.add_child(portrait)

		var name_lbl := _make_label(String(prof["name"]), 15)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.modulate = accent
		col.add_child(name_lbl)

		var verify_str := String(prof["verify_tag"])
		var v_lbl := _make_label(verify_str, 11)
		v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v_lbl.modulate = Color("7ae6a8") if verify_str.find("核心已核实") >= 0 else Color("ffd478")
		col.add_child(v_lbl)

		var lore_lbl := _make_label(String(prof["lore_note"]), 11)
		lore_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lore_lbl.modulate = Color("c2d2e8")
		col.add_child(lore_lbl)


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


func _start_run(year_num: int = -1, with_story: Variant = null) -> void:
	if year_num >= 1:
		selected_year = year_num
	var candidate_stage: Dictionary = STAGE_CATALOG_SCRIPT.get_year_config(selected_year)
	if not bool(candidate_stage["playable"]):
		selected_year = 1
		candidate_stage = STAGE_CATALOG_SCRIPT.get_year_config(1)
	current_stage = candidate_stage
	stage_duration = float(current_stage.get("duration", 150.0))

	if typeof(with_story) == TYPE_BOOL:
		run_story_active = bool(with_story) and bool(progression.get("story_auto_play"))
	else:
		run_story_active = (DisplayServer.get_name() != "headless") and bool(progression.get("story_auto_play"))

	story_intro_shown = false
	story_mid_shown = false
	story_pre_boss_shown = false
	story_victory_shown = false
	pending_victory_bonus_xp = 0
	dialogue_root.visible = false

	_restore_time_scale()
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
	combo_count = 0
	max_combo = 0
	combo_timer = 0.0
	resonance_blast_count = 0
	resonance_bark_shown = false
	banter_timer = 0.0
	rerolls_left = 2
	relic_chests.clear()
	relic_chests_opened = 0
	active_trial.clear()
	trial_next_time = 24.0
	trials_completed = 0
	trial_bonus_essence = 0
	field_pickups.clear()
	pickup_spawn_timer = 19.0
	pickup_toggle_idx = 0
	wave_surges_triggered = 0
	wave_alert_timer = 0.0
	triggered_wave_indices.clear()
	if combo_panel != null:
		combo_panel.visible = false
	if banter_panel != null:
		banter_panel.visible = false
	if wave_alert_panel != null:
		wave_alert_panel.visible = false
	if build_dock_panel != null:
		build_dock_panel.visible = true
	camera_shake = 0.0
	camera_kick_offset = Vector2.ZERO
	hurt_vignette_alpha = 0.0
	_apply_hurt_frame_alpha(0.0)
	spawned_elite_indices.clear()
	current_upgrade_choices.clear()

	var mods: Dictionary = progression.call("build_player_modifiers")
	player.reset_for_run(mods)
	player.set_stage_year(selected_year)
	player.controls_enabled = true
	_build_stage_terrain()
	overlay.visible = false
	if sound_manager != null:
		sound_manager.call("start_bgm")
	_refresh_build_dock()
	_update_hud()
	queue_redraw()

	# Start-of-Year Intro Story Dialogue Trigger
	if run_story_active and not story_intro_shown:
		story_intro_shown = true
		_start_story_beat("intro")


func _build_stage_terrain() -> void:
	terrain_zones.clear()
	ground_decor.clear()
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
		if pillar.has_signal("resonance_triggered"):
			pillar.connect("resonance_triggered", Callable(self, "_on_pillar_resonance_triggered"))

	# Deterministic thematic ground details across the arena
	var rng := RandomNumberGenerator.new()
	rng.seed = 20270100 + selected_year * 97
	var decor_kind := "ice_crack"
	match theme:
		"sand_cavern":
			decor_kind = "sand_slab"
		"wailing_ridge":
			decor_kind = "rune_tile"
		"snow_peak":
			decor_kind = "sword_relic"
		"doomsday_altar":
			decor_kind = "altar_arc"
	for _i in range(28):
		ground_decor.append({
			"pos": Vector2(rng.randf_range(-860.0, 860.0), rng.randf_range(-560.0, 560.0)),
			"rot": rng.randf_range(0.0, TAU),
			"size": rng.randf_range(26.0, 54.0),
			"kind": decor_kind,
		})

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

	var diff_cfg := _get_difficulty_cfg()
	var rift_dmg := maxi(int(round(1.0 * float(diff_cfg.get("enemy_damage_mult", 1.0)))), 1)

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
					player.take_damage(rift_dmg)
				for candidate in get_tree().get_nodes_in_group("enemies"):
					var e := candidate as Node2D
					if e != null and e.global_position.distance_squared_to(zpos) <= zr_sq:
						e.call("take_damage", 4, Vector2.ZERO, "curse_blast")
			tz["timer"] = t
			terrain_zones[i] = tz


func _spawn_stage_boss() -> void:
	boss_spawned = true
	var boss_cfg: Dictionary = current_stage.get("boss", {})
	var diff_cfg := _get_difficulty_cfg()
	var boss := ENEMY_SCENE.instantiate() as PrototypeEnemy
	add_child(boss)
	var angle := 0.22
	var pos := player.global_position + Vector2.from_angle(angle) * 290.0
	boss.global_position = Vector2(clampf(pos.x, -780.0, 780.0), clampf(pos.y, -480.0, 480.0))
	boss.configure_as_boss(
		player,
		boss_cfg,
		float(diff_cfg.get("enemy_hp_mult", 1.0)),
		float(diff_cfg.get("enemy_damage_mult", 1.0)),
		float(diff_cfg.get("enemy_speed_mult", 1.0))
	)
	boss.damaged.connect(_on_enemy_damaged)
	boss.curse_exploded.connect(_on_curse_exploded)
	boss.boss_health_changed.connect(_on_boss_health_changed)
	boss.boss_enraged.connect(_on_boss_enraged)
	boss.defeated.connect(_on_stage_boss_defeated)
	active_boss = boss

	boss_bar_panel.visible = true
	boss_bar_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.11, 0.06, 0.12, 0.94), Color("ff5c7c"), 12))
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


func _on_pillar_resonance_triggered(world_pos: Vector2, theme: String, radius: float) -> void:
	resonance_blast_count += 1
	var col := Color("78dcff")
	var title_str := "✦ 寒霜剑鸣！"
	var dmg := 6
	var kb := 195.0
	match theme:
		"sand_cavern":
			col = Color("ff8e42")
			title_str = "✦ 熔脉震爆！"
			dmg = 8
			kb = 250.0
		"wailing_ridge":
			col = Color("c978ff")
			title_str = "✦ 断碑怨鸣！"
			dmg = 8
			kb = 210.0
		"snow_peak":
			col = Color("ffe082")
			title_str = "✦ 剑冢齐鸣！"
			dmg = 8
			kb = 220.0
		"doomsday_altar":
			col = Color("ff4f7b")
			title_str = "✦ 神坛裂震！"
			dmg = 9
			kb = 240.0

	defeat_effects.append({
		"pos": world_pos,
		"timer": 0.40,
		"duration": 0.40,
		"max_radius": radius,
		"color": col,
	})
	for i in range(6):
		var a := TAU * float(i) / 6.0 + 0.25
		slash_effects.append({
			"pos": world_pos + Vector2.from_angle(a) * 34.0,
			"angle": a,
			"length": 42.0,
			"width": 5.5,
			"color": col,
			"cross": false,
			"timer": 0.22,
			"duration": 0.22,
		})
	floating_texts.append({
		"pos": world_pos + Vector2(0, -34),
		"vel": Vector2(0, -32),
		"text": title_str,
		"color": col,
		"size": 19,
		"timer": 0.95,
		"duration": 0.95,
	})
	add_camera_shake(5.2)
	_trigger_hit_stop(2, 0.28)
	if sound_manager != null:
		sound_manager.call("play_sfx", "resonance", 1.0, -2.5, 0.05)
	if not resonance_bark_shown:
		resonance_bark_shown = true
		_show_battle_banter("resonance")

	var r_sq := radius * radius
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate):
			continue
		var enemy := candidate as Node2D
		if enemy == null or enemy.global_position.distance_squared_to(world_pos) > r_sq:
			continue
		var push_dir := world_pos.direction_to(enemy.global_position)
		if push_dir.length_squared() < 0.001:
			push_dir = Vector2.RIGHT
		if theme == "ice_city" or theme == "snow_peak":
			enemy.call("apply_entangle", 2.2, 0.48)
		elif theme == "wailing_ridge" or theme == "doomsday_altar":
			enemy.call("apply_nebula_curse", 4.5, 6)
		enemy.call("take_damage", dmg, push_dir * kb, "resonance")


func _on_boss_enraged(boss_name: String) -> void:
	add_camera_shake(9.5)
	_trigger_hit_stop(3, 0.22)
	if sound_manager != null:
		sound_manager.call("play_sfx", "warning", 0.92, -2.0, 0.05)
	_show_battle_banter("boss_rage")
	boss_bar_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.18, 0.05, 0.10, 0.96), Color("ff2e58"), 12))
	if is_instance_valid(active_boss):
		defeat_effects.append({
			"pos": active_boss.global_position,
			"timer": 0.45,
			"duration": 0.45,
			"max_radius": 96.0,
			"color": Color("ff3b66"),
		})
	floating_texts.append({
		"pos": player.global_position + Vector2(0, -64),
		"vel": Vector2(0, -22),
		"text": "⚡ %s 魔威暴走·二阶段！" % boss_name,
		"color": Color("ff6e8e"),
		"size": 22,
		"timer": 1.9,
		"duration": 1.9,
	})


func _on_boss_health_changed(current: int, maximum: int, boss_name: String) -> void:
	var rage_tag := " [狂暴]" if (is_instance_valid(active_boss) and bool(active_boss.get("boss_phase_two"))) else ""
	boss_name_label.text = "⚔ %s%s  (%d / %d)" % [boss_name, rage_tag, maxi(current, 0), maximum]
	boss_hp_bar.max_value = float(maxi(maximum, 1))
	boss_hp_bar.value = float(maxi(current, 0))


func _on_stage_boss_defeated(world_position: Vector2, value: int, _is_elite: bool) -> void:
	defeated_count += 1
	player.on_enemy_killed()
	if sound_manager != null:
		sound_manager.call("play_sfx", "evolution", 1.0, -2.0, 0.0)
	_spawn_shatter_and_scar(world_position, Color("ffe078"), 10, 38.0)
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
		if run_story_active and not story_victory_shown:
			story_victory_shown = true
			pending_victory_bonus_xp = value
			if _start_story_beat("victory"):
				return
		_end_run(true, value)


func _pause_run() -> void:
	_restore_time_scale()
	state = RunState.PAUSED
	get_tree().paused = true
	overlay_panel.custom_minimum_size = Vector2(480, 0)
	_show_simple_overlay(
		"暂停｜%s" % String(current_stage.get("title", "第 1 年")),
		"带着小面包稍作休整。",
		[
			{"label": "继续战斗", "action": _resume_run},
			{"label": "重新开始本年", "action": Callable(self, "_start_run").bind(selected_year, true)},
			{"label": "返回编年 / 双途天赋", "action": _return_to_title},
		]
	)


func _return_to_title() -> void:
	_restore_time_scale()
	_get_tree_unpause()
	_clear_run_objects()
	boss_bar_panel.visible = false
	if combo_panel != null:
		combo_panel.visible = false
	if banter_panel != null:
		banter_panel.visible = false
	if wave_alert_panel != null:
		wave_alert_panel.visible = false
	if build_dock_panel != null:
		build_dock_panel.visible = false
	if sound_manager != null:
		sound_manager.call("stop_bgm")
	dialogue_root.visible = false
	player.controls_enabled = false
	player.reset_for_run()
	_show_start_screen()


func _resume_run() -> void:
	_get_tree_unpause()
	state = RunState.PLAYING
	overlay.visible = false


func _end_run(won: bool, _bonus_xp: int = 0) -> void:
	_restore_time_scale()
	state = RunState.ENDED
	last_run_won = won
	last_run_diff_cfg = _get_difficulty_cfg().duplicate()
	player.controls_enabled = false
	boss_bar_panel.visible = false
	if combo_panel != null:
		combo_panel.visible = false
	if banter_panel != null:
		banter_panel.visible = false
	if wave_alert_panel != null:
		wave_alert_panel.visible = false
	if build_dock_panel != null:
		build_dock_panel.visible = false
	if sound_manager != null:
		sound_manager.call("stop_bgm")
		sound_manager.call("play_sfx", "evolution" if won else "hurt", 1.0, -3.0, 0.0)
	dialogue_root.visible = false
	get_tree().paused = true

	var boss_dict: Dictionary = current_stage.get("boss", {})
	var clear_bonus := int(boss_dict.get("clear_essence", 4)) + trial_bonus_essence
	last_run_earned_essence = int(progression.call("record_run_result", selected_year, won, defeated_count, elapsed, clear_bonus))
	_render_end_screen()


func _render_end_screen() -> void:
	_clear_overlay()
	var won := last_run_won
	var earned := last_run_earned_essence
	var total_essence := int(progression.get("essence"))
	var active_diff := _get_difficulty_cfg()
	var fought_diff := last_run_diff_cfg if not last_run_diff_cfg.is_empty() else active_diff
	var stage_name := String(current_stage.get("title", "第 1 年"))

	var border_col := Color("ffd66b") if won else Color("eb4462")
	var bg_col := Color(0.07, 0.10, 0.16, 0.98) if won else Color(0.12, 0.05, 0.08, 0.98)
	overlay_panel.custom_minimum_size = Vector2(760, 0)
	overlay_panel.add_theme_stylebox_override("panel", _make_panel_style(bg_col, border_col, 18))

	var banner := _make_label(
		"⚔ 斩破首领 · 护她杀出风雪！" if won else "🩸 重伤突围撤离 · 护住小面包暂避锋芒",
		24
	)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.modulate = Color("ffe694") if won else Color("ff7a92")
	overlay_card.add_child(banner)

	var body_row := HBoxContainer.new()
	body_row.add_theme_constant_override("separation", 18)
	overlay_card.add_child(body_row)

	var portrait := CHARACTER_PORTRAIT_SCRIPT.new() as Control
	var has_nebula := player != null and player.nebula_eye_level > 0
	portrait.call("configure", "baichi", "soft" if won else "hurt", true, Vector2(156, 182), false, has_nebula)
	body_row.add_child(portrait)

	var info_col := VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.add_theme_constant_override("separation", 8)
	body_row.add_child(info_col)

	var quote_text := "「……威胁清除了。抓紧披风，我们去下一年。」" if won else "「……咳，还不能倒在这里。小面包还在背上，先撤退点亮天赋或调整难度再战。」"
	var quote_lbl := _make_label(quote_text, 15)
	quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote_lbl.modulate = Color("dcecff") if won else Color("ffd0da")
	info_col.add_child(quote_lbl)

	var survived_str := String(STAGE_CATALOG_SCRIPT.format_duration(elapsed))
	var target_str := String(STAGE_CATALOG_SCRIPT.format_duration(stage_duration))
	var phase_note := "已击败关底首领" if won else ("首领战阶段落败" if boss_spawned else "突围途中生命耗尽")
	var stats_text := "关卡：%s  ｜  本局难度：%s（晶核倍率 ×%.2f）\n战绩：%s  ｜  存活 %s / %s  ｜  击退敌军 %d 名\n结算奖励：✦ 魔血记忆晶核 +%d（当前共持有 %d✦）" % [
		stage_name,
		String(fought_diff["name"]),
		float(fought_diff["essence_mult"]),
		phase_note,
		survived_str,
		target_str,
		defeated_count,
		earned,
		total_essence,
	]
	var stats_lbl := _make_label(stats_text, 14)
	stats_lbl.modulate = Color("c6d8f0")
	info_col.add_child(stats_lbl)

	# Allow adjusting difficulty directly on the Defeat / Result screen before retrying
	var diff_switch_row := HBoxContainer.new()
	diff_switch_row.add_theme_constant_override("separation", 6)
	info_col.add_child(diff_switch_row)
	var sw_lbl := _make_label("下局难度：", 13)
	sw_lbl.modulate = Color("9ab4d4")
	diff_switch_row.add_child(sw_lbl)

	var cur_diff_id := String(active_diff.get("id", "normal"))
	for d_var in PROGRESSION_SCRIPT.get_difficulty_defs():
		var d: Dictionary = d_var
		var did := String(d["id"])
		var b := Button.new()
		b.custom_minimum_size = Vector2(96, 30)
		b.text = ("● " if did == cur_diff_id else "") + String(d["name"])
		if did == cur_diff_id:
			b.modulate = d["accent"]
		b.pressed.connect(Callable(self, "_on_select_difficulty_end").bind(did))
		diff_switch_row.add_child(b)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 10)
	overlay_card.add_child(act_row)

	var talent_btn := Button.new()
	talent_btn.text = "⚔ 双途天赋强化（%d✦）" % total_essence
	talent_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	talent_btn.custom_minimum_size = Vector2(0, 42)
	talent_btn.pressed.connect(_open_talents_from_end)
	act_row.add_child(talent_btn)

	var retry_btn := Button.new()
	retry_btn.text = "↻ 以【%s】再战本年" % String(active_diff["name"])
	retry_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retry_btn.custom_minimum_size = Vector2(0, 42)
	retry_btn.pressed.connect(Callable(self, "_start_run").bind(selected_year, true))
	act_row.add_child(retry_btn)

	var title_btn := Button.new()
	title_btn.text = "返回编年选关"
	title_btn.custom_minimum_size = Vector2(160, 42)
	title_btn.pressed.connect(_return_to_title)
	act_row.add_child(title_btn)


func _on_select_difficulty_end(diff_id: String) -> void:
	progression.call("set_difficulty", diff_id)
	_update_hud()
	_render_end_screen()


func _open_talents_from_end() -> void:
	_get_tree_unpause()
	_clear_run_objects()
	overlay_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.10, 0.16, 0.97), Color(0.42, 0.54, 0.74, 0.9), 18))
	player.controls_enabled = false
	player.reset_for_run()
	_show_talent_screen()


func _open_upgrade(forced_ids: Array[String] = []) -> void:
	_restore_time_scale()
	state = RunState.UPGRADING
	get_tree().paused = true
	if sound_manager != null:
		sound_manager.call("play_sfx", "level_up", 1.0, -3.5, 0.02)
	_render_upgrade_overlay(forced_ids)


func _render_upgrade_overlay(forced_ids: Array[String] = []) -> void:
	_clear_overlay()
	overlay_panel.custom_minimum_size = Vector2(880, 0)
	overlay_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.10, 0.16, 0.97), Color(0.42, 0.54, 0.74, 0.9), 18))

	var heading := _make_label("六剑 × 暗灭觉醒！选择一项强化（等级 %d）" % level, 24)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.modulate = Color("f4f8ff")
	overlay_card.add_child(heading)

	var hint := _make_label("凑齐双途配方可觉醒【★共鸣奥义】｜按键 [1][2][3] 选卡，按 [R] 重随剑意", 14)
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
			var found := false
			for evo_entry in EVOLUTION_POOL:
				if String(evo_entry["id"]) == fid:
					picks.append(evo_entry)
					found = true
					break
			if not found:
				for entry in UPGRADE_POOL:
					if String(entry["id"]) == fid:
						picks.append(entry)
						break
	else:
		var ready_evos := player.get_ready_evolutions()
		for eid in ready_evos:
			for evo_entry in EVOLUTION_POOL:
				if String(evo_entry["id"]) == eid and picks.size() < 2:
					picks.append(evo_entry)
		var pool := UPGRADE_POOL.duplicate()
		pool.shuffle()
		for entry in pool:
			if picks.size() >= 3:
				break
			picks.append(entry)

	current_upgrade_choices.clear()
	for idx in range(picks.size()):
		var choice: Dictionary = picks[idx]
		var up_id := String(choice["id"])
		current_upgrade_choices.append(up_id)
		cards_row.add_child(_build_upgrade_card(choice, idx + 1))

	var bottom_bar := HBoxContainer.new()
	bottom_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_bar.add_theme_constant_override("separation", 16)
	overlay_card.add_child(bottom_bar)

	var reroll_btn := Button.new()
	reroll_btn.custom_minimum_size = Vector2(248, 36)
	reroll_btn.text = "🎲 重随剑意 [R]（剩余 %d 次）" % rerolls_left
	reroll_btn.disabled = rerolls_left <= 0
	reroll_btn.pressed.connect(_reroll_upgrade_choices)
	bottom_bar.add_child(reroll_btn)


func _reroll_upgrade_choices() -> void:
	if state != RunState.UPGRADING or rerolls_left <= 0:
		return
	var prev_ids := current_upgrade_choices.duplicate()
	rerolls_left -= 1
	if sound_manager != null:
		sound_manager.call("play_sfx", "xp_pickup", 1.25, -4.0, 0.0)
	var pool := UPGRADE_POOL.duplicate()
	pool.shuffle()
	var forced: Array[String] = []
	for eid in player.get_ready_evolutions():
		if forced.size() < 1:
			forced.append(eid)
	for entry in pool:
		var cid := String(entry["id"])
		if not prev_ids.has(cid) and not forced.has(cid):
			forced.append(cid)
			if forced.size() >= 3:
				break
	for entry in pool:
		var cid := String(entry["id"])
		if not forced.has(cid) and forced.size() < 3:
			forced.append(cid)
	_render_upgrade_overlay(forced)


func _get_synergy_hint(up_id: String) -> String:
	if player == null:
		return ""
	match up_id:
		"yue_zhi_fei":
			if player.evo_eclipse_active:
				return "★ 已觉醒：虚无噬月"
			return "✦ 共鸣：星云右眼(Lv.%d/2) → 虚无噬月" % player.nebula_eye_level
		"hell_nebula":
			if player.evo_eclipse_active:
				return "★ 已觉醒：虚无噬月"
			return "✦ 共鸣：月之扉(Lv.%d/2) → 虚无噬月" % player.moon_gate_level
		"jian_lian":
			if player.evo_blood_web_active:
				return "★ 已觉醒：血狱剑网"
			return "✦ 共鸣：虫鸣(Lv.%d/2) → 血狱剑网" % player.get_skill_level("chongming")
		"chongming":
			if player.evo_blood_web_active:
				return "★ 已觉醒：血狱剑网"
			return "✦ 共鸣：第四剑·恋(Lv.%d/2) → 血狱剑网" % player.lian_level
		"storm_wider", "storm_stronger":
			if player.evo_black_tempest_active:
				return "★ 已觉醒：黑岚断界"
			return "✦ 共鸣：第五剑·落叶(Lv.%d/2) → 黑岚断界" % player.luoye_level
		"jian_luoye":
			if player.evo_black_tempest_active:
				return "★ 已觉醒：黑岚断界"
			var st := player.get_skill_level("storm_wider") + player.get_skill_level("storm_stronger")
			return "✦ 共鸣：夏岚合计(Lv.%d/3) → 黑岚断界" % st
	return ""


func _build_upgrade_card(choice: Dictionary, slot_num: int) -> PanelContainer:
	var up_id := String(choice["id"])
	var is_evo := bool(choice.get("is_evolution", false))
	var accent: Color = Color("ffd86b") if is_evo else choice["accent"]
	var cur_lv := player.get_skill_level(up_id)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(262, 326)
	var bg_c := Color(0.14, 0.08, 0.14, 0.99) if is_evo else Color(0.06, 0.08, 0.13, 0.98)
	card.add_theme_stylebox_override("panel", _make_panel_style(bg_c, accent, 15))

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)

	var top_meta := HBoxContainer.new()
	col.add_child(top_meta)
	var cat_label := _make_label(String(choice["category"]), 13)
	cat_label.modulate = accent
	cat_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_meta.add_child(cat_label)

	var lv_text := "★超武质变!" if is_evo else ("新习得!" if cur_lv == 0 else ("Lv.%d → Lv.%d" % [cur_lv, cur_lv + 1]))
	var lv_label := _make_label(lv_text, 13)
	lv_label.modulate = Color("ffe082") if (is_evo or cur_lv == 0) else Color("9be7ff")
	top_meta.add_child(lv_label)

	var icon_holder := CenterContainer.new()
	icon_holder.custom_minimum_size = Vector2(0, 76)
	col.add_child(icon_holder)
	var icon := SKILL_ICON_SCRIPT.new() as Control
	icon.call("configure", up_id, choice["accent"], 68.0)
	icon_holder.add_child(icon)

	var name_label := _make_label(String(choice["name"]), 19)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.modulate = Color("fff0a8") if is_evo else Color("f6f9ff")
	col.add_child(name_label)

	var desc_label := _make_label(String(choice["description"]), 13)
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.custom_minimum_size = Vector2(0, 48)
	desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_label.modulate = Color("dce6f5") if is_evo else Color("c5d4e8")
	col.add_child(desc_label)

	var syn_text := "★ 双途合流 · 永久质变形态" if is_evo else _get_synergy_hint(up_id)
	if not syn_text.is_empty():
		var syn_lbl := _make_label(syn_text, 11)
		syn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		syn_lbl.modulate = Color("ffd86b") if (is_evo or syn_text.begins_with("★")) else Color("9be4ff")
		col.add_child(syn_lbl)

	var btn := Button.new()
	btn.text = ("[%d] ★ 觉醒奥义" % slot_num) if is_evo else ("[%d] 选择强化" % slot_num)
	btn.custom_minimum_size = Vector2(0, 38)
	btn.pressed.connect(Callable(self, "_choose_upgrade").bind(up_id))
	col.add_child(btn)

	return card


func _choose_upgrade(upgrade_id: String) -> void:
	player.apply_upgrade(upgrade_id)
	current_upgrade_choices.clear()
	_get_tree_unpause()
	state = RunState.PLAYING
	overlay.visible = false
	_refresh_build_dock()
	_update_hud()


func _show_simple_overlay(heading: String, detail: String, actions: Array[Dictionary]) -> void:
	_clear_overlay()
	overlay_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.10, 0.16, 0.97), Color(0.42, 0.54, 0.74, 0.9), 18))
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
	if get_tree().get_nodes_in_group("enemies").size() >= 44:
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

	var diff_cfg := _get_difficulty_cfg()
	var pressure := clampf(elapsed / maxf(stage_duration, 60.0), 0.0, 1.0)
	var hp_scale := float(current_stage.get("enemy_hp_scale", 1.0)) * float(diff_cfg.get("enemy_hp_mult", 1.0))
	var spd_scale := float(current_stage.get("enemy_speed_scale", 1.0)) * float(diff_cfg.get("enemy_speed_mult", 1.0))
	var dmg_scale := float(diff_cfg.get("enemy_damage_mult", 1.0))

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
			if sound_manager != null:
				sound_manager.call("play_sfx", "warning", 1.05, -3.5, 0.05)
			_show_battle_banter("elite")
			floating_texts.append({
				"pos": enemy.global_position + Vector2(0, -34),
				"vel": Vector2(0, -24),
				"text": "⚠ 十锁悬赏统领来袭！",
				"color": Color("ffd46b"),
				"size": 20,
				"timer": 1.35,
				"duration": 1.35,
			})

	var final_hp := maxi(int(round(float(base_hp) * hp_scale * (1.0 + pressure * 0.35))), 1)
	var final_spd := (base_spd + pressure * 16.0) * spd_scale
	enemy.configure(player, final_spd, final_hp, enemy_type, dmg_scale)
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
	var slash_len := 28.0
	var slash_w := 4.8
	var is_cross := false
	match source_tag:
		"storm":
			num_col = Color("8ceeff")
			spark_col = Color("6bd8ff")
			font_sz = 20
			slash_len = 36.0
			slash_w = 5.6
			is_cross = true
		"chongming":
			num_col = Color("96ffe8")
			spark_col = Color("52f2d0")
			font_sz = 16
			slash_len = 22.0
			slash_w = 3.8
		"lian":
			num_col = Color("f8a6e8")
			spark_col = Color("f068d0")
			font_sz = 15
			slash_len = 24.0
			slash_w = 3.4
			is_cross = true
		"luoye":
			num_col = Color("d2ff96")
			spark_col = Color("b6f478")
			font_sz = 18
			slash_len = 32.0
			slash_w = 4.6
		"moon":
			num_col = Color("e4f4ff")
			spark_col = Color("9ed4ff")
			font_sz = 22
			slash_len = 46.0
			slash_w = 7.2
			is_cross = true
		"curse_blast":
			num_col = Color("ff80b5")
			spark_col = Color("ff2e6e")
			font_sz = 20
			slash_len = 38.0
			slash_w = 6.2
			is_cross = true
		"resonance":
			num_col = Color("ffe69c")
			spark_col = Color("ffd46b")
			font_sz = 20
			slash_len = 38.0
			slash_w = 6.0
			is_cross = true
		"perfect_dodge":
			num_col = Color("fff0a8")
			spark_col = Color("7ef6ff")
			font_sz = 22
			slash_len = 44.0
			slash_w = 6.8
			is_cross = true

	if sound_manager != null and not killed:
		sound_manager.call("play_sfx", "hit", randf_range(0.92, 1.12), -7.5, 0.042)

	# Update Combo Slash Counter
	combo_count += 1
	max_combo = maxi(max_combo, combo_count)
	combo_timer = 3.2
	_refresh_combo_badge()

	# Spawn Directional Angled Sword-Cut Gash
	var hit_vec := Vector2.RIGHT
	if is_instance_valid(player):
		var to_hit := player.global_position.direction_to(world_position)
		if to_hit.length_squared() > 0.001:
			hit_vec = to_hit
	var cut_angle := hit_vec.angle() + randf_range(-0.42, 0.42) + (0.65 if combo_count % 2 == 0 else -0.55)
	slash_effects.append({
		"pos": world_position,
		"angle": cut_angle,
		"length": slash_len * (1.22 if killed else 1.0),
		"width": slash_w * (1.18 if killed else 1.0),
		"color": spark_col,
		"cross": is_cross or killed,
		"timer": 0.17 if not killed else 0.22,
		"duration": 0.17 if not killed else 0.22,
	})

	floating_texts.append({
		"pos": world_position + Vector2(randf_range(-10.0, 10.0), -16.0),
		"vel": Vector2(randf_range(-18.0, 18.0), -48.0),
		"text": "-%d" % amount,
		"color": num_col,
		"size": font_sz,
		"timer": 0.48,
		"duration": 0.48,
	})

	var spark_count := 7 if killed else 4
	for _i in range(spark_count):
		var a := cut_angle + randf_range(-0.9, 0.9)
		spark_particles.append({
			"pos": world_position,
			"vel": Vector2.from_angle(a) * randf_range(105.0, 235.0),
			"color": spark_col,
			"timer": 0.21,
			"duration": 0.21,
		})

	if source_tag == "moon" or source_tag == "curse_blast":
		camera_kick_offset = hit_vec * 4.2
		_trigger_hit_stop(2, 0.26)
	elif killed:
		camera_kick_offset = hit_vec * 2.6
		add_camera_shake(2.0)
	queue_redraw()


func _refresh_combo_badge() -> void:
	if combo_panel == null:
		return
	if combo_count < 2 or state != RunState.PLAYING:
		combo_panel.visible = false
		return
	var rank := "锋芒初露"
	var col := Color("9be7ff")
	if combo_count >= 35:
		rank = "魔剑无双"
		col = Color("ff5c8a")
	elif combo_count >= 18:
		rank = "剑势如虹"
		col = Color("ffd86b")
	elif combo_count >= 8:
		rank = "疾风连斩"
		col = Color("7ef2c8")
	combo_label.text = "🔥 连斩 x%d · %s" % [combo_count, rank]
	combo_label.modulate = col
	combo_panel.visible = true


func _spawn_shatter_and_scar(world_position: Vector2, col: Color, shard_count: int = 5, scar_len: float = 22.0) -> void:
	var cut_dir := Vector2.from_angle(randf_range(0.0, TAU))
	ground_scars.append({
		"pos": world_position,
		"dir": cut_dir,
		"len": scar_len,
		"color": col,
		"timer": 2.6,
		"duration": 2.6,
	})
	if ground_scars.size() > 28:
		ground_scars.pop_front()
	for _i in range(shard_count):
		var a := randf_range(0.0, TAU)
		shatter_shards.append({
			"pos": world_position,
			"vel": Vector2.from_angle(a) * randf_range(85.0, 195.0),
			"rot": randf_range(0.0, TAU),
			"spin": randf_range(-11.0, 11.0),
			"size": randf_range(4.2, 7.8),
			"color": col,
			"timer": 0.34,
			"duration": 0.34,
		})


func _on_player_damage_taken(amount: int, current: int, maximum: int) -> void:
	hurt_vignette_alpha = 0.68
	add_camera_shake(7.4)
	if sound_manager != null:
		sound_manager.call("play_sfx", "hurt", 1.0, -2.5, 0.05)
	floating_texts.append({
		"pos": player.global_position + Vector2(0, -24),
		"vel": Vector2(0, -54),
		"text": "受伤 -%d" % amount,
		"color": Color("ff4769"),
		"size": 21,
		"timer": 0.65,
		"duration": 0.65,
	})
	for _i in range(8):
		var a := randf_range(0.0, TAU)
		spark_particles.append({
			"pos": player.global_position,
			"vel": Vector2.from_angle(a) * randf_range(110.0, 230.0),
			"color": Color("ff2e55"),
			"timer": 0.26,
			"duration": 0.26,
		})
	if current > 0 and float(current) / float(maxi(maximum, 1)) <= 0.32:
		floating_texts.append({
			"pos": player.global_position + Vector2(0, -44),
			"vel": Vector2(0, -26),
			"text": "⚠ 濒危！注意规避！",
			"color": Color("ff8da1"),
			"size": 17,
			"timer": 0.9,
			"duration": 0.9,
		})


func _apply_hurt_frame_alpha(alpha_val: float) -> void:
	if hurt_border_top == null:
		return
	var col := Color(0.92, 0.12, 0.26, clampf(alpha_val, 0.0, 0.78))
	hurt_border_top.color = col
	hurt_border_bottom.color = col
	hurt_border_left.color = col
	hurt_border_right.color = col


func _on_storm_triggered(origin: Vector2, radius: float, hit_count: int) -> void:
	add_camera_shake(minf(3.8 + float(hit_count) * 0.6, 7.5))
	if sound_manager != null:
		sound_manager.call("play_sfx", "heavy_slash", 1.08, -4.5, 0.08)
	if hit_count >= 2:
		_trigger_hit_stop(2, 0.26)
	for pillar in get_tree().get_nodes_in_group("terrain_pillars"):
		if not is_instance_valid(pillar):
			continue
		var pnode := pillar as Node2D
		if pnode != null:
			var pr := float(pnode.get("pillar_radius")) if pnode.get("pillar_radius") != null else 28.0
			var eff_r := radius + pr + 14.0
			if origin.distance_squared_to(pnode.global_position) <= eff_r * eff_r and pnode.has_method("on_sword_hit"):
				pnode.call("on_sword_hit", origin, "storm")


func _on_enemy_defeated(world_position: Vector2, value: int, is_elite: bool = false) -> void:
	defeated_count += 1
	player.on_enemy_killed()
	if sound_manager != null:
		sound_manager.call("play_sfx", "kill", 0.85 if is_elite else randf_range(0.95, 1.15), -4.5 if is_elite else -6.8, 0.035)
	var orb := ORB_SCRIPT.new() as PrototypeExperienceOrb
	orb.amount = value
	orb.global_position = world_position
	add_child(orb)
	_spawn_shatter_and_scar(world_position, Color("ffd36b") if is_elite else Color("ff5c7c"), 8 if is_elite else 5, 30.0 if is_elite else 20.0)
	defeat_effects.append({
		"pos": world_position,
		"timer": 0.34 if is_elite else 0.26,
		"duration": 0.34 if is_elite else 0.26,
		"max_radius": 52.0 if is_elite else 28.0,
		"color": Color("ffd36b") if is_elite else Color("ffdba4"),
	})
	if is_elite:
		add_camera_shake(7.5)
		_trigger_hit_stop(3, 0.22)
		_spawn_relic_chest(world_position)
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
	low_hp_pulse_phase += delta * 5.8
	if hurt_vignette_alpha > 0.0:
		hurt_vignette_alpha = move_toward(hurt_vignette_alpha, 0.0, 1.35 * delta)
	var danger_pulse := 0.0
	if state == RunState.PLAYING and is_instance_valid(player) and player.health > 0:
		if float(player.health) / float(maxi(player.max_health, 1)) <= 0.32:
			danger_pulse = 0.16 + 0.12 * (0.5 + 0.5 * sin(low_hp_pulse_phase))
	_apply_hurt_frame_alpha(maxf(hurt_vignette_alpha, danger_pulse))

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
		camera_kick_offset = camera_kick_offset.move_toward(Vector2.ZERO, 32.0 * delta)
		if (camera_shake > 0.05 or camera_kick_offset.length_squared() > 0.04) and state == RunState.PLAYING:
			player_camera.offset = camera_kick_offset + Vector2(randf_range(-camera_shake, camera_shake), randf_range(-camera_shake, camera_shake))
			camera_shake = move_toward(camera_shake, 0.0, 26.0 * delta)
		else:
			player_camera.offset = Vector2.ZERO
			camera_shake = 0.0

	if combo_timer > 0.0 and state == RunState.PLAYING:
		combo_timer = maxf(combo_timer - delta, 0.0)
		if combo_timer <= 0.0:
			combo_count = 0
			_refresh_combo_badge()

	if banter_timer > 0.0 and state == RunState.PLAYING:
		banter_timer = maxf(banter_timer - delta, 0.0)
		if banter_panel != null:
			banter_panel.modulate.a = clampf(banter_timer / 0.45, 0.0, 1.0)
			if banter_timer <= 0.0:
				banter_panel.visible = false

	if wave_alert_timer > 0.0 and state == RunState.PLAYING:
		wave_alert_timer = maxf(wave_alert_timer - delta, 0.0)
		if wave_alert_panel != null:
			wave_alert_panel.position.y = 124.0 if (boss_bar_panel != null and boss_bar_panel.visible) else 66.0
			wave_alert_panel.modulate.a = clampf(wave_alert_timer / 0.4, 0.0, 1.0)
			if wave_alert_timer <= 0.0:
				wave_alert_panel.visible = false

	if not slash_effects.is_empty():
		var next_sl: Array[Dictionary] = []
		for sl in slash_effects:
			var t := float(sl["timer"]) - delta
			if t > 0.0:
				sl["timer"] = t
				next_sl.append(sl)
		slash_effects = next_sl

	if not shatter_shards.is_empty():
		var next_sh: Array[Dictionary] = []
		for sh in shatter_shards:
			var t := float(sh["timer"]) - delta
			if t > 0.0:
				sh["timer"] = t
				sh["pos"] = Vector2(sh["pos"]) + Vector2(sh["vel"]) * delta
				sh["vel"] = Vector2(sh["vel"]).move_toward(Vector2.ZERO, 420.0 * delta)
				sh["rot"] = float(sh["rot"]) + float(sh["spin"]) * delta
				next_sh.append(sh)
		shatter_shards = next_sh

	if not ground_scars.is_empty():
		var next_sc: Array[Dictionary] = []
		for sc in ground_scars:
			var t := float(sc["timer"]) - delta
			if t > 0.0:
				sc["timer"] = t
				next_sc.append(sc)
		ground_scars = next_sc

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
			if sound_manager != null:
				sound_manager.call("play_xp_pickup")
			experience += orb.amount
			if experience >= experience_to_next:
				experience -= experience_to_next
				level += 1
				experience_to_next += 2
				_open_upgrade()
				return
		elif orb.force_vacuum:
			orb.global_position = orb.global_position.move_toward(player.global_position, 780.0 * delta)
		elif dist_sq <= magnet_sq:
			orb.global_position = orb.global_position.move_toward(player.global_position, ORB_PULL_SPEED * delta)


func _on_health_changed(_current: int, _maximum: int) -> void:
	_update_hud()
	if player.health <= 0 and state == RunState.PLAYING:
		_end_run(false)


func _update_hud() -> void:
	if not is_instance_valid(player) or not is_instance_valid(time_label):
		return
	var diff_cfg := _get_difficulty_cfg()
	stage_label.text = "%s [%s]" % [String(current_stage.get("title", "第 1 年")), String(diff_cfg.get("short", "普通"))]
	stage_label.modulate = current_stage.get("accent_color", Color("82d4ff"))
	if boss_spawned:
		time_label.text = "⚔ 首领决战"
		time_label.modulate = Color("ff7c96")
	else:
		var remaining := maxi(ceili(stage_duration - elapsed), 0)
		time_label.text = "时间 %02d:%02d" % [int(remaining / 60), remaining % 60]
		time_label.modulate = Color.WHITE
	health_label.text = "生命 %d/%d" % [player.health, player.max_health]
	health_label.modulate = Color("ff6e7f") if float(player.health) / float(maxi(player.max_health, 1)) <= 0.32 else Color.WHITE
	level_label.text = "等级 %d（%d/%d）" % [level, experience, experience_to_next]
	score_label.text = "击退 %d" % defeated_count
	if player.storm_skill_timer <= 0.0:
		storm_label.text = "夏岚 就绪"
		storm_label.modulate = Color("8de3ff")
	else:
		storm_label.text = "夏岚 %.1f秒" % player.storm_skill_timer
		storm_label.modulate = Color("ffd584")
	if dash_status_label != null:
		if player.dash_cooldown_timer <= 0.0:
			dash_status_label.text = "⚡[Space]瞬步 就绪"
			dash_status_label.modulate = Color("7ef6ff")
		else:
			dash_status_label.text = "⚡瞬步 %.1fs" % player.dash_cooldown_timer
			dash_status_label.modulate = Color("9ab4d4")


func _on_toggle_mute() -> void:
	if sound_manager == null:
		return
	var is_muted := bool(sound_manager.call("toggle_mute"))
	if mute_btn != null:
		mute_btn.text = "🔇 静音 [M]" if is_muted else "🔊 音效 [M]"


func _refresh_build_dock() -> void:
	if build_dock_row == null or not is_instance_valid(player):
		return
	for child in build_dock_row.get_children():
		if child != dash_status_label:
			child.free()

	# Display awakened Dual-Track Evolutions first in bright gold, then active learned skills
	var evo_badges := [
		{"id": "evo_eclipse", "short": "★噬月", "accent": Color("ff3d7f")},
		{"id": "evo_blood_web", "short": "★血网", "accent": Color("ff529a")},
		{"id": "evo_black_tempest", "short": "★黑岚", "accent": Color("ff8c42")},
	]
	for eb in evo_badges:
		var eid := String(eb["id"])
		if player.is_evolution_unlocked(eid):
			var slot := HBoxContainer.new()
			slot.add_theme_constant_override("separation", 3)
			var ic := SKILL_ICON_SCRIPT.new() as Control
			ic.call("configure", eid, eb["accent"], 26.0)
			slot.add_child(ic)
			var lb := _make_label(String(eb["short"]), 12)
			lb.modulate = Color("ffe082")
			slot.add_child(lb)
			build_dock_row.add_child(slot)

	var tracked_skills := [
		{"id": "anmie_damage", "accent": Color("ef3e5b")},
		{"id": "jian_shang", "accent": Color("b8e7ff")},
		{"id": "chongming", "accent": Color("4ce8c8")},
		{"id": "storm_wider", "accent": Color("58bfff")},
		{"id": "jian_lian", "accent": Color("f472d0")},
		{"id": "jian_luoye", "accent": Color("b6f478")},
		{"id": "yue_zhi_fei", "accent": Color("d6ecff")},
		{"id": "hell_nebula", "accent": Color("df58ff")},
		{"id": "hell_minion", "accent": Color("9b6bff")},
		{"id": "snow_step", "accent": Color("82e6f5")},
	]
	var shown := 0
	for sk in tracked_skills:
		if shown >= 7:
			break
		var sid := String(sk["id"])
		var lv := player.get_skill_level(sid)
		if sid == "storm_wider":
			lv = player.get_skill_level("storm_wider") + player.get_skill_level("storm_stronger") - 1
		if lv <= 0:
			continue
		shown += 1
		var slot := HBoxContainer.new()
		slot.add_theme_constant_override("separation", 2)
		var ic := SKILL_ICON_SCRIPT.new() as Control
		ic.call("configure", sid, sk["accent"], 24.0)
		slot.add_child(ic)
		var lb := _make_label("L%d" % lv, 11)
		lb.modulate = Color("dce8fa")
		slot.add_child(lb)
		build_dock_row.add_child(slot)


func _on_player_sword_fired(kind: String) -> void:
	if sound_manager == null:
		return
	if kind == "eclipse_gate" or kind == "moon_gate":
		sound_manager.call("play_sfx", "heavy_slash", 0.96 if kind == "eclipse_gate" else 1.06, -4.2, 0.08)
	else:
		sound_manager.call("play_sfx", "slash", randf_range(0.94, 1.10), -7.8, 0.07)


func _on_player_dash_executed(_world_pos: Vector2, _dir: Vector2) -> void:
	if sound_manager != null:
		sound_manager.call("play_sfx", "dash", randf_range(0.96, 1.06), -4.5, 0.04)
	_update_hud()


func _on_player_perfect_dodge(world_pos: Vector2, _hit_count: int) -> void:
	if sound_manager != null:
		sound_manager.call("play_sfx", "perfect_dodge", 1.0, -1.8, 0.02)
	add_camera_shake(6.2)
	_trigger_hit_stop(3, 0.20)
	defeat_effects.append({
		"pos": world_pos,
		"timer": 0.34,
		"duration": 0.34,
		"max_radius": 136.0,
		"color": Color("7ef6ff"),
	})
	for i in range(4):
		slash_effects.append({
			"pos": world_pos,
			"angle": float(i) * PI * 0.25 + 0.2,
			"length": 54.0,
			"width": 6.4,
			"color": Color("ff4d79") if i % 2 == 0 else Color("7ef6ff"),
			"cross": false,
			"timer": 0.24,
			"duration": 0.24,
		})
	var bonus_orb := ORB_SCRIPT.new() as PrototypeExperienceOrb
	bonus_orb.amount = 3
	bonus_orb.force_vacuum = true
	bonus_orb.global_position = world_pos + Vector2(0, -18)
	add_child(bonus_orb)
	floating_texts.append({
		"pos": world_pos + Vector2(0, -36),
		"vel": Vector2(0, -34),
		"text": "⚡ 刹那见切！冷却返还 + 反击破弹！",
		"color": Color("7ef6ff"),
		"size": 20,
		"timer": 1.15,
		"duration": 1.15,
	})


func _on_player_evolution_awakened(evo_id: String) -> void:
	if sound_manager != null:
		sound_manager.call("play_sfx", "evolution", 1.0, -1.5, 0.0)
	add_camera_shake(9.0)
	_show_battle_banter("evolution")
	var evo_title := "双途共鸣奥义"
	for entry in EVOLUTION_POOL:
		if String(entry["id"]) == evo_id:
			evo_title = String(entry["name"])
			break
	defeat_effects.append({
		"pos": player.global_position,
		"timer": 0.50,
		"duration": 0.50,
		"max_radius": 148.0,
		"color": Color("ffd86b"),
	})
	floating_texts.append({
		"pos": player.global_position + Vector2(0, -54),
		"vel": Vector2(0, -24),
		"text": "★ 双途觉醒：%s！" % evo_title,
		"color": Color("ffe680"),
		"size": 23,
		"timer": 1.85,
		"duration": 1.85,
	})
	_refresh_build_dock()


func _on_eclipse_blast_requested(world_pos: Vector2, blast_dmg: int) -> void:
	if sound_manager != null:
		sound_manager.call("play_sfx", "resonance", 0.86, -3.5, 0.06)
	defeat_effects.append({
		"pos": world_pos,
		"timer": 0.38,
		"duration": 0.38,
		"max_radius": 118.0,
		"color": Color("ff2e78"),
	})
	add_camera_shake(4.8)
	var r_sq := 118.0 * 118.0
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate):
			continue
		var enemy := candidate as Node2D
		if enemy != null and enemy.global_position.distance_squared_to(world_pos) <= r_sq:
			var pull_in := enemy.global_position.direction_to(world_pos) * 140.0
			enemy.call("take_damage", blast_dmg, pull_in, "curse_blast")


func _check_wave_surges() -> void:
	if boss_spawned:
		return
	var wave_times := [34.0, 82.0, 145.0, 220.0, 310.0, 420.0]
	for idx in range(wave_times.size()):
		var wt := float(wave_times[idx])
		if wt >= stage_duration - 14.0:
			continue
		if triggered_wave_indices.has(idx):
			continue
		if elapsed >= wt:
			triggered_wave_indices[idx] = true
			var kind := "encirclement" if idx % 2 == 0 else "charger_pack"
			_trigger_wave_surge(kind)


func _trigger_wave_surge(surge_kind: String = "encirclement") -> void:
	if not is_instance_valid(player):
		return
	wave_surges_triggered += 1
	if sound_manager != null:
		sound_manager.call("play_sfx", "warning", 1.12, -2.5, 0.05)
	_show_battle_banter("wave_surge")
	if surge_kind == "charger_pack":
		if wave_alert_panel != null:
			wave_alert_label.text = "⚠ 猎杀突袭队逼近！看准地面红色预警线【踏雪瞬步】反击！"
			wave_alert_panel.visible = true
			wave_alert_timer = 3.2
		var base_a := randf_range(0.0, TAU)
		var flank_center := player.global_position + Vector2.from_angle(base_a) * 320.0
		var perp := Vector2.from_angle(base_a).orthogonal()
		for i in range(4):
			var sp := flank_center + perp * (float(i) - 1.5) * 48.0
			sp = Vector2(clampf(sp.x, -880.0, 880.0), clampf(sp.y, -580.0, 580.0))
			var wolf := _spawn_specific_enemy(PrototypeEnemy.Archetype.BEAST_CHARGER, sp)
			if wolf != null:
				wolf.dash_cooldown_timer = 0.08
	else:
		if wave_alert_panel != null:
			wave_alert_label.text = "⚠ 群狼合围！360° 包围圈收紧，杀开缺口夺取星芒磁吸核！"
			wave_alert_panel.visible = true
			wave_alert_timer = 3.2
		for i in range(8):
			var a := TAU * float(i) / 8.0 + 0.2
			var sp := player.global_position + Vector2.from_angle(a) * 340.0
			sp = Vector2(clampf(sp.x, -885.0, 885.0), clampf(sp.y, -585.0, 585.0))
			var etype := PrototypeEnemy.Archetype.BEAST_CHARGER if i % 3 == 0 else PrototypeEnemy.Archetype.ASSASSIN
			_spawn_specific_enemy(etype, sp)
	_spawn_field_pickup("magnet_star")


func _spawn_relic_chest(world_pos: Vector2) -> void:
	var clamped := Vector2(clampf(world_pos.x, -850.0, 850.0), clampf(world_pos.y, -550.0, 550.0))
	relic_chests.append({"pos": clamped})
	floating_texts.append({
		"pos": clamped + Vector2(0, -28),
		"vel": Vector2(0, -22),
		"text": "★ 精英掉落【暗灭遗匣】！",
		"color": Color("ffd86b"),
		"size": 19,
		"timer": 1.4,
		"duration": 1.4,
	})


func _spawn_field_pickup(kind: String = "", custom_pos: Vector2 = Vector2.INF) -> void:
	if field_pickups.size() >= 4 or not is_instance_valid(player):
		return
	var pkind := kind
	if pkind.is_empty():
		pkind = "magnet_star" if pickup_toggle_idx % 2 == 0 else "milk_bread"
		pickup_toggle_idx += 1
	var pos := custom_pos
	if pos == Vector2.INF:
		var ang := randf_range(0.0, TAU)
		pos = player.global_position + Vector2.from_angle(ang) * randf_range(220.0, 360.0)
	pos = Vector2(clampf(pos.x, -840.0, 840.0), clampf(pos.y, -540.0, 540.0))
	field_pickups.append({"pos": pos, "kind": pkind})


func _spawn_chain_trial(custom_pos: Vector2 = Vector2.INF) -> void:
	if not is_instance_valid(player):
		return
	var pos := custom_pos
	if pos == Vector2.INF:
		var ang := randf_range(0.0, TAU)
		pos = player.global_position + Vector2.from_angle(ang) * 260.0
	pos = Vector2(clampf(pos.x, -740.0, 740.0), clampf(pos.y, -440.0, 440.0))
	active_trial = {
		"pos": pos,
		"radius": 106.0,
		"progress": 0.0,
		"time_left": 24.0,
		"guard_timer": 0.8,
		"guards_spawned": 0,
	}
	if sound_manager != null:
		sound_manager.call("play_sfx", "chest", 0.88, -4.5, 0.05)
	_show_battle_banter("trial")
	floating_texts.append({
		"pos": pos + Vector2(0, -42),
		"vel": Vector2(0, -20),
		"text": "⚔ 锁链试炼阵开启！踏入阵心蓄能夺取奖励！",
		"color": Color("ffe28a"),
		"size": 18,
		"timer": 1.6,
		"duration": 1.6,
	})


func _trigger_full_map_magnet() -> int:
	var count := 0
	for candidate in get_tree().get_nodes_in_group("experience_orbs"):
		if not is_instance_valid(candidate):
			continue
		var orb := candidate as PrototypeExperienceOrb
		if orb != null:
			orb.force_vacuum = true
			count += 1
	return count


func _process_battlefield_objectives(delta: float) -> void:
	if not is_instance_valid(player):
		return

	# 1. Periodic Field Pickups
	pickup_spawn_timer -= delta
	if pickup_spawn_timer <= 0.0:
		pickup_spawn_timer = 23.0
		_spawn_field_pickup()

	var next_pickups: Array[Dictionary] = []
	for pk in field_pickups:
		var ppos: Vector2 = pk["pos"]
		if player.global_position.distance_squared_to(ppos) <= 34.0 * 34.0:
			var pkind := String(pk["kind"])
			if sound_manager != null:
				sound_manager.call("play_sfx", "chest", 1.18, -3.5, 0.02)
			if pkind == "magnet_star":
				_trigger_full_map_magnet()
				experience += 2
				floating_texts.append({
					"pos": ppos + Vector2(0, -18),
					"vel": Vector2(0, -34),
					"text": "✦ 星芒磁吸！全场经验汇聚！",
					"color": Color("7ef6ff"),
					"size": 19,
					"timer": 1.1,
					"duration": 1.1,
				})
			else:
				player.heal(3)
				player.speed_boost_timer = 5.0
				floating_texts.append({
					"pos": ppos + Vector2(0, -18),
					"vel": Vector2(0, -34),
					"text": "🍞 温热补给：生命+3 · 疾行5秒！",
					"color": Color("ffa8c2"),
					"size": 19,
					"timer": 1.1,
					"duration": 1.1,
				})
		else:
			next_pickups.append(pk)
	field_pickups = next_pickups

	# 2. Elite Relic Chests (暗灭遗匣)
	var next_chests: Array[Dictionary] = []
	for ch in relic_chests:
		var cpos: Vector2 = ch["pos"]
		if player.global_position.distance_squared_to(cpos) <= 38.0 * 38.0:
			relic_chests_opened += 1
			rerolls_left += 1
			player.heal(3)
			_trigger_full_map_magnet()
			if sound_manager != null:
				sound_manager.call("play_sfx", "chest", 1.0, -2.0, 0.0)
			defeat_effects.append({
				"pos": cpos,
				"timer": 0.42,
				"duration": 0.42,
				"max_radius": 96.0,
				"color": Color("ffd86b"),
			})
			var ready_evos := player.get_ready_evolutions()
			if not ready_evos.is_empty():
				player.apply_upgrade(ready_evos[0])
			else:
				player.apply_upgrade("anmie_damage")
				player.apply_upgrade("jian_shang")
				_refresh_build_dock()
				floating_texts.append({
					"pos": cpos + Vector2(0, -28),
					"vel": Vector2(0, -34),
					"text": "🎁 开启暗灭遗匣：双剑强化 + 全场吸魂 + 重随+1！",
					"color": Color("ffe28a"),
					"size": 20,
					"timer": 1.45,
					"duration": 1.45,
				})
		else:
			next_chests.append(ch)
	relic_chests = next_chests

	# 3. Chain Trial Shrine (锁链试炼阵)
	if active_trial.is_empty():
		if not boss_spawned and elapsed >= trial_next_time and elapsed < stage_duration - 16.0:
			trial_next_time = elapsed + 62.0
			_spawn_chain_trial()
	else:
		var tpos: Vector2 = active_trial["pos"]
		var tr := float(active_trial["radius"])
		var t_left := float(active_trial["time_left"]) - delta
		active_trial["time_left"] = t_left
		if player.global_position.distance_squared_to(tpos) <= tr * tr:
			var prog := float(active_trial["progress"]) + 32.0 * delta
			active_trial["progress"] = prog
			var gt := float(active_trial["guard_timer"]) - delta
			var g_spawned := int(active_trial["guards_spawned"])
			if gt <= 0.0 and g_spawned < 3:
				gt = 1.25
				active_trial["guards_spawned"] = g_spawned + 1
				var ga := TAU * float(g_spawned) / 3.0 + elapsed
				var gp := tpos + Vector2.from_angle(ga) * (tr + 120.0)
				gp = Vector2(clampf(gp.x, -880.0, 880.0), clampf(gp.y, -580.0, 580.0))
				_spawn_specific_enemy(PrototypeEnemy.Archetype.ASSASSIN, gp)
			active_trial["guard_timer"] = gt
			if prog >= 100.0:
				_complete_chain_trial()
				return
		if t_left <= 0.0:
			active_trial.clear()


func _complete_chain_trial() -> void:
	var tpos: Vector2 = active_trial.get("pos", player.global_position)
	active_trial.clear()
	trials_completed += 1
	trial_bonus_essence += 1
	rerolls_left += 1
	player.heal(2)
	_trigger_full_map_magnet()
	if sound_manager != null:
		sound_manager.call("play_sfx", "chest", 1.06, -1.8, 0.0)
	add_camera_shake(7.8)
	defeat_effects.append({
		"pos": tpos,
		"timer": 0.46,
		"duration": 0.46,
		"max_radius": 185.0,
		"color": Color("ffd86b"),
	})
	var blast_sq := 190.0 * 190.0
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate):
			continue
		var enemy := candidate as Node2D
		if enemy != null and enemy.global_position.distance_squared_to(tpos) <= blast_sq:
			enemy.call("take_damage", 16, tpos.direction_to(enemy.global_position) * 260.0, "resonance")
	for pillar in get_tree().get_nodes_in_group("terrain_pillars"):
		if is_instance_valid(pillar) and pillar.has_method("on_sword_hit"):
			pillar.call("on_sword_hit", tpos, "trial")
			break
	floating_texts.append({
		"pos": tpos + Vector2(0, -38),
		"vel": Vector2(0, -28),
		"text": "🏆 锁链试炼突破！奖励强化 + 晶核+1！",
		"color": Color("ffe680"),
		"size": 21,
		"timer": 1.6,
		"duration": 1.6,
	})
	_open_upgrade()


func _clear_run_objects() -> void:
	defeat_effects.clear()
	slash_effects.clear()
	shatter_shards.clear()
	ground_scars.clear()
	ground_decor.clear()
	spark_particles.clear()
	floating_texts.clear()
	terrain_zones.clear()
	relic_chests.clear()
	active_trial.clear()
	field_pickups.clear()
	for group_name in ["enemies", "experience_orbs", "projectiles", "enemy_projectiles", "terrain_pillars", "stage_boss"]:
		for node in get_tree().get_nodes_in_group(group_name):
			node.remove_from_group(group_name)
			node.queue_free()


func _get_tree_unpause() -> void:
	get_tree().paused = false
