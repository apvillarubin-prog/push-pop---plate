extends Node2D

const UI = preload("res://game/ui/style.gd")
var icon: Texture2D
var dish := ""
var targeted := false
var opacity := 1.0
var age := 0.0

func update_marker(nearby: bool, needed: bool, delta: float) -> void:
	targeted = needed
	opacity = move_toward(opacity, 0.0 if nearby else 1.0, delta * 6.0)
	age += delta
	queue_redraw()

func _draw() -> void:
	if not icon or opacity <= 0.01:
		return
	var p := Vector2(0, -roundf(1.5 * sin(age * 2.4)))
	draw_circle(p + Vector2(1, 2), 20.0, Color(UI.INK, opacity * 0.42))
	draw_circle(p, 20.0, Color(UI.INK, opacity))
	draw_circle(p, 18.0, Color(UI.AMBER if targeted else UI.CREAM, opacity))
	draw_circle(p, 15.0, Color(UI.CREAM, opacity))
	match dish:
		"Pizza":
			_slice(p)
		"Fried Chicken":
			_drumstick(p)
		_:
			draw_texture_rect(icon, Rect2(p - Vector2(12, 12), Vector2(24, 24)), false, Color(1, 1, 1, opacity))

func _slice(p: Vector2) -> void:
	draw_set_transform(p)
	draw_colored_polygon(PackedVector2Array([Vector2(-11, -9), Vector2(10, -9), Vector2(12, -3), Vector2(0, 12), Vector2(-12, -3)]), Color(UI.INK, opacity))
	draw_colored_polygon(PackedVector2Array([Vector2(-9, -7), Vector2(9, -7), Vector2(10, -3), Vector2(0, 9), Vector2(-10, -3)]), Color(UI.AMBER, opacity))
	draw_rect(Rect2(-9, -7, 18, 3), Color(0.68, 0.34, 0.15, opacity))
	for topping in [Vector2(-5, -2), Vector2(3, -3), Vector2(-1, 3)]:
		draw_rect(Rect2(topping, Vector2(3, 3)), Color(0.72, 0.23, 0.16, opacity))

func _drumstick(p: Vector2) -> void:
	draw_set_transform(p)
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -9), Vector2(-1, -11), Vector2(5, -7), Vector2(6, -2), Vector2(3, 3), Vector2(-4, 6), Vector2(-11, 1)]), Color(UI.INK, opacity))
	draw_polyline(PackedVector2Array([Vector2(1, 0), Vector2(9, 8), Vector2(11, 6)]), Color(UI.INK, opacity), 6)
	draw_polyline(PackedVector2Array([Vector2(1, 0), Vector2(9, 8), Vector2(11, 6)]), Color(UI.CREAM, opacity), 3)
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -7), Vector2(-1, -9), Vector2(3, -6), Vector2(4, -2), Vector2(2, 1), Vector2(-4, 4), Vector2(-9, 0)]), Color(0.75, 0.42, 0.18, opacity))
	draw_rect(Rect2(-7, -6, 5, 2), Color(UI.AMBER, opacity))
