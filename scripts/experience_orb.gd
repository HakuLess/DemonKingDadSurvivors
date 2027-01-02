extends Node2D
class_name PrototypeExperienceOrb

var amount: int = 1
var force_vacuum: bool = false


func _ready() -> void:
	add_to_group("experience_orbs")


func _draw() -> void:
	var is_high := amount >= 3
	var s := 1.35 if is_high else (1.12 if amount == 2 else 1.0)
	var fill := Color("ffd46b") if is_high else (Color("7be0ff") if amount == 2 else Color("9de8bd"))
	draw_colored_polygon(
		PackedVector2Array([Vector2(0, -8 * s), Vector2(7 * s, 0), Vector2(0, 8 * s), Vector2(-7 * s, 0)]),
		fill
	)
	draw_circle(Vector2(-2 * s, -2 * s), 1.7 * s, Color.WHITE)
