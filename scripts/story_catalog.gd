extends RefCounted

# 逐年四段式（开场 intro / 中盘 mid / 首领战前 pre_boss / 斩首收官 victory）剧情脚本与实时战斗战吼库
# 说明：依据盘古混沌《魔王奶爸》小说各卷事件脉络浓缩为短节奏游戏过场对白，不冒充逐字原文。

static func get_story_beat(year_num: int, beat_id: String) -> Dictionary:
	var year_beats := _get_year_story(year_num)
	if year_beats.has(beat_id):
		return year_beats[beat_id]
	return {}


static func get_battle_bark(year_num: int, trigger_kind: String) -> Dictionary:
	match trigger_kind:
		"elite":
			if year_num >= 5:
				return {
					"char_id": "bread_girl",
					"expr": "calm",
					"speaker": "面包 · 器魂预警",
					"text": "爸，侧翼有十锁重装统领突进！借地形柱绕开冲锋！",
				}
			return {
				"char_id": "hallelujah",
				"expr": "tempting",
				"speaker": "暗灭剑灵 · 哈雷路亚",
				"text": "桀桀，十锁悬赏统领闻着血味来了！斩碎他的重甲！",
			}
		"boss_rage":
			match year_num:
				1:
					return {"char_id": "frost_warden", "expr": "menacing", "speaker": "霜骸 · 寒渊狂暴", "text": "冰渊风暴——把你们连同魔剑彻底冻成冰雕！"}
				2:
					return {"char_id": "black_drake", "expr": "menacing", "speaker": "暗鳞 · 熔核暴走", "text": "吼嗷——！！（黑曜鳞甲裂开炽白火流，弹幕全面倍增）"}
				3:
					return {"char_id": "wailing_colossus", "expr": "menacing", "speaker": "哀嚎魔像 · 怨魂过载", "text": "嗡——！！神弃断碑共鸣，万千怨魂法球倾泻而出！"}
				5:
					return {"char_id": "king_warrior", "expr": "menacing", "speaker": "王之武者 · 黄金剑域", "text": "竟能逼我全力出剑……接下这漫天黄金剑雨！"}
				_:
					return {"char_id": "doomsday_arbiter", "expr": "menacing", "speaker": "终焉裁决者 · 末日审判", "text": "秩序崩坏不可饶恕——降下最终神罚星环！"}
		"resonance":
			return {
				"char_id": "baichi",
				"expr": "grim",
				"speaker": "白痴 · 借势破敌",
				"text": "地形柱蕴着元素灵脉——剑气震击，借它的冲击波清场！",
			}
		"evolution":
			return {
				"char_id": "hallelujah",
				"expr": "tempting",
				"speaker": "哈雷路亚 · 双途共鸣",
				"text": "桀哈哈哈！人类的六剑与本大爷的魔狱锁链融为一体——这才是屠神之刃！",
			}
		"trial":
			return {
				"char_id": "baichi",
				"expr": "grim",
				"speaker": "白痴 · 锁链试炼",
				"text": "试炼阵开启了。守在阵心撑过围攻，夺下魔剑遗泽！",
			}
		"wave_surge":
			if year_num >= 5:
				return {
					"char_id": "bread_girl",
					"expr": "calm",
					"speaker": "面包 · 合围警报",
					"text": "爸！四面八方的追兵同时合围过来了，随时准备【踏雪瞬步】突围！",
				}
			return {
				"char_id": "baichi",
				"expr": "grim",
				"speaker": "白痴 · 杀阵预警",
				"text": "包围圈收紧了……看准红线蓄力，用踏雪瞬步切开缺口！",
			}
		_:
			return {
				"char_id": "baichi",
				"expr": "calm",
				"speaker": "白痴",
				"text": "稳住呼吸，继续突围。",
			}


static func _get_year_story(year_num: int) -> Dictionary:
	match year_num:
		1:
			return {
				"intro": {
					"chapter_tag": "第 1 年 · 开场｜冰封都市暴风雪",
					"note": "原著第1年脉络改编：带着襁褓中的小面包突围冰封都市",
					"left_default": "baichi",
					"right_default": "bread_baby",
					"lines": [
						{"side": "left", "char_id": "baichi", "expr": "soft", "text": "……风雪越来越急了。抓紧衣领，别把脸露在寒风里。"},
						{"side": "right", "char_id": "bread_baby", "expr": "scared", "text": "咿呀……（粉发小脑袋缩在温暖的襁褓里，轻轻贴紧他的后背）"},
						{"side": "right", "char_id": "hallelujah", "expr": "tempting", "text": "桀桀桀……冰封都市的暗杀者已经把街口封死了！握紧我吧小子，让暗灭痛快饮血！"},
						{"side": "left", "char_id": "baichi", "expr": "grim", "text": "闭嘴。我只借你的锋刃开路——谁敢碰她，就斩谁。"},
					],
				},
				"mid": {
					"chapter_tag": "第 1 年 · 中盘｜圣夜阴影与重围",
					"note": "原著第1年脉络改编：学院长者叮嘱与第一狱魔剑低语",
					"left_default": "baichi",
					"right_default": "kanpa",
					"lines": [
						{"side": "right", "char_id": "kanpa", "expr": "calm", "text": "（临行前的叮嘱仍在耳畔）这座罪恶冰城容不下无辜的孩子，趁风雪掩护往北侧冰柱带突围吧。"},
						{"side": "right", "char_id": "hallelujah", "expr": "tempting", "text": "看见远处的咒师和重盾铁卫了吗？光靠人类的剑技撑不了多久，解开第一狱锁链刺进臂弯吧！"},
						{"side": "left", "char_id": "baichi", "expr": "grim", "text": "呼吸还没乱。利用寒冰晶柱挡下法球，继续向前。"},
					],
				},
				"pre_boss": {
					"chapter_tag": "第 1 年 · 决战前夕｜封锁线统领降临",
					"note": "关底首领战前对峙：冰封追猎统领·霜骸",
					"left_default": "baichi",
					"right_default": "frost_warden",
					"lines": [
						{"side": "right", "char_id": "frost_warden", "expr": "menacing", "text": "背着婴儿还能连斩数队暗杀者……到此为止了，把魔剑和性命一起留在冰渊里！"},
						{"side": "right", "char_id": "bread_baby", "expr": "scared", "text": "呜……！（被寒枪杀气惊动，小手紧紧攥住白痴的后领）"},
						{"side": "left", "char_id": "baichi", "expr": "grim", "text": "吵醒她了。第一剑·殇——剑未尽，敌已死。"},
					],
				},
				"victory": {
					"chapter_tag": "第 1 年 · 破围｜风雪之外的黎明",
					"note": "击破冰封追猎统领后突围离城",
					"left_default": "baichi",
					"right_default": "bread_baby",
					"lines": [
						{"side": "right", "char_id": "bread_baby", "expr": "smile", "text": "咿……呀！（见风雪里的寒枪碎落，粉嫩小手轻轻拍了拍白痴的后颈）"},
						{"side": "left", "char_id": "baichi", "expr": "soft", "text": "封锁线斩开了。睡吧小面包，天亮之前我们离开冰封都市。"},
					],
				},
			}
		2:
			return {
				"intro": {
					"chapter_tag": "第 2 年 · 开场｜风吹沙与黑龙洞窟",
					"note": "原著第2年脉络改编：荒原流沙与黑龙洞窟探险",
					"left_default": "baichi",
					"right_default": "bread_baby",
					"lines": [
						{"side": "right", "char_id": "bread_baby", "expr": "smile", "text": "呀……沙沙！（好奇地望着漫天黄沙，绿宝石般的眼睛眨个不停）"},
						{"side": "left", "char_id": "baichi", "expr": "soft", "text": "别张嘴，会吃进风沙。前面就是黑龙洞窟外围，地面有流沙漩涡。"},
						{"side": "right", "char_id": "hallelujah", "expr": "tempting", "text": "好浓郁的凶兽血气！当心脚下流沙拖慢脚步，一旦被荒原魔狼扑中可不好受！"},
					],
				},
				"mid": {
					"chapter_tag": "第 2 年 · 中盘｜第二狱的精神蛊惑",
					"note": "原著第2年脉络改编：第二狱贯肩强化精神专注",
					"left_default": "baichi",
					"right_default": "hallelujah",
					"lines": [
						{"side": "right", "char_id": "hallelujah", "expr": "tempting", "text": "风沙遮眼、四面受敌！让第二狱的锁链刺入肩膀吧，你的精神感知会瞬间笼罩整片战场！"},
						{"side": "left", "char_id": "baichi", "expr": "grim", "text": "代价是离魔化更近一步……但在护住她走出洞窟之前，这点痛楚算不上什么。"},
					],
				},
				"pre_boss": {
					"chapter_tag": "第 2 年 · 决战前夕｜洞窟霸主苏醒",
					"note": "关底首领战前对峙：黑龙窟凶兽·暗鳞",
					"left_default": "baichi",
					"right_default": "black_drake",
					"lines": [
						{"side": "right", "char_id": "black_drake", "expr": "menacing", "text": "吼——！！（展开覆满熔岩裂纹的黑龙双翼，灼热吐息将岩柱烧得通红）"},
						{"side": "left", "char_id": "baichi", "expr": "grim", "text": "体型很宽，正面硬拼会被龙翼扫中。小面包，抓稳了，绕侧斩落它！"},
					],
				},
				"victory": {
					"chapter_tag": "第 2 年 · 斩龙｜走出风沙洞窟",
					"note": "击破黑龙窟凶兽暗鳞后休整前行",
					"left_default": "baichi",
					"right_default": "hallelujah",
					"lines": [
						{"side": "right", "char_id": "hallelujah", "expr": "tempting", "text": "哈哈哈，连黑龙窟的熔鳞凶兽都成了暗灭的养分！第二狱的滋味不错吧？"},
						{"side": "left", "char_id": "baichi", "expr": "calm", "text": "吵够了就收敛血气。小面包饿了，先找有干净水源的镇子落脚。"},
					],
				},
			}
		3:
			return {
				"intro": {
					"chapter_tag": "第 3 年 · 开场｜寂静与哀嚎之岭",
					"note": "原著第3年脉络改编：踏入神弃荒岭",
					"left_default": "baichi",
					"right_default": "bread_baby",
					"lines": [
						{"side": "left", "char_id": "baichi", "expr": "calm", "text": "这就是被神遗弃的寂静与哀嚎之岭……连风声都带着紫黑色的怨气。"},
						{"side": "right", "char_id": "bread_baby", "expr": "scared", "text": "爸……怕……（把小脸埋在披风后背，声音细细软软）"},
						{"side": "left", "char_id": "baichi", "expr": "soft", "text": "我在。闭上眼数数，等地上那些紫色裂隙停下，我们就翻过山脊。"},
					],
				},
				"mid": {
					"chapter_tag": "第 3 年 · 中盘｜第三狱·贯心抉择",
					"note": "原著第3年脉络改编：第三狱魔血重塑心脏",
					"left_default": "baichi",
					"right_default": "hallelujah",
					"lines": [
						{"side": "right", "char_id": "hallelujah", "expr": "tempting", "text": "凡人的肉体在哀嚎裂隙里迟早油尽灯枯！刺穿心脏开启第三狱，用敌人的鲜血重塑生机吧！"},
						{"side": "left", "char_id": "baichi", "expr": "hurt", "text": "……只要还能挥剑，哪怕心脏染上魔血，我也绝不倒在半途。"},
					],
				},
				"pre_boss": {
					"chapter_tag": "第 3 年 · 决战前夕｜神弃断碑苏醒",
					"note": "关底首领战前对峙：神弃守卫·哀嚎魔像",
					"left_default": "baichi",
					"right_default": "wailing_colossus",
					"lines": [
						{"side": "right", "char_id": "wailing_colossus", "expr": "menacing", "text": "嗡——！（崩碎的神弃石碑拼合成如墙般宽厚的巨像，胸口紫色竖瞳迸发怨魂光环）"},
						{"side": "left", "char_id": "baichi", "expr": "grim", "text": "石躯厚重挡路，就用缠丝与穿透剑芒一点点削碎核心！"},
					],
				},
				"victory": {
					"chapter_tag": "第 3 年 · 翻岭｜神弃之地的微光",
					"note": "击碎哀嚎魔像后翻越荒岭",
					"left_default": "baichi",
					"right_default": "bread_baby",
					"lines": [
						{"side": "right", "char_id": "bread_baby", "expr": "smile", "text": "爸……不痛痛……（伸出温热的小手贴在白痴染尘的衣襟上）"},
						{"side": "left", "char_id": "baichi", "expr": "soft", "text": "嗯，不痛。哀嚎之岭已经翻过去了，前面的路会平坦些。"},
					],
				},
			}
		5:
			return {
				"intro": {
					"chapter_tag": "第 5 年 · 开场｜银卷雪山之巅",
					"note": "原著第5年脉络改编：百国峰会与银卷雪山剑锋",
					"left_default": "baichi",
					"right_default": "bread_girl",
					"lines": [
						{"side": "right", "char_id": "bread_girl", "expr": "smile", "text": "山顶的雪好大呀……给，披风系紧一点，我今天不会乱跑给你添麻烦的！"},
						{"side": "left", "char_id": "baichi", "expr": "soft", "text": "嗯，长高了不少。跟紧我的脚印，雪山剑冢里藏着各方精锐。"},
					],
				},
				"mid": {
					"chapter_tag": "第 5 年 · 中盘｜六剑与暗魔之争",
					"note": "原著第5年脉络改编：六剑剑境与魔剑交织",
					"left_default": "baichi",
					"right_default": "hallelujah",
					"lines": [
						{"side": "right", "char_id": "hallelujah", "expr": "tempting", "text": "百国强者云集，人类的六剑再精妙也不过是凡铁招式，亮出星云右眼碾碎他们！"},
						{"side": "left", "char_id": "baichi", "expr": "calm", "text": "殇、虫鸣、夏岚、恋、落叶……剑技与魔剑都是工具，能护住她的就是好剑。"},
					],
				},
				"pre_boss": {
					"chapter_tag": "第 5 年 · 决战前夕｜王者黄金剑降临",
					"note": "关底首领战前对峙：黄金剑卫·王之武者",
					"left_default": "baichi",
					"right_default": "king_warrior",
					"lines": [
						{"side": "right", "char_id": "king_warrior", "expr": "menacing", "text": "堂堂剑者竟与邪异魔剑共生！接下这式王者黄金剑——让我看看无心之魔凭何护人！"},
						{"side": "left", "char_id": "baichi", "expr": "grim", "text": "不需要王道认可。挡在前面的，一并斩开！"},
					],
				},
				"victory": {
					"chapter_tag": "第 5 年 · 论剑｜无心之剑的答案",
					"note": "银卷雪山击退王之武者后下山",
					"left_default": "baichi",
					"right_default": "king_warrior",
					"lines": [
						{"side": "right", "char_id": "king_warrior", "expr": "calm", "text": "……王者黄金剑竟折于六剑与暗魔合流之下。原来守护一人的执念，比王道更锋利。"},
						{"side": "right", "char_id": "bread_girl", "expr": "smile", "text": "我就知道爸爸不会输！走吧走吧，山下的热汤面快凉啦！"},
					],
				},
			}
		18:
			return {
				"intro": {
					"chapter_tag": "第 18 年 · 开场｜末日倒数终局神坛",
					"note": "原著第18年终卷脉络改编：十八载相伴与终局决战",
					"left_default": "baichi",
					"right_default": "bread_girl",
					"lines": [
						{"side": "right", "char_id": "bread_girl", "expr": "calm", "text": "十八年了……从冰封都市的风雪走到今天，不管我真正的身世是什么，我永远都是你的小面包。"},
						{"side": "left", "char_id": "baichi", "expr": "soft", "text": "嗯。哪怕天地崩碎、创世宿命压顶，规则也不会变——站在我身后。"},
						{"side": "right", "char_id": "hallelujah", "expr": "tempting", "text": "哈哈哈！六狱尽开、六剑登峰！今日要么彻底毁灭，要么连同神魔宿命一起斩断！"},
					],
				},
				"mid": {
					"chapter_tag": "第 18 年 · 中盘｜黑炎虚无与月之扉",
					"note": "原著终卷脉络改编：灭世魔威化为守护之剑",
					"left_default": "baichi",
					"right_default": "hallelujah",
					"lines": [
						{"side": "right", "char_id": "hallelujah", "expr": "tempting", "text": "终焉裂隙正在吞噬神坛！感受到第六狱黑炎虚无的力量了吗？跨过去就是灭世魔帝！"},
						{"side": "left", "char_id": "baichi", "expr": "nebula", "text": "不当魔帝，也不做救世主。月之扉已开——只做一个带女儿回家的父亲。"},
					],
				},
				"pre_boss": {
					"chapter_tag": "第 18 年 · 决战前夕｜斩断宿命的最后一剑",
					"note": "关底首领战前对峙：宿命化身·终焉裁决者",
					"left_default": "baichi",
					"right_default": "doomsday_arbiter",
					"lines": [
						{"side": "right", "char_id": "doomsday_arbiter", "expr": "menacing", "text": "末日倒数归零。法杖器魂理应回归创世秩序——凡躯魔剑，妄图违逆终焉裁决？"},
						{"side": "right", "char_id": "bread_girl", "expr": "calm", "text": "我哪儿也不去！爸，我们一起赢下来！"},
						{"side": "left", "char_id": "baichi", "expr": "nebula", "text": "听见了？她的去留不由神定。暗灭·六剑合流——斩！"},
					],
				},
				"victory": {
					"chapter_tag": "第 18 年 · 终章｜斩断末日之后",
					"note": "终局击破宿命化身，父女携手归家",
					"left_default": "baichi",
					"right_default": "bread_girl",
					"lines": [
						{"side": "right", "char_id": "bread_girl", "expr": "smile", "text": "末日倒数停下来了……十八年的风雪，我们真的走到底了！"},
						{"side": "left", "char_id": "baichi", "expr": "soft", "text": "嗯。魔剑归鞘，从今天起没有神魔宿命——回家了，面包。"},
					],
				},
			}
		_:
			return {}
