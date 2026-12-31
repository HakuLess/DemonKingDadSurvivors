extends RefCounted
class_name StageCatalog


static func get_years() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for year_num in range(1, 19):
		list.append(get_year_config(year_num))
	return list


static func get_year_config(year_num: int) -> Dictionary:
	match year_num:
		1:
			return {
				"year": 1,
				"title": "第 1 年 · 冰寒序曲",
				"subtitle": "暴风雪之夜与最初的守护",
				"summary": "原著《第1年故事》背景：寒夜风雪中带着小面包突围，应对隐流追猎者、荒野魔狼、重甲追兵与秘术咒师。",
				"playable": true,
				"status_tag": "已实装",
				"weather": "snow",
				"bg_color": Color("161e2e"),
				"grid_color": Color("222d42"),
				"border_color": Color("6c8eb8"),
				"accent_color": Color("82d4ff"),
				"spawn_rate_scale": 1.0,
				"enemy_hp_scale": 1.0,
				"enemy_speed_scale": 1.0,
				"charger_unlock_time": 22.0,
				"caster_unlock_time": 34.0,
				"heavy_unlock_time": 48.0,
				"elite_times": [60.0, 125.0],
			}
		2:
			return {
				"year": 2,
				"title": "第 2 年 · 风吹沙影",
				"subtitle": "荒原风沙与暗流围猎（试作）",
				"summary": "原著前期学院与荒原历练阶段试作关卡：风沙弥漫，魔狼冲锋与秘术咒师更早协同施压。",
				"playable": true,
				"status_tag": "试作可玩",
				"weather": "sand",
				"bg_color": Color("241d18"),
				"grid_color": Color("332922"),
				"border_color": Color("b89162"),
				"accent_color": Color("f3be7a"),
				"spawn_rate_scale": 1.18,
				"enemy_hp_scale": 1.2,
				"enemy_speed_scale": 1.08,
				"charger_unlock_time": 12.0,
				"caster_unlock_time": 20.0,
				"heavy_unlock_time": 35.0,
				"elite_times": [50.0, 110.0],
			}
		18:
			return {
				"year": 18,
				"title": "第 18 年 · 末日倒数",
				"subtitle": "三百六十五天终焉试炼（高压预览）",
				"summary": "原著终卷《第18年故事·末日倒数》高压战斗预览：全兵种开局混编压境，检验六剑成型战力（剧情细节待确认）。",
				"playable": true,
				"status_tag": "高压预览",
				"weather": "ember",
				"bg_color": Color("211219"),
				"grid_color": Color("331b26"),
				"border_color": Color("c95470"),
				"accent_color": Color("ff6b88"),
				"spawn_rate_scale": 1.38,
				"enemy_hp_scale": 1.45,
				"enemy_speed_scale": 1.14,
				"charger_unlock_time": 5.0,
				"caster_unlock_time": 8.0,
				"heavy_unlock_time": 16.0,
				"elite_times": [40.0, 95.0, 145.0],
			}
		_:
			return {
				"year": year_num,
				"title": "第 %d 年 · 编年待定" % year_num,
				"subtitle": "原著对应篇章敌人与事件待确认",
				"summary": "该年份关卡槽位已预留，待核对《魔王奶爸》第 %d 年具体剧情、地域与首领设定后开放。" % year_num,
				"playable": false,
				"status_tag": "待确认",
				"weather": "snow",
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
				"elite_times": [60.0, 125.0],
			}
