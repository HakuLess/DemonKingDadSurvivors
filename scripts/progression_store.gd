extends RefCounted
class_name ProgressionStore

const DEFAULT_SAVE_PATH: String = "user://demon_king_dad_save.json"

const TALENT_DEFS: Array[Dictionary] = [
	# 左路：六剑剑心（人类武技基石）
	{
		"id": "sword_might",
		"track": "six_swords",
		"name": "剑心·破军",
		"desc": "六剑与剑芒基础伤害提升（每级 +15%，奇级保底 +1）",
		"max_level": 5,
		"cost_base": 1,
		"cost_step": 1,
		"icon": "jian_shang",
		"accent": Color("7fd8ff"),
	},
	{
		"id": "sword_haste",
		"track": "six_swords",
		"name": "剑心·流光",
		"desc": "所有六剑与主攻击冷却缩减 +7%/级",
		"max_level": 5,
		"cost_base": 1,
		"cost_step": 1,
		"icon": "chongming",
		"accent": Color("4ce8c8"),
	},
	{
		"id": "bread_aegis",
		"track": "six_swords",
		"name": "奶爸·襁褓护佑",
		"desc": "初始最大生命 +3/级，并每 10 秒自动缓回 1 点生命",
		"max_level": 5,
		"cost_base": 1,
		"cost_step": 1,
		"icon": "guardian_bread",
		"accent": Color("f4a6b8"),
	},
	{
		"id": "snow_agility",
		"track": "six_swords",
		"name": "身法·踏雪行",
		"desc": "移动速度 +6%/级，经验拾取磁吸 +22/级",
		"max_level": 5,
		"cost_base": 1,
		"cost_step": 1,
		"icon": "snow_step",
		"accent": Color("82e6f5"),
	},
	# 右路：暗灭六狱（魔剑哈雷路亚锁链刺体解封）
	{
		"id": "hell_1_arm",
		"track": "anmie_hells",
		"name": "第一狱·贯臂",
		"desc": "锁链刺入臂弯强体：生命 +2/级，剑芒伤害 +1，击退 +22%/级",
		"max_level": 3,
		"cost_base": 1,
		"cost_step": 1,
		"icon": "anmie_damage",
		"accent": Color("ef3e5b"),
	},
	{
		"id": "hell_2_shoulder",
		"track": "anmie_hells",
		"name": "第二狱·贯肩",
		"desc": "锁链刺入肩膀强神：索敌 +45/级，全冷却 -5%/级，磁吸 +30/级",
		"max_level": 3,
		"cost_base": 1,
		"cost_step": 1,
		"icon": "storm_wider",
		"accent": Color("ff7a5c"),
	},
	{
		"id": "hell_3_heart",
		"track": "anmie_hells",
		"name": "第三狱·贯心",
		"desc": "锁链刺入心脏重塑：每击败 13/10/7 名敌人恢复 1 点生命",
		"max_level": 3,
		"cost_base": 2,
		"cost_step": 1,
		"icon": "anmie_damage",
		"accent": Color("ff4d79"),
	},
	{
		"id": "hell_4_nebula",
		"track": "anmie_hells",
		"name": "第四狱·星云右眼",
		"desc": "右眼化红星云：周期性对强敌施加厄运易伤（+45%）与死亡爆破",
		"max_level": 3,
		"cost_base": 2,
		"cost_step": 1,
		"icon": "hell_nebula",
		"accent": Color("d94bff"),
	},
	{
		"id": "hell_5_armor",
		"track": "anmie_hells",
		"name": "第五狱·黑铠魔奴",
		"desc": "锁链贯脊覆黑铠：召唤 1~2 只暗影魔奴自动追猎撕咬敌人",
		"max_level": 2,
		"cost_base": 3,
		"cost_step": 2,
		"icon": "hell_minion",
		"accent": Color("9b6bff"),
	},
	{
		"id": "hell_6_void",
		"track": "anmie_hells",
		"name": "第六狱·黑炎虚无",
		"desc": "暗灭终极魔化：主剑芒化为宽幅黑炎虚无巨剑波，伤害 +2 穿透 +2",
		"max_level": 1,
		"cost_base": 4,
		"cost_step": 0,
		"icon": "anmie_damage",
		"accent": Color("ff2e63"),
	},
]

var save_path: String = DEFAULT_SAVE_PATH
var persistence_enabled: bool = true
var essence: int = 4
var total_spent: int = 0
var cleared_years: Dictionary = {}
var talents: Dictionary = {}


func _init(enable_disk: bool = true, custom_path: String = DEFAULT_SAVE_PATH) -> void:
	persistence_enabled = enable_disk
	save_path = custom_path
	_reset_defaults()
	if persistence_enabled:
		load_from_disk()


func _reset_defaults() -> void:
	essence = 4
	total_spent = 0
	cleared_years = {}
	talents = {}
	for def in TALENT_DEFS:
		talents[String(def["id"])] = 0


static func get_talent_defs() -> Array[Dictionary]:
	return TALENT_DEFS


static func get_talent_def(talent_id: String) -> Dictionary:
	for def in TALENT_DEFS:
		if String(def["id"]) == talent_id:
			return def
	return {}


func get_level(talent_id: String) -> int:
	return int(talents.get(talent_id, 0))


func get_upgrade_cost(talent_id: String) -> int:
	var def := get_talent_def(talent_id)
	if def.is_empty():
		return 999
	var lv := get_level(talent_id)
	if lv >= int(def["max_level"]):
		return 0
	return int(def["cost_base"]) + lv * int(def["cost_step"])


func can_upgrade(talent_id: String) -> bool:
	var def := get_talent_def(talent_id)
	if def.is_empty():
		return false
	var lv := get_level(talent_id)
	if lv >= int(def["max_level"]):
		return false
	return essence >= get_upgrade_cost(talent_id)


func upgrade_talent(talent_id: String) -> bool:
	if not can_upgrade(talent_id):
		return false
	var cost := get_upgrade_cost(talent_id)
	essence -= cost
	total_spent += cost
	talents[talent_id] = get_level(talent_id) + 1
	save_to_disk()
	return true


func refund_all() -> void:
	essence += total_spent
	total_spent = 0
	for def in TALENT_DEFS:
		talents[String(def["id"])] = 0
	save_to_disk()


func is_year_cleared(year_num: int) -> bool:
	return bool(cleared_years.get(str(year_num), false))


func record_run_result(year_num: int, boss_cleared: bool, kills: int, survived_sec: float, clear_bonus: int) -> int:
	var earned := maxi(1, int(kills / 12) + int(survived_sec / 75.0))
	if boss_cleared:
		var first_clear := not is_year_cleared(year_num)
		earned += clear_bonus + (2 if first_clear else 0)
		cleared_years[str(year_num)] = true
	essence += earned
	save_to_disk()
	return earned


func build_player_modifiers() -> Dictionary:
	var might_lv := get_level("sword_might")
	var haste_lv := get_level("sword_haste")
	var bread_lv := get_level("bread_aegis")
	var snow_lv := get_level("snow_agility")

	var h1 := get_level("hell_1_arm")
	var h2 := get_level("hell_2_shoulder")
	var h3 := get_level("hell_3_heart")
	var h4 := get_level("hell_4_nebula")
	var h5 := get_level("hell_5_armor")
	var h6 := get_level("hell_6_void")

	var cdr := clampf(float(haste_lv) * 0.07 + float(h2) * 0.05, 0.0, 0.48)
	var flat_dmg := int((might_lv + 1) / 2) + (1 if h1 > 0 else 0) + (2 if h6 > 0 else 0)
	var dmg_mult := 1.0 + float(might_lv) * 0.15

	var kill_heal_need := 0
	if h3 == 1:
		kill_heal_need = 13
	elif h3 == 2:
		kill_heal_need = 10
	elif h3 >= 3:
		kill_heal_need = 7

	return {
		"bonus_hp": bread_lv * 3 + h1 * 2,
		"regen_interval": 10.0 if bread_lv > 0 else 0.0,
		"move_speed_mult": 1.0 + float(snow_lv) * 0.06,
		"magnet_bonus": float(snow_lv) * 22.0 + float(h2) * 30.0,
		"attack_range_bonus": float(h2) * 45.0,
		"cooldown_mult": 1.0 - cdr,
		"flat_damage_bonus": flat_dmg,
		"damage_mult": dmg_mult,
		"knockback_mult": 1.0 + float(h1) * 0.22,
		"kill_heal_threshold": kill_heal_need,
		"nebula_eye_level": h4,
		"minion_count": h5,
		"void_blade_active": h6 > 0,
	}


func save_to_disk() -> void:
	if not persistence_enabled:
		return
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		return
	var data := {
		"essence": essence,
		"total_spent": total_spent,
		"cleared_years": cleared_years,
		"talents": talents,
	}
	file.store_string(JSON.stringify(data))


func load_from_disk() -> void:
	if not persistence_enabled or not FileAccess.file_exists(save_path):
		return
	var raw := FileAccess.get_file_as_string(save_path)
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var dict: Dictionary = parsed
	essence = maxi(int(dict.get("essence", 4)), 0)
	total_spent = maxi(int(dict.get("total_spent", 0)), 0)
	var cy: Variant = dict.get("cleared_years", {})
	if typeof(cy) == TYPE_DICTIONARY:
		cleared_years = cy
	var saved_talents: Variant = dict.get("talents", {})
	if typeof(saved_talents) == TYPE_DICTIONARY:
		var st_dict: Dictionary = saved_talents
		for def in TALENT_DEFS:
			var k := String(def["id"])
			talents[k] = clampi(int(st_dict.get(k, 0)), 0, int(def["max_level"]))
