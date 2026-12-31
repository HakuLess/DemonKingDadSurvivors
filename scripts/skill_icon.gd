extends Control
class_name SkillIcon

var icon_id: String = "anmie_damage"
var accent_color: Color = Color("e84a5f")


func configure(id: String, accent: Color) -> void:
	icon_id = id
	accent_color = accent
	custom_minimum_size = Vector2(68, 68)
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.46

	# Emblem background & framed rim
	draw_circle(center, radius + 2.0, Color(accent_color.r, accent_color.g, accent_color.b, 0.24))
	draw_circle(center, radius, Color(0.08, 0.1, 0.16, 0.96))
	draw_arc(center, radius, 0.0, TAU, 40, accent_color, 2.2, true)
	draw_arc(center, radius - 4.0, 0.0, TAU, 36, Color(accent_color.r, accent_color.g, accent_color.b, 0.32), 1.0, true)

	match icon_id:
		"anmie_damage":
			_draw_anmie_icon(center)
		"jian_shang":
			_draw_shang_icon(center)
		"chongming":
			_draw_chongming_icon(center)
		"storm_wider":
			_draw_storm_wider_icon(center)
		"storm_stronger":
			_draw_storm_stronger_icon(center)
		"guardian_bread":
			_draw_guardian_icon(center)
		"snow_step":
			_draw_snow_step_icon(center)
		_:
			_draw_anmie_icon(center)


func _draw_anmie_icon(c: Vector2) -> void:
	# Crimson aura behind Dark Sword Anmie
	draw_circle(c, 16.0, Color(0.88, 0.16, 0.26, 0.22))
	# Diagonal pitch-black greatsword blade with blood-red edge
	var dir := Vector2(0.7, -0.714).normalized()
	var n := dir.orthogonal()
	var tip := c + dir * 22.0
	var base := c - dir * 8.0
	draw_colored_polygon(
		PackedVector2Array([tip, base + n * 5.5, base - n * 5.5]),
		Color("1a1826")
	)
	draw_line(tip, base + n * 5.5, Color("ff465e"), 1.8)
	draw_line(tip, base - n * 5.5, Color("8e2438"), 1.4)
	# Hilt & crossguard
	draw_line(base, c - dir * 20.0, Color("3c3346"), 4.0)
	draw_line(base - n * 10.0, base + n * 10.0, Color("c49a5b"), 3.2)
	# Blood Eye on crossguard
	draw_circle(base, 4.8, Color("ff2948"))
	draw_line(base - dir * 2.6, base + dir * 2.6, Color("19040a"), 1.6)


func _draw_shang_icon(c: Vector2) -> void:
	# First Sword: Shang - instant lethal flash & triple afterimages
	for offset_idx in range(-1, 2):
		var shift := Vector2(float(offset_idx) * 5.0, float(-offset_idx) * 3.5)
		var alpha := 0.95 if offset_idx == 0 else 0.42
		var width := 3.4 if offset_idx == 0 else 1.6
		draw_line(c + Vector2(-19, 17) + shift, c + Vector2(20, -18) + shift, Color(0.86, 0.96, 1.0, alpha), width)
	# Star glint at tip
	var glint := c + Vector2(11, -10)
	draw_line(glint + Vector2(-7, 0), glint + Vector2(7, 0), Color.WHITE, 2.0)
	draw_line(glint + Vector2(0, -7), glint + Vector2(0, 7), Color.WHITE, 2.0)


func _draw_chongming_icon(c: Vector2) -> void:
	# Second Sword: Chongming - orbiting phantom rapiers & sound-wave ring
	draw_arc(c, 16.0, 0.2, 2.3, 18, Color(0.45, 0.96, 0.84, 0.55), 1.6, true)
	draw_arc(c, 16.0, 3.3, 5.5, 18, Color(0.45, 0.96, 0.84, 0.55), 1.6, true)
	for i in range(3):
		var angle := TAU * float(i) / 3.0 - 0.5
		var pos := c + Vector2.from_angle(angle) * 12.0
		var tangent := Vector2.from_angle(angle + PI * 0.5)
		var normal := tangent.orthogonal()
		draw_colored_polygon(
			PackedVector2Array([
				pos + tangent * 11.0,
				pos - tangent * 7.0 + normal * 2.6,
				pos - tangent * 7.0 - normal * 2.6,
			]),
			Color("88ffe6")
		)
		draw_line(pos - tangent * 7.0, pos - tangent * 11.5, Color("3bc9b0"), 2.0)


func _draw_storm_wider_icon(c: Vector2) -> void:
	# Third Sword: Summer Storm (Range expansion) - cyclone + 4 outward arrows
	for i in range(4):
		var start_a := TAU * float(i) / 4.0
		draw_arc(c, 12.5, start_a, start_a + 1.05, 14, Color("7fd8ff"), 2.6, true)
		var dir := Vector2.from_angle(start_a + 0.52)
		var p := c + dir * 20.5
		var s := dir.orthogonal()
		draw_colored_polygon(
			PackedVector2Array([p, p - dir * 5.5 + s * 4.0, p - dir * 5.5 - s * 4.0]),
			Color("bfefff")
		)
	draw_circle(c, 4.0, Color("dff7ff"))


func _draw_storm_stronger_icon(c: Vector2) -> void:
	# Third Sword: Summer Storm (Power) - twin vortex + blazing X cross slash
	draw_arc(c, 17.5, 0.3, 2.7, 18, Color("56bfff"), 2.8, true)
	draw_arc(c, 17.5, 3.45, 5.85, 18, Color("56bfff"), 2.8, true)
	draw_line(c + Vector2(-13, -13), c + Vector2(13, 13), Color("e6f8ff"), 3.2)
	draw_line(c + Vector2(-13, 13), c + Vector2(13, -13), Color("e6f8ff"), 3.2)
	draw_circle(c, 4.2, Color("80d8ff"))


func _draw_guardian_icon(c: Vector2) -> void:
	# Dad's Protection - shield framing pink-haired baby Bread
	draw_colored_polygon(
		PackedVector2Array([
			c + Vector2(0, -19),
			c + Vector2(16, -12),
			c + Vector2(13, 7),
			c + Vector2(0, 20),
			c + Vector2(-13, 7),
			c + Vector2(-16, -12),
		]),
		Color(0.28, 0.18, 0.24, 0.95)
	)
	draw_polyline(
		PackedVector2Array([
			c + Vector2(0, -19),
			c + Vector2(16, -12),
			c + Vector2(13, 7),
			c + Vector2(0, 20),
			c + Vector2(-13, 7),
			c + Vector2(-16, -12),
			c + Vector2(0, -19),
		]),
		Color("f4b978"),
		2.2
	)
	# Swaddle & pink hair
	draw_circle(c + Vector2(0, 5), 7.5, Color("f5ead6"))
	draw_circle(c + Vector2(0, -3), 5.6, Color("ffe5d4"))
	draw_arc(c + Vector2(0, -4), 5.8, PI, TAU, 14, Color("f59ab5"), 3.6, true)
	draw_circle(c + Vector2(-2.0, -2.5), 1.2, Color("4ad07c"))
	draw_circle(c + Vector2(2.0, -2.5), 1.2, Color("4ad07c"))


func _draw_snow_step_icon(c: Vector2) -> void:
	# Snow Step - swift boot silhouette & frost wind lines
	draw_line(c + Vector2(-19, -7), c + Vector2(-3, -7), Color("9beeff"), 2.2)
	draw_line(c + Vector2(-21, 1), c + Vector2(-6, 1), Color("67d4f2"), 2.0)
	draw_line(c + Vector2(-17, 9), c + Vector2(-4, 9), Color("9beeff"), 1.8)
	draw_colored_polygon(
		PackedVector2Array([
			c + Vector2(0, -13),
			c + Vector2(9, -13),
			c + Vector2(8, 3),
			c + Vector2(19, 8),
			c + Vector2(18, 14),
			c + Vector2(-2, 14),
		]),
		Color("d8f8ff")
	)
