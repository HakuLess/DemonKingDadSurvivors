extends Node2D
class_name PrototypeExperienceOrb

var amount: int = 1


func _ready() -> void:
	add_to_group("experience_orbs")


func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(0, -8), Vector2(7, 0), Vector2(0, 8), Vector2(-7, 0)]), Color("9de8bd"))
	draw_circle(Vector2(-2, -2), 1.6, Color.WHITE)
