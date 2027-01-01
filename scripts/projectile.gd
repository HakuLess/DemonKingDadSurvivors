extends Area2D
class_name PrototypeProjectile

const MAX_TRAIL_POINTS: int = 9

var target: Node2D
var travel_direction: Vector2 = Vector2.RIGHT
var speed: float = 610.0
var damage: int = 2
var pierce_left: int = 1
var knockback_force: float = 155.0
var wave_kind: String = "anmie"
var sweep_radius: float = 0.0
var time_left: float = 2.2
var hit_targets: Dictionary = {}
var trail_points: Array[Vector2] = []


func _ready() -> void:
	add_to_group("projectiles")
	collision_mask = 6 # Layer 2 (Enemies) + Layer 3 (Terrain pillars)
	body_entered.connect(_on_body_entered)


func configure(
	start_position: Vector2,
	target_node: Node2D,
	hit_damage: int,
	pierce_count: int = 1,
	bolt_speed: float = 610.0,
	kind: String = "anmie",
	kb_force: float = 155.0
) -> void:
	global_position = start_position
	target = target_node
	damage = hit_damage
	pierce_left = maxi(pierce_count, 1)
	speed = bolt_speed
	wave_kind = kind
	knockback_force = kb_force
	if wave_kind == "moon_gate":
		sweep_radius = 48.0
		time_left = 1.65
	elif wave_kind == "void_anmie":
		sweep_radius = 28.0
	if is_instance_valid(target_node):
		var dir := start_position.direction_to(target_node.global_position)
		if dir.length_squared() > 0.001:
			travel_direction = dir
	rotation = travel_direction.angle()
	trail_points.clear()
	trail_points.append(start_position)


func configure_directional(
	start_position: Vector2,
	direction: Vector2,
	hit_damage: int,
	pierce_count: int,
	bolt_speed: float,
	kind: String,
	kb_force: float = 250.0
) -> void:
	global_position = start_position
	target = null
	travel_direction = direction.normalized() if direction.length_squared() > 0.001 else Vector2.RIGHT
	damage = hit_damage
	pierce_left = maxi(pierce_count, 1)
	speed = bolt_speed
	wave_kind = kind
	knockback_force = kb_force
	sweep_radius = 52.0 if wave_kind == "moon_gate" else 26.0
	time_left = 1.75
	rotation = travel_direction.angle()
	trail_points.clear()
	trail_points.append(start_position)


func _physics_process(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0:
		queue_free()
		return
	if is_instance_valid(target) and hit_targets.is_empty() and wave_kind != "moon_gate":
		var desired := global_position.direction_to(target.global_position)
		var turn_rate := 14.0 if wave_kind == "falling_leaf" else 10.0
		if desired.length_squared() > 0.001:
			travel_direction = travel_direction.slerp(desired, minf(delta * turn_rate, 1.0)).normalized()
	rotation = travel_direction.angle()
	global_position += travel_direction * speed * delta
	if trail_points.is_empty() or trail_points[trail_points.size() - 1].distance_squared_to(global_position) >= 36.0:
		trail_points.append(global_position)
		if trail_points.size() > MAX_TRAIL_POINTS:
			trail_points.pop_front()

	if sweep_radius > 0.0:
		_check_wide_sweep_hits()

	if absf(global_position.x) > 980.0 or absf(global_position.y) > 680.0:
		queue_free()
		return
	queue_redraw()


func _check_wide_sweep_hits() -> void:
	for pillar in get_tree().get_nodes_in_group("terrain_pillars"):
		if not is_instance_valid(pillar):
			continue
		var pnode := pillar as Node2D
		if pnode != null:
			var pr := float(pnode.get("pillar_radius")) if pnode.get("pillar_radius") != null else 28.0
			var peff := sweep_radius + pr
			if global_position.distance_squared_to(pnode.global_position) <= peff * peff:
				var pid := pnode.get_instance_id()
				if not hit_targets.has(pid):
					hit_targets[pid] = true
					if pnode.has_method("on_sword_hit"):
						pnode.call("on_sword_hit", global_position, wave_kind)
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate):
			continue
		var enemy := candidate as Node2D
		if enemy == null:
			continue
		var enemy_r := float(enemy.get("hit_radius")) if enemy.get("hit_radius") != null else 12.0
		var eff_r := sweep_radius + enemy_r * 0.55
		if global_position.distance_squared_to(enemy.global_position) <= eff_r * eff_r:
			_apply_hit(enemy)
			if pierce_left <= 0:
				return


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("terrain_pillars"):
		if body.has_method("on_sword_hit"):
			body.call("on_sword_hit", global_position, wave_kind)
		if wave_kind != "moon_gate":
			queue_free()
		return
	if body.is_in_group("enemies"):
		_apply_hit(body)


func _apply_hit(enemy: Node2D) -> void:
	var id := enemy.get_instance_id()
	if hit_targets.has(id):
		return
	hit_targets[id] = true
	var tag := "anmie"
	if wave_kind == "moon_gate":
		tag = "moon"
	elif wave_kind == "falling_leaf":
		tag = "luoye"
	enemy.call("take_damage", damage, travel_direction * knockback_force, tag)
	pierce_left -= 1
	if pierce_left <= 0:
		queue_free()


func _draw_ribbon_trail(base_color: Color, max_width: float) -> void:
	if trail_points.size() < 2:
		return
	var count := trail_points.size()
	for i in range(count - 1):
		var p0 := (trail_points[i] - global_position).rotated(-rotation)
		var p1 := (trail_points[i + 1] - global_position).rotated(-rotation)
		var t := float(i + 1) / float(count)
		var col := Color(base_color.r, base_color.g, base_color.b, base_color.a * t * t)
		draw_line(p0, p1, col, maxf(1.2, max_width * t), true)


func _draw() -> void:
	match wave_kind:
		"moon_gate":
			_draw_ribbon_trail(Color(0.54, 0.84, 1.0, 0.42), 24.0)
			draw_arc(Vector2(-8.0, 0.0), 42.0, -1.15, 1.15, 28, Color(0.54, 0.82, 1.0, 0.36), 11.0, true)
			draw_arc(Vector2(-5.0, 0.0), 42.0, -1.10, 1.10, 28, Color("d4eeff"), 5.2, true)
			draw_arc(Vector2(-3.0, 0.0), 42.0, -0.82, 0.82, 22, Color.WHITE, 2.4, true)
		"falling_leaf":
			_draw_ribbon_trail(Color(0.68, 0.98, 0.56, 0.62), 6.2)
			draw_colored_polygon(
				PackedVector2Array([Vector2(13, 0), Vector2(0, 5.4), Vector2(-11, 0), Vector2(0, -5.4)]),
				Color("b8f77c")
			)
			draw_line(Vector2(-9, 0), Vector2(12, 0), Color("fff9c4"), 1.8)
		"void_anmie":
			_draw_ribbon_trail(Color(0.86, 0.16, 0.52, 0.62), 13.5)
			draw_arc(Vector2(-4.0, 0.0), 22.0, -1.12, 1.12, 22, Color("16061a"), 8.5, true)
			draw_arc(Vector2(-2.0, 0.0), 22.0, -1.06, 1.06, 22, Color("ff2e6e"), 4.2, true)
			draw_arc(Vector2(0.0, 0.0), 22.0, -0.76, 0.76, 16, Color("ffb8e6"), 2.0, true)
		_:
			_draw_ribbon_trail(Color(0.92, 0.18, 0.34, 0.56), 8.2)
			draw_arc(Vector2(-3.0, 0.0), 12.0, -1.08, 1.08, 18, Color("220914"), 5.8, true)
			draw_arc(Vector2(-2.0, 0.0), 12.0, -1.02, 1.02, 18, Color("f03250"), 3.4, true)
			draw_arc(Vector2(-1.0, 0.0), 12.0, -0.72, 0.72, 14, Color("ffd2dc"), 1.8, true)
