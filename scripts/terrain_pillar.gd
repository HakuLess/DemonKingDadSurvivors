extends StaticBody2D
class_name TerrainPillar

var theme_id: String = "ice_city"
var pillar_radius: float = 28.0


func _ready() -> void:
	add_to_group("terrain_pillars")
	collision_layer = 4
	collision_mask = 0


func configure(world_pos: Vector2, theme: String, radius_px: float = 28.0) -> void:
	global_position = world_pos
	theme_id = theme
	pillar_radius = radius_px
	for child in get_children():
		child.queue_free()
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = pillar_radius
	col.shape = shape
	add_child(col)
	queue_redraw()


func _draw() -> void:
	# Ground shadow
	draw_set_transform(Vector2(4, 10), 0.0, Vector2(1.05, 0.55))
	draw_circle(Vector2.ZERO, pillar_radius, Color(0.02, 0.03, 0.06, 0.52))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var r := pillar_radius
	var hex := PackedVector2Array()
	for i in range(6):
		var a := TAU * float(i) / 6.0 - PI / 6.0
		hex.append(Vector2.from_angle(a) * r)

	match theme_id:
		"sand_cavern":
			draw_colored_polygon(hex, Color("5c4634"))
			draw_polyline(PackedVector2Array([hex[0], hex[1], hex[2], hex[3], hex[4], hex[5], hex[0]]), Color("c99e6e"), 2.4)
			draw_line(Vector2(-r * 0.45, -r * 0.2), Vector2(r * 0.35, r * 0.3), Color("36261a"), 2.0)
		"wailing_ridge":
			draw_colored_polygon(hex, Color("2d2240"))
			draw_polyline(PackedVector2Array([hex[0], hex[1], hex[2], hex[3], hex[4], hex[5], hex[0]]), Color("9c6be6"), 2.4)
			draw_circle(Vector2.ZERO, r * 0.32, Color(0.76, 0.42, 1.0, 0.55))
		"doomsday_altar":
			draw_colored_polygon(hex, Color("2e1420"))
			draw_polyline(PackedVector2Array([hex[0], hex[1], hex[2], hex[3], hex[4], hex[5], hex[0]]), Color("e84a6f"), 2.6)
			draw_line(Vector2(0, -r * 0.55), Vector2(0, r * 0.55), Color("ff6e8e"), 2.2)
		_:
			# Glacial ice crystal pillar (Year 1 & Year 5)
			draw_colored_polygon(hex, Color(0.32, 0.56, 0.78, 0.88))
			var inner_hex := PackedVector2Array()
			for p in hex:
				inner_hex.append(p * 0.58)
			draw_colored_polygon(inner_hex, Color(0.66, 0.88, 1.0, 0.75))
			draw_polyline(PackedVector2Array([hex[0], hex[1], hex[2], hex[3], hex[4], hex[5], hex[0]]), Color("d4f2ff"), 2.4)
