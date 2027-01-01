extends StaticBody2D
class_name TerrainPillar

signal resonance_triggered(world_pos: Vector2, theme: String, radius: float)

const RESONANCE_COOLDOWN_DURATION: float = 7.5
const RESONANCE_RADIUS: float = 148.0

var theme_id: String = "ice_city"
var pillar_radius: float = 28.0
var resonance_cooldown: float = 0.0
var flash_timer: float = 0.0
var pulse_phase: float = 0.0
var resonance_trigger_count: int = 0


func _ready() -> void:
	add_to_group("terrain_pillars")
	collision_layer = 4
	collision_mask = 0
	pulse_phase = randf() * TAU


func _process(delta: float) -> void:
	pulse_phase += delta * 2.6
	if resonance_cooldown > 0.0:
		resonance_cooldown = maxf(resonance_cooldown - delta, 0.0)
	if flash_timer > 0.0:
		flash_timer = maxf(flash_timer - delta, 0.0)
	queue_redraw()


func configure(world_pos: Vector2, theme: String, radius_px: float = 28.0) -> void:
	global_position = world_pos
	theme_id = theme
	pillar_radius = radius_px
	resonance_cooldown = 0.0
	flash_timer = 0.0
	for child in get_children():
		child.queue_free()
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = pillar_radius
	col.shape = shape
	add_child(col)
	queue_redraw()


func is_resonance_ready() -> bool:
	return resonance_cooldown <= 0.0


func get_theme_accent() -> Color:
	match theme_id:
		"sand_cavern":
			return Color("ff8e42")
		"wailing_ridge":
			return Color("c978ff")
		"snow_peak":
			return Color("ffe082")
		"doomsday_altar":
			return Color("ff4f7b")
		_:
			return Color("78dcff")


func on_sword_hit(_hit_pos: Vector2 = Vector2.ZERO, _source_tag: String = "anmie") -> bool:
	if resonance_cooldown > 0.0:
		flash_timer = maxf(flash_timer, 0.09)
		queue_redraw()
		return false
	resonance_cooldown = RESONANCE_COOLDOWN_DURATION
	flash_timer = 0.34
	resonance_trigger_count += 1
	resonance_triggered.emit(global_position, theme_id, RESONANCE_RADIUS)
	queue_redraw()
	return true


func _draw() -> void:
	var r := pillar_radius
	var accent := get_theme_accent()
	var flash := flash_timer > 0.12

	# Ground shadow
	draw_set_transform(Vector2(4, 11), 0.0, Vector2(1.12, 0.54))
	draw_circle(Vector2.ZERO, r, Color(0.02, 0.03, 0.06, 0.56))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Sword-Terrain Resonance readiness rune ring (or cooldown recharge arc)
	if resonance_cooldown <= 0.0:
		var pulse_r := r + 6.5 + sin(pulse_phase) * 1.8
		draw_arc(Vector2.ZERO, pulse_r, 0.0, TAU, 36, Color(accent.r, accent.g, accent.b, 0.44), 2.0, true)
		for i in range(4):
			var a := pulse_phase * 0.45 + TAU * float(i) / 4.0
			var pip := Vector2.from_angle(a) * pulse_r
			draw_circle(pip, 2.4, accent)
	else:
		var ratio := clampf(1.0 - resonance_cooldown / RESONANCE_COOLDOWN_DURATION, 0.0, 1.0)
		draw_arc(Vector2.ZERO, r + 5.0, -PI * 0.5, -PI * 0.5 + TAU * ratio, 28, Color(accent.r, accent.g, accent.b, 0.24), 1.8, true)

	var hex := PackedVector2Array()
	for i in range(6):
		var a := TAU * float(i) / 6.0 - PI / 6.0
		hex.append(Vector2.from_angle(a) * r)

	match theme_id:
		"sand_cavern":
			# 黑龙窟熔脉断柱：黑曜岩基座 + 盘龙裂纹 + 炽热熔岩脉
			draw_colored_polygon(hex, Color.WHITE if flash else Color("3b2920"))
			draw_colored_polygon(
				PackedVector2Array([Vector2(-r * 0.72, r * 0.35), Vector2(-r * 0.54, -r * 1.05), Vector2(r * 0.48, -r * 1.12), Vector2(r * 0.74, r * 0.35)]),
				Color.WHITE if flash else Color("543b2c")
			)
			draw_polyline(PackedVector2Array([Vector2(-r * 0.38, -r * 0.92), Vector2(r * 0.05, -r * 0.24), Vector2(-r * 0.18, r * 0.42)]), Color("ff8c3b"), 3.0, true)
			draw_polyline(PackedVector2Array([Vector2(r * 0.26, -r * 0.78), Vector2(r * 0.05, -r * 0.24), Vector2(r * 0.42, r * 0.20)]), Color("ffd27d"), 2.0, true)
			draw_polyline(PackedVector2Array([hex[0], hex[1], hex[2], hex[3], hex[4], hex[5], hex[0]]), Color("d4a06a"), 2.2)
		"wailing_ridge":
			# 寂静与哀嚎之岭神弃断碑：高耸紫黑残碑 + 远古十字怨魂符文
			draw_colored_polygon(hex, Color.WHITE if flash else Color("231934"))
			var stele := PackedVector2Array([
				Vector2(-r * 0.58, r * 0.52),
				Vector2(-r * 0.52, -r * 1.18),
				Vector2(-r * 0.08, -r * 1.38),
				Vector2(r * 0.50, -r * 1.02),
				Vector2(r * 0.58, r * 0.52),
			])
			draw_colored_polygon(stele, Color.WHITE if flash else Color("34274d"))
			draw_polyline(stele, Color("a874f5"), 2.2, true)
			draw_line(Vector2(0, -r * 0.96), Vector2(0, r * 0.26), Color("df96ff"), 2.6)
			draw_line(Vector2(-r * 0.30, -r * 0.56), Vector2(r * 0.30, -r * 0.56), Color("df96ff"), 2.2)
			draw_line(Vector2(-r * 0.22, -r * 0.14), Vector2(r * 0.22, -r * 0.14), Color("df96ff"), 2.0)
		"snow_peak":
			# 银卷雪山剑冢冰碑：覆雪寒岩 + 斜插双古剑 + 王道金纹
			draw_colored_polygon(hex, Color.WHITE if flash else Color("2c3f59"))
			draw_colored_polygon(
				PackedVector2Array([Vector2(-r * 0.72, r * 0.28), Vector2(-r * 0.25, -r * 0.92), Vector2(r * 0.36, -r * 0.84), Vector2(r * 0.72, r * 0.28)]),
				Color.WHITE if flash else Color("5c7ea3")
			)
			# Crossed ancient greatswords embedded in snow rock
			draw_line(Vector2(-r * 0.56, -r * 1.32), Vector2(-r * 0.12, -r * 0.12), Color("d8ecff"), 3.6)
			draw_line(Vector2(-r * 0.64, -r * 1.04), Vector2(-r * 0.32, -r * 1.16), Color("ffd66b"), 2.6)
			draw_line(Vector2(r * 0.48, -r * 1.24), Vector2(r * 0.16, -r * 0.10), Color("ffe49c"), 3.4)
			draw_line(Vector2(r * 0.30, -r * 0.98), Vector2(r * 0.60, -r * 0.90), Color("ffd66b"), 2.6)
			draw_arc(Vector2(0, -r * 0.25), r * 0.52, PI * 1.05, PI * 1.95, 12, Color("eff9ff"), 4.0, true)
		"doomsday_altar":
			# 末日倒数崩碎浮空神坛柱：黑曜金边断柱 + 悬浮终焉裁决棱晶
			draw_colored_polygon(hex, Color.WHITE if flash else Color("240f1b"))
			draw_polyline(PackedVector2Array([hex[0], hex[1], hex[2], hex[3], hex[4], hex[5], hex[0]]), Color("f0c46c"), 2.4)
			var hover_y := -r * 0.72 + sin(pulse_phase * 1.4) * 3.2
			var prism := PackedVector2Array([
				Vector2(0, hover_y - r * 0.68),
				Vector2(r * 0.44, hover_y),
				Vector2(0, hover_y + r * 0.68),
				Vector2(-r * 0.44, hover_y),
			])
			draw_colored_polygon(prism, Color.WHITE if flash else Color("4a1228"))
			draw_polyline(PackedVector2Array([prism[0], prism[1], prism[2], prism[3], prism[0]]), Color("ff4f7b"), 2.4)
			draw_circle(Vector2(0, hover_y), 4.2, Color("ffe89e"))
		_:
			# 第1年 冰封都市寒冰晶簇柱：三棱高低交错冰晶尖塔
			draw_colored_polygon(hex, Color.WHITE if flash else Color(0.24, 0.48, 0.72, 0.92))
			var spire_main := PackedVector2Array([Vector2(0, -r * 1.36), Vector2(r * 0.46, r * 0.32), Vector2(-r * 0.46, r * 0.32)])
			var spire_l := PackedVector2Array([Vector2(-r * 0.66, -r * 0.88), Vector2(-r * 0.12, r * 0.42), Vector2(-r * 0.78, r * 0.24)])
			var spire_r := PackedVector2Array([Vector2(r * 0.64, -r * 0.94), Vector2(r * 0.78, r * 0.26), Vector2(r * 0.14, r * 0.42)])
			draw_colored_polygon(spire_l, Color.WHITE if flash else Color(0.48, 0.78, 0.98, 0.88))
			draw_colored_polygon(spire_r, Color.WHITE if flash else Color(0.42, 0.74, 0.96, 0.88))
			draw_colored_polygon(spire_main, Color.WHITE if flash else Color(0.74, 0.93, 1.0, 0.94))
			draw_line(Vector2(0, -r * 1.34), Vector2(0, r * 0.30), Color.WHITE, 1.8)
			draw_polyline(PackedVector2Array([hex[0], hex[1], hex[2], hex[3], hex[4], hex[5], hex[0]]), Color("d9f5ff"), 2.2)
