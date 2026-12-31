extends RefCounted
class_name StageCatalog


static func get_years() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for year_num in range(1, 19):
		list.append(get_year_config(year_num))
	return list


static func format_duration(seconds: float) -> String:
	var total := maxi(int(round(seconds)), 0)
	return "%02d:%02d" % [int(total / 60), total % 60]


static func get_planned_duration(year_num: int) -> float:
	match year_num:
		1:
			return 150.0  # 02:30 入门突围短局
		2:
			return 300.0  # 05:00 风吹沙与黑龙窟
		3:
			return 480.0  # 08:00 寂静与哀嚎之岭
		4:
			return 540.0  # 09:00 雄鹿帝都暗流
		5:
			return 720.0  # 12:00 银卷雪山与百国峰会
		18:
			return 1200.0 # 20:00 末日倒数终局决战
		_:
			# 第 6~17 年从 12 分钟平滑增长至 18 分钟
			return round((720.0 + float(year_num - 5) * 30.0) / 60.0) * 60.0


static func get_year_config(year_num: int) -> Dictionary:
	var dur := get_planned_duration(year_num)
	match year_num:
		1:
			return {
				"year": 1,
				"title": "第 1 年 · 冰封序曲",
				"subtitle": "冰封都市暴风雪｜时长 02:30｜特色地形：寒冰晶柱 + 寒霜冰渊",
				"summary": "原著《第1年故事》：在冰封都市带着小面包突围。利用寒冰晶柱阻挡敌方法球，避开寒霜减速区，在 02:30 迎战关底首领「冰封追猎统领·霜骸」。",
				"playable": true,
				"status_tag": "02:30 独立关卡",
				"duration": dur,
				"weather": "snow",
				"terrain_theme": "ice_city",
				"terrain_label": "寒冰晶柱掩体 + 寒霜减速冰渊",
				"bg_color": Color("151e2e"),
				"grid_color": Color("212d42"),
				"border_color": Color("6c8eb8"),
				"accent_color": Color("82d4ff"),
				"spawn_rate_scale": 1.0,
				"enemy_hp_scale": 1.0,
				"enemy_speed_scale": 1.0,
				"charger_unlock_time": 18.0,
				"caster_unlock_time": 30.0,
				"heavy_unlock_time": 44.0,
				"elite_times": [65.0],
				"boss": {
					"name": "冰封追猎统领 · 霜骸",
					"hp": 125,
					"speed": 72.0,
					"color": Color("58c8ff"),
					"pattern": "frost_warden",
					"clear_essence": 4,
				},
			}
		2:
			return {
				"year": 2,
				"title": "第 2 年 · 风吹沙与黑龙窟",
				"subtitle": "荒原帝都与黑龙洞窟｜时长 05:00｜特色地形：荒岩断柱 + 流沙漩涡",
				"summary": "原著《第2年故事》：周旋于风吹沙与黑龙洞窟之间。注意流沙漩涡拖拽减速，在 05:00 击败关底首领「黑龙窟凶兽·暗鳞」。",
				"playable": true,
				"status_tag": "05:00 独立关卡",
				"duration": dur,
				"weather": "sand",
				"terrain_theme": "sand_cavern",
				"terrain_label": "荒岩断柱掩体 + 流沙拖拽漩涡",
				"bg_color": Color("241c17"),
				"grid_color": Color("332820"),
				"border_color": Color("b89162"),
				"accent_color": Color("f3be7a"),
				"spawn_rate_scale": 1.16,
				"enemy_hp_scale": 1.22,
				"enemy_speed_scale": 1.06,
				"charger_unlock_time": 12.0,
				"caster_unlock_time": 22.0,
				"heavy_unlock_time": 36.0,
				"elite_times": [80.0, 185.0],
				"boss": {
					"name": "黑龙窟凶兽 · 暗鳞",
					"hp": 195,
					"speed": 78.0,
					"color": Color("ff8446"),
					"pattern": "black_drake",
					"clear_essence": 6,
				},
			}
		3:
			return {
				"year": 3,
				"title": "第 3 年 · 寂静与哀嚎之岭",
				"subtitle": "神弃荒岭与第三狱诱惑｜时长 08:00｜特色地形：神弃断碑 + 哀嚎裂隙",
				"summary": "原著《第3年故事》：踏入神所遗弃的高危山岭。避开周期性爆发的紫色哀嚎裂隙，在 08:00 击败关底首领「神弃守卫·哀嚎魔像」。",
				"playable": true,
				"status_tag": "08:00 独立关卡",
				"duration": dur,
				"weather": "ember",
				"terrain_theme": "wailing_ridge",
				"terrain_label": "神弃断碑掩体 + 哀嚎诅咒裂隙",
				"bg_color": Color("1c1628"),
				"grid_color": Color("2a213b"),
				"border_color": Color("9b6cd6"),
				"accent_color": Color("c996ff"),
				"spawn_rate_scale": 1.25,
				"enemy_hp_scale": 1.38,
				"enemy_speed_scale": 1.10,
				"charger_unlock_time": 10.0,
				"caster_unlock_time": 16.0,
				"heavy_unlock_time": 30.0,
				"elite_times": [90.0, 210.0, 340.0],
				"boss": {
					"name": "神弃守卫 · 哀嚎魔像",
					"hp": 265,
					"speed": 68.0,
					"color": Color("b86eff"),
					"pattern": "wailing_colossus",
					"clear_essence": 8,
				},
			}
		5:
			return {
				"year": 5,
				"title": "第 5 年 · 银卷雪山交锋",
				"subtitle": "百国峰会与王之武者｜时长 12:00｜特色地形：剑冢冰柱 + 极寒冰渊",
				"summary": "原著《第5年故事》：银卷雪山之巅强敌环伺，六剑传承与暗魔锋芒正面碰撞。撑过 12:00 击败关底首领「黄金剑卫·王之武者」。",
				"playable": true,
				"status_tag": "12:00 独立关卡",
				"duration": dur,
				"weather": "snow",
				"terrain_theme": "snow_peak",
				"terrain_label": "雪山剑冢石柱 + 极寒风暴冰渊",
				"bg_color": Color("182232"),
				"grid_color": Color("253348"),
				"border_color": Color("d4b66a"),
				"accent_color": Color("ffe082"),
				"spawn_rate_scale": 1.34,
				"enemy_hp_scale": 1.55,
				"enemy_speed_scale": 1.12,
				"charger_unlock_time": 8.0,
				"caster_unlock_time": 14.0,
				"heavy_unlock_time": 24.0,
				"elite_times": [120.0, 280.0, 460.0, 600.0],
				"boss": {
					"name": "黄金剑卫 · 王之武者",
					"hp": 350,
					"speed": 82.0,
					"color": Color("ffd25a"),
					"pattern": "golden_blademaster",
					"clear_essence": 11,
				},
			}
		18:
			return {
				"year": 18,
				"title": "第 18 年 · 末日倒数",
				"subtitle": "三百六十五天终局决战｜时长 20:00｜特色地形：崩碎神坛 + 终焉裂隙",
				"summary": "原著终卷《第18年故事·末日倒数》20 分钟长局决战：建议先在局外点亮高阶【六剑剑心】与【暗灭六狱】后再挑战关底首领「宿命化身·终焉裁决者」。",
				"playable": true,
				"status_tag": "20:00 终局关卡",
				"duration": dur,
				"weather": "ember",
				"terrain_theme": "doomsday_altar",
				"terrain_label": "崩碎神坛巨柱 + 终焉虚空裂隙",
				"bg_color": Color("211118"),
				"grid_color": Color("331a25"),
				"border_color": Color("cf4e6c"),
				"accent_color": Color("ff6b88"),
				"spawn_rate_scale": 1.48,
				"enemy_hp_scale": 1.80,
				"enemy_speed_scale": 1.16,
				"charger_unlock_time": 4.0,
				"caster_unlock_time": 6.0,
				"heavy_unlock_time": 14.0,
				"elite_times": [150.0, 360.0, 600.0, 840.0, 1050.0],
				"boss": {
					"name": "宿命化身 · 终焉裁决者",
					"hp": 520,
					"speed": 84.0,
					"color": Color("ff3d68"),
					"pattern": "doomsday_arbiter",
					"clear_essence": 18,
				},
			}
		_:
			return {
				"year": year_num,
				"title": "第 %d 年 · 编年规划中" % year_num,
				"subtitle": "规划时长 %s｜原著当年地形与关底 Boss 待细化" % format_duration(dur),
				"summary": "已按阶梯曲线规划约 %s 单局时长；待核对《魔王奶爸》第 %d 年具体地域地形与首领招式后开放（当前可游玩第 1、2、3、5、18 年）。" % [format_duration(dur), year_num],
				"playable": false,
				"status_tag": "规划 %s" % format_duration(dur),
				"duration": dur,
				"weather": "snow",
				"terrain_theme": "ice_city",
				"terrain_label": "待按原著篇章确认",
				"bg_color": Color("181d2a"),
				"grid_color": Color("242b3d"),
				"border_color": Color("5f6c88"),
				"accent_color": Color("7d8aa8"),
				"spawn_rate_scale": 1.0,
				"enemy_hp_scale": 1.0,
				"enemy_speed_scale": 1.0,
				"charger_unlock_time": 25.0,
				"caster_unlock_time": 35.0,
				"heavy_unlock_time": 50.0,
				"elite_times": [60.0],
				"boss": {
					"name": "待定首领",
					"hp": 180,
					"speed": 72.0,
					"color": Color("82d4ff"),
					"pattern": "frost_warden",
					"clear_essence": 5,
				},
			}
