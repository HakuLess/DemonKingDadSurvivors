extends Control
class_name SkillIcon

var icon_id: String = "anmie_damage"
var accent_color: Color = Color("e84a5f")


func configure(id: String, accent: Color, min_px: float = 68.0) -> void:
	icon_id = id
	accent_color = accent
	custom_minimum_size = Vector2(min_px, min_px)
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.46
	var scale_ratio := minf(size.x, size.y) / 68.0

	draw_circle(center, radius + 2.0, Color(accent_color.r, accent_color.g, accent_color.b, 0.24))
	draw_circle(center, radius, Color(0.08, 0.1, 0.16, 0.96))
	draw_arc(center, radius, 0.0, TAU, 40, accent_color, 2.2, true)
	draw_arc(center, radius - 4.0, 0.0, TAU, 36, Color(accent_color.r, accent_color.g, accent_color.b, 0.32), 1.0, true)

	draw_set_transform(center, 0.0, Vector2(scale_ratio, scale_ratio))
	match icon_id:
		"anmie_damage":
			_draw_anmie_icon(Vector2.ZERO)
		"jian_shang":
			_draw_shang_icon(Vector2.ZERO)
		"chongming":
			_draw_chongming_icon(Vector2.ZERO)
		"storm_wider":
			_draw_storm_wider_icon(Vector2.ZERO)
		"storm_stronger":
			_draw_storm_stronger_icon(Vector2.ZERO)
		"jian_lian":
			_draw_lian_icon(Vector2.ZERO)
		"jian_luoye":
			_draw_luoye_icon(Vector2.ZERO)
		"yue_zhi_fei":
			_draw_moon_gate_icon(Vector2.ZERO)
		"hell_nebula":
			_draw_nebula_eye_icon(Vector2.ZERO)
		"hell_minion":
			_draw_minion_armor_icon(Vector2.ZERO)
		"guardian_bread":
			_draw_guardian_icon(Vector2.ZERO)
		"snow_step":
			_draw_snow_step_icon(Vector2.ZERO)
		"evo_eclipse":
			_draw_evo_eclipse_icon(Vector2.ZERO)
		"evo_blood_web":
			_draw_evo_blood_web_icon(Vector2.ZERO)
		"evo_black_tempest":
			_draw_evo_black_tempest_icon(Vector2.ZERO)
		"dash_step":
			_draw_snow_step_icon(Vector2.ZERO)
		_:
			_draw_anmie_icon(Vector2.ZERO)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_anmie_icon(c: Vector2) -> void:
	draw_circle(c, 16.0, Color(0.88, 0.16, 0.26, 0.22))
	var dir := Vector2(0.7, -0.714).normalized()
	var n := dir.orthogonal()
	var tip := c + dir * 22.0
	var base := c - dir * 8.0
	draw_colored_polygon(PackedVector2Array([tip, base + n * 5.5, base - n * 5.5]), Color("1a1826"))
	draw_line(tip, base + n * 5.5, Color("ff465e"), 1.8)
	draw_line(tip, base - n * 5.5, Color("8e2438"), 1.4)
	draw_line(base, c - dir * 20.0, Color("3c3346"), 4.0)
	draw_line(base - n * 10.0, base + n * 10.0, Color("c49a5b"), 3.2)
	draw_circle(base, 4.8, Color("ff2948"))
	draw_line(base - dir * 2.6, base + dir * 2.6, Color("19040a"), 1.6)


func _draw_shang_icon(c: Vector2) -> void:
	for offset_idx in range(-1, 2):
		var shift := Vector2(float(offset_idx) * 5.0, float(-offset_idx) * 3.5)
		var alpha := 0.95 if offset_idx == 0 else 0.42
		var width := 3.4 if offset_idx == 0 else 1.6
		draw_line(c + Vector2(-19, 17) + shift, c + Vector2(20, -18) + shift, Color(0.86, 0.96, 1.0, alpha), width)
	var glint := c + Vector2(11, -10)
	draw_line(glint + Vector2(-7, 0), glint + Vector2(7, 0), Color.WHITE, 2.0)
	draw_line(glint + Vector2(0, -7), glint + Vector2(0, 7), Color.WHITE, 2.0)


func _draw_chongming_icon(c: Vector2) -> void:
	draw_arc(c, 16.0, 0.2, 2.3, 18, Color(0.45, 0.96, 0.84, 0.55), 1.6, true)
	draw_arc(c, 16.0, 3.3, 5.5, 18, Color(0.45, 0.96, 0.84, 0.55), 1.6, true)
	for i in range(3):
		var angle := TAU * float(i) / 3.0 - 0.5
		var pos := c + Vector2.from_angle(angle) * 12.0
		var tangent := Vector2.from_angle(angle + PI * 0.5)
		var normal := tangent.orthogonal()
		draw_colored_polygon(
			PackedVector2Array([pos + tangent * 11.0, pos - tangent * 7.0 + normal * 2.6, pos - tangent * 7.0 - normal * 2.6]),
			Color("88ffe6")
		)
		draw_line(pos - tangent * 7.0, pos - tangent * 11.5, Color("3bc9b0"), 2.0)


func _draw_storm_wider_icon(c: Vector2) -> void:
	for i in range(4):
		var start_a := TAU * float(i) / 4.0
		draw_arc(c, 12.5, start_a, start_a + 1.05, 14, Color("7fd8ff"), 2.6, true)
		var dir := Vector2.from_angle(start_a + 0.52)
		var p := c + dir * 20.5
		var s := dir.orthogonal()
		draw_colored_polygon(PackedVector2Array([p, p - dir * 5.5 + s * 4.0, p - dir * 5.5 - s * 4.0]), Color("bfefff"))
	draw_circle(c, 4.0, Color("dff7ff"))


func _draw_storm_stronger_icon(c: Vector2) -> void:
	draw_arc(c, 17.5, 0.3, 2.7, 18, Color("56bfff"), 2.8, true)
	draw_arc(c, 17.5, 3.45, 5.85, 18, Color("56bfff"), 2.8, true)
	draw_line(c + Vector2(-13, -13), c + Vector2(13, 13), Color("e6f8ff"), 3.2)
	draw_line(c + Vector2(-13, 13), c + Vector2(13, -13), Color("e6f8ff"), 3.2)
	draw_circle(c, 4.2, Color("80d8ff"))


func _draw_lian_icon(c: Vector2) -> void:
	# Fourth Sword: Lian - entangling crimson-violet sword threads web
	for i in range(6):
		var a := TAU * float(i) / 6.0
		var p1 := c + Vector2.from_angle(a) * 19.0
		var p2 := c + Vector2.from_angle(a + 2.1) * 19.0
		draw_line(p1, p2, Color(0.95, 0.52, 0.86, 0.85), 1.8)
	draw_arc(c, 11.0, 0.0, TAU, 24, Color("ff94d6"), 2.0, true)
	draw_circle(c, 3.5, Color("ffe0f5"))


func _draw_luoye_icon(c: Vector2) -> void:
	# Fifth Sword: Falling Leaf - golden-jade leaf blade slicing wind arc
	draw_arc(c + Vector2(-2, 2), 16.5, -0.8, 2.2, 18, Color(0.75, 0.96, 0.68, 0.52), 2.0, true)
	draw_colored_polygon(
		PackedVector2Array([
			c + Vector2(17, -15),
			c + Vector2(6, -1),
			c + Vector2(-13, 13),
			c + Vector2(-3, -6),
		]),
		Color("b8f57e")
	)
	draw_line(c + Vector2(-16, 16), c + Vector2(17, -15), Color("fff6b8"), 2.0)


func _draw_moon_gate_icon(c: Vector2) -> void:
	# Sixth Sword: Moon Gate - luminous crescent moon arc & gate pillars
	draw_arc(c + Vector2(-2, 0), 17.5, -1.35, 1.35, 24, Color("dceeff"), 4.6, true)
	draw_arc(c + Vector2(2, 0), 14.0, -1.2, 1.2, 20, Color("8ac6ff"), 2.0, true)
	draw_line(c + Vector2(-12, -14), c + Vector2(-12, 14), Color(0.75, 0.88, 1.0, 0.6), 2.0)
	draw_circle(c + Vector2(4, 0), 3.6, Color.WHITE)


func _draw_nebula_eye_icon(c: Vector2) -> void:
	# Fourth Hell: Nebula Right Eye - crimson-violet swirling nebula pupil
	draw_colored_polygon(
		PackedVector2Array([c + Vector2(-20, 0), c + Vector2(0, -12), c + Vector2(20, 0), c + Vector2(0, 12)]),
		Color("2a0b2e")
	)
	draw_arc(c, 13.0, -0.7, 0.7, 14, Color("e65cff"), 2.2, true)
	draw_arc(c, 13.0, PI - 0.7, PI + 0.7, 14, Color("e65cff"), 2.2, true)
	draw_circle(c, 7.2, Color("ff2e6e"))
	draw_arc(c, 5.2, 0.4, 4.2, 14, Color("ffb8ff"), 1.8, true)
	draw_line(c + Vector2(0, -5), c + Vector2(0, 5), Color("160318"), 2.0)


func _draw_minion_armor_icon(c: Vector2) -> void:
	# Fifth Hell: Black Armor & Shadow Thrall
	draw_colored_polygon(
		PackedVector2Array([
			c + Vector2(-13, -6),
			c + Vector2(-18, -18),
			c + Vector2(-5, -12),
			c + Vector2(5, -12),
			c + Vector2(18, -18),
			c + Vector2(13, -6),
			c + Vector2(11, 14),
			c + Vector2(0, 19),
			c + Vector2(-11, 14),
		]),
		Color("231c34")
	)
	draw_polyline(
		PackedVector2Array([
			c + Vector2(-13, -6),
			c + Vector2(-18, -18),
			c + Vector2(-5, -12),
			c + Vector2(5, -12),
			c + Vector2(18, -18),
			c + Vector2(13, -6),
		]),
		Color("b284ff"),
		2.0
	)
	draw_circle(c + Vector2(-4.5, 1.0), 2.3, Color("ff3b6b"))
	draw_circle(c + Vector2(4.5, 1.0), 2.3, Color("ff3b6b"))


func _draw_guardian_icon(c: Vector2) -> void:
	draw_colored_polygon(
		PackedVector2Array([c + Vector2(0, -19), c + Vector2(16, -12), c + Vector2(13, 7), c + Vector2(0, 20), c + Vector2(-13, 7), c + Vector2(-16, -12)]),
		Color(0.28, 0.18, 0.24, 0.95)
	)
	draw_polyline(
		PackedVector2Array([c + Vector2(0, -19), c + Vector2(16, -12), c + Vector2(13, 7), c + Vector2(0, 20), c + Vector2(-13, 7), c + Vector2(-16, -12), c + Vector2(0, -19)]),
		Color("f4b978"),
		2.2
	)
	draw_circle(c + Vector2(0, 5), 7.5, Color("f5ead6"))
	draw_circle(c + Vector2(0, -3), 5.6, Color("ffe5d4"))
	draw_arc(c + Vector2(0, -4), 5.8, PI, TAU, 14, Color("f59ab5"), 3.6, true)
	draw_circle(c + Vector2(-2.0, -2.5), 1.2, Color("4ad07c"))
	draw_circle(c + Vector2(2.0, -2.5), 1.2, Color("4ad07c"))


func _draw_snow_step_icon(c: Vector2) -> void:
	draw_line(c + Vector2(-19, -7), c + Vector2(-3, -7), Color("9beeff"), 2.2)
	draw_line(c + Vector2(-21, 1), c + Vector2(-6, 1), Color("67d4f2"), 2.0)
	draw_line(c + Vector2(-17, 9), c + Vector2(-4, 9), Color("9beeff"), 1.8)
	draw_colored_polygon(
		PackedVector2Array([c + Vector2(0, -13), c + Vector2(9, -13), c + Vector2(8, 3), c + Vector2(19, 8), c + Vector2(18, 14), c + Vector2(-2, 14)]),
		Color("d8f8ff")
	)


func _draw_evo_eclipse_icon(c: Vector2) -> void:
	# 双途奥义·虚无噬月（月之扉 × 星云右眼）
	draw_circle(c, 19.0, Color(0.55, 0.08, 0.28, 0.35))
	draw_arc(c + Vector2(-2, 0), 18.5, -1.55, 1.55, 28, Color("ff3b78"), 5.2, true)
	draw_arc(c + Vector2(2, 0), 14.5, -1.35, 1.35, 22, Color("ffd46b"), 2.2, true)
	draw_circle(c + Vector2(-1, 0), 7.2, Color("14051a"))
	draw_arc(c + Vector2(-1, 0), 7.5, 0.0, TAU, 24, Color("e65cff"), 1.8, true)
	draw_circle(c + Vector2(-1, 0), 2.4, Color("ffd8ff"))


func _draw_evo_blood_web_icon(c: Vector2) -> void:
	# 双途奥义·血狱剑网（第四剑·恋 × 第二剑·虫鸣）
	draw_circle(c, 18.0, Color(0.68, 0.12, 0.36, 0.28))
	for i in range(6):
		var a := TAU * float(i) / 6.0
		var p1 := c + Vector2.from_angle(a) * 19.5
		var p2 := c + Vector2.from_angle(a + 2.1) * 19.5
		draw_line(p1, p2, Color("ff529a"), 2.0)
		var bpos := c + Vector2.from_angle(a + 0.5) * 14.0
		var tan_v := Vector2.from_angle(a + 0.5 + PI * 0.5)
		var nrm_v := tan_v.orthogonal()
		draw_colored_polygon(
			PackedVector2Array([bpos + tan_v * 8.5, bpos - tan_v * 4.5 + nrm_v * 2.4, bpos - tan_v * 4.5 - nrm_v * 2.4]),
			Color("ffe69c")
		)
	draw_circle(c, 4.2, Color("ff2e63"))


func _draw_evo_black_tempest_icon(c: Vector2) -> void:
	# 双途奥义·黑岚断界（第三剑·夏岚 × 第五剑·落叶）
	draw_circle(c, 18.5, Color(0.24, 0.08, 0.34, 0.42))
	for i in range(4):
		var a := TAU * float(i) / 4.0 + 0.3
		draw_arc(c, 15.0, a, a + 1.15, 16, Color("ff4f88"), 3.2, true)
		var lpos := c + Vector2.from_angle(a + 0.6) * 17.5
		var ldir := Vector2.from_angle(a + 1.2)
		var ln := ldir.orthogonal()
		draw_colored_polygon(
			PackedVector2Array([lpos + ldir * 6.5, lpos + ln * 2.6, lpos - ldir * 5.0, lpos - ln * 2.6]),
			Color("c8ff88")
		)
	draw_circle(c, 4.5, Color("ffd86b"))
