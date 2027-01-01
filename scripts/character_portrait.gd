extends Control

# 高清人物半身立绘组件（优先加载 res://assets/portraits/*.png 透明贴图，兼容有框图鉴卡与无框视觉小说大立绘）

const CHARACTER_CATALOG_SCRIPT: Script = preload("res://scripts/character_catalog.gd")

static var _texture_cache: Dictionary = {}

var character_id: String = "baichi"
var expression: String = "calm"
var active_speaker: bool = true
var flip_facing: bool = false
var nebula_unlocked: bool = false
var frameless_tachie: bool = false
var profile: Dictionary = {}
var current_texture: Texture2D = null
var current_texture_path: String = ""


static func _load_portrait_texture(tex_key: String) -> Texture2D:
	if _texture_cache.has(tex_key):
		return _texture_cache[tex_key]
	var res_path := "res://assets/portraits/%s.png" % tex_key
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		tex = ResourceLoader.load(res_path) as Texture2D
	if tex == null:
		var abs_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
	_texture_cache[tex_key] = tex
	return tex


func _resolve_texture_key() -> String:
	if character_id == "baichi":
		if expression == "hurt":
			return "baichi_hurt"
		if nebula_unlocked or expression == "nebula":
			return "baichi_nebula"
		return "baichi"
	return character_id


func has_loaded_texture() -> bool:
	return current_texture != null


func get_loaded_texture_path() -> String:
	return current_texture_path


func configure(
	char_id: String,
	expr: String = "calm",
	is_active: bool = true,
	min_size: Vector2 = Vector2(176, 204),
	face_left: bool = false,
	has_nebula_eye: bool = false,
	is_frameless: bool = false
) -> void:
	character_id = char_id
	expression = expr
	active_speaker = is_active
	flip_facing = face_left
	nebula_unlocked = has_nebula_eye
	frameless_tachie = is_frameless
	profile = CHARACTER_CATALOG_SCRIPT.get_character(char_id)
	var tex_key := _resolve_texture_key()
	current_texture_path = "res://assets/portraits/%s.png" % tex_key
	current_texture = _load_portrait_texture(tex_key)
	custom_minimum_size = min_size
	if frameless_tachie:
		modulate = Color.WHITE if active_speaker else Color(0.50, 0.54, 0.64, 0.88)
	else:
		modulate = Color.WHITE if active_speaker else Color(0.55, 0.59, 0.68, 0.88)
	queue_redraw()


func _draw() -> void:
	if profile.is_empty():
		profile = CHARACTER_CATALOG_SCRIPT.get_character(character_id)

	var w := maxf(size.x, custom_minimum_size.x)
	var h := maxf(size.y, custom_minimum_size.y)
	var accent: Color = profile.get("accent", Color("82d4ff"))
	var bg_tint: Color = profile.get("bg_tint", Color("141d2e"))

	if current_texture == null:
		var tex_key := _resolve_texture_key()
		current_texture_path = "res://assets/portraits/%s.png" % tex_key
		current_texture = _load_portrait_texture(tex_key)

	if current_texture != null:
		_draw_textured_portrait(w, h, accent, bg_tint)
		return

	# Fallback procedural bust only if external texture is missing
	if not frameless_tachie:
		draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), Color(bg_tint.r, bg_tint.g, bg_tint.b, 0.96), true)
	var sx := w / 200.0
	var sy := h / 230.0
	var uniform := minf(sx, sy)
	var origin := Vector2(w * 0.5, h * 0.52)
	var face_sign := -1.0 if flip_facing else 1.0

	draw_set_transform(origin, 0.0, Vector2(uniform * face_sign, uniform))
	draw_circle(Vector2(0, -18), 66.0, Color(accent.r, accent.g, accent.b, 0.13 if active_speaker else 0.06))
	draw_arc(Vector2(0, -18), 68.0, 0.0, TAU, 48, Color(accent.r, accent.g, accent.b, 0.36 if active_speaker else 0.15), 2.0, true)

	var style := String(profile.get("style", "baichi"))
	match style:
		"baichi":
			_draw_bust_baichi()
		"bread_baby":
			_draw_bust_bread_baby()
		"bread_girl":
			_draw_bust_bread_girl()
		"hallelujah":
			_draw_bust_hallelujah()
		"kanpa":
			_draw_bust_kanpa()
		"frost_warden":
			_draw_bust_frost_warden()
		"black_drake":
			_draw_bust_black_drake()
		"wailing_colossus":
			_draw_bust_wailing_colossus()
		"king_warrior":
			_draw_bust_king_warrior()
		"doomsday_arbiter":
			_draw_bust_doomsday_arbiter()
		_:
			_draw_bust_baichi()

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not frameless_tachie:
		var border_col := accent if active_speaker else Color(0.32, 0.38, 0.50, 0.65)
		var border_w := 3.0 if active_speaker else 1.5
		draw_rect(Rect2(Vector2(1, 1), Vector2(w - 2, h - 2)), border_col, false, border_w)


func _draw_textured_portrait(w: float, h: float, accent: Color, bg_tint: Color) -> void:
	var tex_size := current_texture.get_size()
	var aspect := tex_size.x / maxf(tex_size.y, 1.0)

	if not frameless_tachie:
		draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), Color(bg_tint.r, bg_tint.g, bg_tint.b, 0.96), true)
		var halo_r := minf(w, h) * 0.38
		var halo_c := Vector2(w * 0.5, h * 0.44)
		draw_circle(halo_c, halo_r, Color(accent.r, accent.g, accent.b, 0.14 if active_speaker else 0.06))
		draw_arc(halo_c, halo_r + 3.0, 0.0, TAU, 48, Color(accent.r, accent.g, accent.b, 0.34 if active_speaker else 0.14), 1.8, true)
	else:
		if active_speaker:
			var glow_r := minf(w, h) * 0.42
			var glow_c := Vector2(w * 0.5, h * 0.48)
			draw_circle(glow_c, glow_r, Color(accent.r, accent.g, accent.b, 0.13))
			draw_arc(glow_c, glow_r * 0.88, 0.0, TAU, 48, Color(accent.r, accent.g, accent.b, 0.24), 2.2, true)

	var draw_h := h * (0.99 if frameless_tachie else 0.96)
	var draw_w := draw_h * aspect
	if draw_w > w * (1.04 if frameless_tachie else 0.96):
		draw_w = w * (1.04 if frameless_tachie else 0.96)
		draw_h = draw_w / maxf(aspect, 0.1)

	var y_lift := (0.0 if active_speaker else 10.0) if frameless_tachie else 0.0
	var dest_pos := Vector2((w - draw_w) * 0.5, h - draw_h + y_lift)
	var local_rect := Rect2(Vector2(-draw_w * 0.5, -draw_h * 0.5), Vector2(draw_w, draw_h))
	var center := dest_pos + Vector2(draw_w * 0.5, draw_h * 0.5)
	var face_sign := -1.0 if flip_facing else 1.0

	if frameless_tachie:
		draw_set_transform(center + Vector2(6.0, 8.0), 0.0, Vector2(face_sign, 1.0))
		draw_texture_rect(current_texture, local_rect, false, Color(0.02, 0.03, 0.06, 0.48))

	draw_set_transform(center, 0.0, Vector2(face_sign, 1.0))
	draw_texture_rect(current_texture, local_rect, false, Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if not frameless_tachie:
		var border_col := accent if active_speaker else Color(0.32, 0.38, 0.50, 0.65)
		var border_w := 2.8 if active_speaker else 1.5
		draw_rect(Rect2(Vector2(1, 1), Vector2(w - 2, h - 2)), border_col, false, border_w)
		draw_rect(Rect2(Vector2(4, 4), Vector2(w - 8, h - 8)), Color(accent.r, accent.g, accent.b, 0.22), false, 1.0)


func _draw_bust_baichi() -> void:
	var skin: Color = profile["skin_color"]
	var hair: Color = profile["hair_color"]
	var cloak: Color = profile["outfit_color"]
	var trim: Color = profile["trim_color"]

	# Magic Sword Anmie resting diagonally behind right shoulder
	draw_line(Vector2(-56, -82), Vector2(-28, 30), Color("14121d"), 12.0)
	draw_line(Vector2(-56, -82), Vector2(-28, 30), Color("eb3454"), 2.4)
	draw_line(Vector2(-68, -60), Vector2(-36, -68), Color("b89054"), 4.2)
	draw_circle(Vector2(-52, -64), 5.6, Color("ff2448"))
	draw_circle(Vector2(-52, -64), 2.0, Color("ffd6e0"))

	# High-collared dark ragged cloak & crimson-dark scarf
	draw_colored_polygon(
		PackedVector2Array([Vector2(-82, 106), Vector2(-60, 26), Vector2(-26, 12), Vector2(26, 12), Vector2(64, 28), Vector2(84, 106)]),
		cloak
	)
	draw_colored_polygon(
		PackedVector2Array([Vector2(-36, 16), Vector2(-24, -4), Vector2(26, -4), Vector2(38, 16), Vector2(18, 36), Vector2(-18, 36)]),
		Color("2a1a28")
	)
	draw_line(Vector2(-30, 18), Vector2(30, 18), trim, 4.0)

	# Neck & sharp youthful jaw/face
	draw_rect(Rect2(Vector2(-13, -12), Vector2(26, 24)), skin.darkened(0.08), true)
	draw_colored_polygon(
		PackedVector2Array([Vector2(-33, -46), Vector2(33, -46), Vector2(30, -12), Vector2(16, 6), Vector2(0, 11), Vector2(-16, 6), Vector2(-30, -12)]),
		skin
	)

	# Back & messy layered black bangs
	draw_colored_polygon(
		PackedVector2Array([Vector2(-38, -42), Vector2(-32, -74), Vector2(0, -84), Vector2(32, -74), Vector2(39, -40), Vector2(35, -8), Vector2(29, -28), Vector2(-29, -28), Vector2(-36, -8)]),
		hair
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-36, -48), Vector2(-25, -20), Vector2(-16, -42),
			Vector2(-4, -15), Vector2(5, -40), Vector2(17, -18),
			Vector2(26, -42), Vector2(35, -22), Vector2(36, -58), Vector2(-36, -58)
		]),
		hair
	)

	# Eyes & brows (Nebula right eye if unlocked or expression == "nebula")
	var brow_tilt := 3.5 if (expression == "grim" or expression == "hurt") else (0.0 if expression != "soft" else -1.8)
	draw_line(Vector2(-23, -31 - brow_tilt * 0.4), Vector2(-8, -29 + brow_tilt), hair, 2.8)
	draw_line(Vector2(23, -31 - brow_tilt * 0.4), Vector2(8, -29 + brow_tilt), hair, 2.8)

	# Viewer-left eye (character's right eye -> Nebula red eye!)
	var show_nebula := nebula_unlocked or expression == "nebula"
	if show_nebula:
		draw_circle(Vector2(-15, -22), 5.6, Color("380a1e"))
		draw_circle(Vector2(-15, -22), 4.2, Color("ff2968"))
		draw_circle(Vector2(-14, -23), 1.7, Color("ffc4ff"))
	else:
		draw_rect(Rect2(Vector2(-21, -25), Vector2(12, 5.5)), Color.WHITE, true)
		draw_circle(Vector2(-14.5, -22.2), 3.1, profile["eye_color"])
		draw_circle(Vector2(-13.5, -23.2), 1.1, Color.WHITE)

	# Viewer-right eye
	draw_rect(Rect2(Vector2(9, -25), Vector2(12, 5.5)), Color.WHITE, true)
	draw_circle(Vector2(15.5, -22.2), 3.1, profile["eye_color"])
	draw_circle(Vector2(16.5, -23.2), 1.1, Color.WHITE)

	# Nose, mouth & battle scratches on "hurt"
	draw_line(Vector2(0, -19), Vector2(-1.5, -10), skin.darkened(0.18), 1.8)
	if expression == "hurt":
		draw_line(Vector2(-7, -1), Vector2(6, 1), Color("7a4c4c"), 2.4)
		draw_line(Vector2(14, -13), Vector2(24, -7), Color("cf3a4e"), 2.2)
		draw_line(Vector2(-24, -8), Vector2(-17, -4), Color("cf3a4e"), 1.8)
	elif expression == "soft":
		draw_arc(Vector2(0, -2.0), 3.4, 0.32, PI - 0.32, 8, Color("8c5e58"), 1.7, true)
	else:
		draw_line(Vector2(-6, -1), Vector2(6, -1), Color("7d5652"), 2.0)


func _draw_bust_bread_baby() -> void:
	var skin: Color = profile["skin_color"]
	var hair: Color = profile["hair_color"]
	var eye: Color = profile["eye_color"]
	var wrap: Color = profile["outfit_color"]

	# Warm swaddle blanket wrap
	draw_circle(Vector2(0, 56), 62.0, wrap)
	draw_arc(Vector2(0, 56), 62.0, PI * 1.08, PI * 1.92, 24, profile["trim_color"], 5.0, true)
	draw_circle(Vector2(0, 32), 42.0, wrap.lightened(0.05))

	# Round chubby baby cheeks
	draw_circle(Vector2(0, -12), 34.0, skin)
	draw_circle(Vector2(-18, -3), 6.5, Color(1.0, 0.62, 0.70, 0.45))
	draw_circle(Vector2(18, -3), 6.5, Color(1.0, 0.62, 0.70, 0.45))

	# Soft pink curls + ahoge tuft
	draw_arc(Vector2(0, -16), 34.5, PI * 0.92, TAU * 1.04, 28, hair, 12.0, true)
	draw_circle(Vector2(-24, -34), 11.0, hair)
	draw_circle(Vector2(24, -34), 11.0, hair)
	draw_colored_polygon(PackedVector2Array([Vector2(-22, -44), Vector2(-10, -24), Vector2(0, -40), Vector2(11, -24), Vector2(22, -44), Vector2(0, -52)]), hair)
	draw_arc(Vector2(4, -56), 10.0, PI * 0.6, PI * 1.6, 12, hair, 3.6, true)

	# Big emerald green eyes
	for sx_eye in [-13.0, 13.0]:
		draw_circle(Vector2(sx_eye, -12), 7.2, Color.WHITE)
		draw_circle(Vector2(sx_eye, -11.5), 5.4, eye)
		draw_circle(Vector2(sx_eye, -11.5), 2.5, Color("1a5e3a"))
		draw_circle(Vector2(sx_eye + 1.8, -13.5), 1.8, Color.WHITE)

	if expression == "scared":
		draw_circle(Vector2(0, 3), 4.2, Color("e57c8e"))
	else:
		draw_arc(Vector2(0, 1), 6.5, 0.15, PI - 0.15, 12, Color("e06c82"), 2.4, true)
	# Tiny hands clutching blanket edge
	draw_circle(Vector2(-16, 22), 6.5, skin)
	draw_circle(Vector2(16, 22), 6.5, skin)


func _draw_bust_bread_girl() -> void:
	var skin: Color = profile["skin_color"]
	var hair: Color = profile["hair_color"]
	var eye: Color = profile["eye_color"]

	# Flowing long pink hair behind shoulders
	draw_colored_polygon(PackedVector2Array([Vector2(-46, -34), Vector2(46, -34), Vector2(58, 96), Vector2(-58, 96)]), hair.darkened(0.10))
	# White-gold capelet & staff-soul emerald brooch
	draw_colored_polygon(PackedVector2Array([Vector2(-74, 106), Vector2(-46, 24), Vector2(46, 24), Vector2(74, 106)]), profile["outfit_color"])
	draw_line(Vector2(-46, 26), Vector2(46, 26), profile["trim_color"], 4.0)
	draw_circle(Vector2(0, 34), 7.5, profile["trim_color"])
	draw_circle(Vector2(0, 34), 4.5, eye)

	# Neck & gentle少女 face
	draw_rect(Rect2(Vector2(-10, -4), Vector2(20, 28)), skin.darkened(0.05), true)
	draw_colored_polygon(
		PackedVector2Array([Vector2(-30, -44), Vector2(30, -44), Vector2(28, -12), Vector2(14, 7), Vector2(0, 11), Vector2(-14, 7), Vector2(-28, -12)]),
		skin
	)
	# Side locks, headband & bangs
	draw_colored_polygon(PackedVector2Array([Vector2(-35, -44), Vector2(-27, -44), Vector2(-31, 42), Vector2(-42, 34)]), hair)
	draw_colored_polygon(PackedVector2Array([Vector2(35, -44), Vector2(27, -44), Vector2(31, 42), Vector2(42, 34)]), hair)
	draw_arc(Vector2(0, -42), 34.0, PI, TAU, 24, hair, 14.0, true)
	draw_arc(Vector2(0, -46), 33.0, PI * 1.12, PI * 1.88, 20, profile["trim_color"], 3.5, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-28, -48), Vector2(-16, -20), Vector2(-5, -42), Vector2(4, -19), Vector2(16, -42), Vector2(28, -22), Vector2(30, -54), Vector2(-30, -54)]), hair)

	for sx_eye in [-13.5, 13.5]:
		draw_circle(Vector2(sx_eye, -20), 6.2, Color.WHITE)
		draw_circle(Vector2(sx_eye, -19.5), 4.6, eye)
		draw_circle(Vector2(sx_eye + 1.5, -21.5), 1.6, Color.WHITE)
	draw_arc(Vector2(0, -2), 5.5, 0.2, PI - 0.2, 10, Color("d46e80"), 2.0, true)


func _draw_bust_hallelujah() -> void:
	# 魔剑暗灭剑灵：黑炎魔影披肩、贯穿锁链、中央巨型猩红竖瞳与邪魅狞笑
	var flame := Color("240914")
	var red := Color("ff2952")

	# Rising dark-crimson demon flames & iron chains
	draw_colored_polygon(
		PackedVector2Array([Vector2(-78, 106), Vector2(-58, 10), Vector2(-72, -30), Vector2(-38, -22), Vector2(-24, -84), Vector2(0, -64), Vector2(24, -84), Vector2(38, -22), Vector2(72, -30), Vector2(58, 10), Vector2(78, 106)]),
		flame
	)
	draw_line(Vector2(-76, 48), Vector2(72, -26), Color("4f485e"), 5.5)
	draw_line(Vector2(76, 48), Vector2(-72, -26), Color("4f485e"), 5.5)

	# Central Anmie Greatsword Spine
	draw_colored_polygon(PackedVector2Array([Vector2(0, -92), Vector2(22, -24), Vector2(18, 104), Vector2(-18, 104), Vector2(-22, -24)]), Color("110811"))
	draw_polyline(PackedVector2Array([Vector2(0, -92), Vector2(22, -24), Vector2(18, 104)]), red, 2.4, true)
	draw_polyline(PackedVector2Array([Vector2(0, -92), Vector2(-22, -24), Vector2(-18, 104)]), red, 2.4, true)

	# Giant Blood-Red Demon Eye & wicked spirit grin
	draw_circle(Vector2(0, -24), 24.0, Color("3b0716"))
	draw_circle(Vector2(0, -24), 18.0, red)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -40), Vector2(4.8, -24), Vector2(0, -8), Vector2(-4.8, -24)]), Color("120308"))
	draw_circle(Vector2(5, -30), 3.2, Color("ffd4de"))

	draw_arc(Vector2(0, 14), 22.0, 0.15, PI - 0.15, 16, red, 3.4, true)
	for x_tooth in [-12.0, -4.0, 4.0, 12.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(x_tooth - 3, 24), Vector2(x_tooth, 33), Vector2(x_tooth + 3, 24)]), Color("ffdbe4"))


func _draw_bust_kanpa() -> void:
	var skin: Color = profile["skin_color"]
	var beard: Color = profile["hair_color"]
	var robe: Color = profile["outfit_color"]
	var gold: Color = profile["trim_color"]

	draw_colored_polygon(PackedVector2Array([Vector2(-78, 106), Vector2(-56, 22), Vector2(56, 22), Vector2(78, 106)]), robe)
	draw_line(Vector2(-24, 22), Vector2(0, 74), gold, 4.0)
	draw_line(Vector2(24, 22), Vector2(0, 74), gold, 4.0)

	draw_colored_polygon(PackedVector2Array([Vector2(-31, -46), Vector2(31, -46), Vector2(29, -6), Vector2(0, 18), Vector2(-29, -6)]), skin)
	draw_arc(Vector2(0, -44), 33.0, PI * 0.96, TAU * 1.02, 20, beard, 11.0, true)
	# Full scholar beard & mustache
	draw_colored_polygon(PackedVector2Array([Vector2(-26, -6), Vector2(26, -6), Vector2(18, 28), Vector2(0, 38), Vector2(-18, 28)]), beard)
	draw_line(Vector2(-21, -30), Vector2(-7, -30), beard, 3.5)
	draw_line(Vector2(7, -30), Vector2(21, -30), beard, 3.5)
	draw_circle(Vector2(-14, -22), 3.0, profile["eye_color"])
	draw_circle(Vector2(14, -22), 3.0, profile["eye_color"])
	# Monocle on right side
	draw_arc(Vector2(14, -22), 8.5, 0.0, TAU, 20, gold, 2.0, true)
	draw_line(Vector2(22.5, -22), Vector2(25, 16), gold, 1.4)


func _draw_bust_frost_warden() -> void:
	var plate: Color = profile["outfit_color"]
	var ice: Color = profile["trim_color"]
	# Ice crystal shoulder spikes & armor
	draw_colored_polygon(PackedVector2Array([Vector2(-84, 106), Vector2(-68, 18), Vector2(-92, -16), Vector2(-42, 8), Vector2(42, 8), Vector2(92, -16), Vector2(68, 18), Vector2(84, 106)]), plate)
	draw_colored_polygon(PackedVector2Array([Vector2(0, 18), Vector2(18, 52), Vector2(0, 88), Vector2(-18, 52)]), ice)
	# Frost knight helm & 5-spike ice crown
	draw_colored_polygon(PackedVector2Array([Vector2(-28, -46), Vector2(28, -46), Vector2(25, 8), Vector2(0, 20), Vector2(-25, 8)]), Color("122338"))
	draw_colored_polygon(PackedVector2Array([Vector2(-28, -44), Vector2(-20, -78), Vector2(-8, -52), Vector2(0, -88), Vector2(8, -52), Vector2(20, -78), Vector2(28, -44)]), ice)
	draw_line(Vector2(-18, -22), Vector2(-5, -19), Color("e6fbff"), 3.6)
	draw_line(Vector2(18, -22), Vector2(5, -19), Color("e6fbff"), 3.6)
	draw_line(Vector2(0, -34), Vector2(0, 14), ice, 2.4)


func _draw_bust_black_drake() -> void:
	var hide: Color = profile["skin_color"]
	var magma: Color = profile["trim_color"]
	# Swept horns & armored drake neck
	draw_colored_polygon(PackedVector2Array([Vector2(-26, -42), Vector2(-68, -86), Vector2(-10, -54)]), profile["hair_color"])
	draw_colored_polygon(PackedVector2Array([Vector2(26, -42), Vector2(68, -86), Vector2(10, -54)]), profile["hair_color"])
	draw_colored_polygon(PackedVector2Array([Vector2(-68, 106), Vector2(-42, 6), Vector2(42, 6), Vector2(68, 106)]), hide)
	for y_crack in [24.0, 50.0, 76.0]:
		draw_line(Vector2(-28, y_crack), Vector2(28, y_crack + 8.0), magma, 3.2)
	# Fierce dragon snout & slit eyes
	draw_colored_polygon(PackedVector2Array([Vector2(-36, -48), Vector2(36, -48), Vector2(42, -10), Vector2(22, 22), Vector2(-22, 22), Vector2(-42, -10)]), hide.lightened(0.06))
	draw_colored_polygon(PackedVector2Array([Vector2(-24, -22), Vector2(-8, -17), Vector2(-18, -11)]), magma)
	draw_colored_polygon(PackedVector2Array([Vector2(24, -22), Vector2(8, -17), Vector2(18, -11)]), magma)
	draw_line(Vector2(-18, 10), Vector2(18, 10), magma, 3.0)


func _draw_bust_wailing_colossus() -> void:
	var stone: Color = profile["skin_color"]
	var soul: Color = profile["trim_color"]
	draw_rect(Rect2(Vector2(-74, 6), Vector2(148, 100)), stone, true)
	draw_rect(Rect2(Vector2(-46, -58), Vector2(92, 72)), stone.lightened(0.08), true)
	draw_line(Vector2(-40, -48), Vector2(-16, -12), soul, 3.2)
	draw_line(Vector2(40, -44), Vector2(16, -10), soul, 3.2)
	draw_circle(Vector2(0, -20), 19.0, Color("160b24"))
	draw_circle(Vector2(0, -20), 13.5, soul)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -31), Vector2(4.2, -20), Vector2(0, -9), Vector2(-4.2, -20)]), Color.WHITE)


func _draw_bust_king_warrior() -> void:
	var bronze: Color = profile["outfit_color"]
	var gold: Color = profile["trim_color"]
	# Golden sword wings behind shoulders
	for a_deg in [-135.0, -115.0, -65.0, -45.0]:
		var dir := Vector2.from_angle(deg_to_rad(a_deg))
		draw_line(dir * 26.0, dir * 92.0, gold, 5.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-80, 106), Vector2(-58, 18), Vector2(58, 18), Vector2(80, 106)]), bronze)
	draw_colored_polygon(PackedVector2Array([Vector2(-24, 18), Vector2(24, 18), Vector2(14, 96), Vector2(-14, 96)]), gold)
	draw_colored_polygon(PackedVector2Array([Vector2(-28, -44), Vector2(28, -44), Vector2(24, 10), Vector2(0, 20), Vector2(-24, 10)]), bronze.lightened(0.12))
	draw_colored_polygon(PackedVector2Array([Vector2(-28, -42), Vector2(-18, -74), Vector2(-7, -50), Vector2(0, -82), Vector2(7, -50), Vector2(18, -74), Vector2(28, -42)]), gold)
	draw_line(Vector2(-18, -18), Vector2(18, -18), Color.WHITE, 4.0)


func _draw_bust_doomsday_arbiter() -> void:
	var dark: Color = profile["outfit_color"]
	var crimson: Color = profile["trim_color"]
	var gold: Color = profile["hair_color"]
	draw_arc(Vector2(0, -22), 56.0, 0.0, TAU, 36, gold, 2.8, true)
	draw_arc(Vector2(0, -22), 46.0, 0.4, 5.4, 28, crimson, 2.8, true)
	for side_s in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(side_s * 22, -10), Vector2(side_s * 88, -56), Vector2(side_s * 74, -8)]), crimson.darkened(0.15))
		draw_colored_polygon(PackedVector2Array([Vector2(side_s * 24, 12), Vector2(side_s * 86, -8), Vector2(side_s * 70, 32)]), gold.darkened(0.2))
	draw_colored_polygon(PackedVector2Array([Vector2(-70, 106), Vector2(-44, 14), Vector2(0, -72), Vector2(44, 14), Vector2(70, 106)]), dark)
	draw_circle(Vector2(0, -20), 15.0, crimson)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -32), Vector2(4.2, -20), Vector2(0, -8), Vector2(-4.2, -20)]), Color.WHITE)
