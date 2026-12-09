extends Node2D

var effect := "steam"
var elapsed := 0.0
var lifetime := 0.85
var continuous := false

static func attach(parent: Node, at: Vector2, kind: String, pixel_scale := 1.0, looped := false) -> Node2D:
	var art := new()
	art.position = at
	art.scale = Vector2.ONE * pixel_scale
	art.effect = kind
	art.continuous = looped
	parent.add_child(art)
	return art

func _process(delta: float) -> void:
	elapsed += delta
	if not continuous and elapsed >= lifetime:
		queue_free()
		return
	if is_visible_in_tree():
		queue_redraw()

func _draw() -> void:
	var age := clampf(elapsed / lifetime, 0.0, 1.0)
	match effect:
		"oil":
			for i in 4:
				var rise := fposmod(elapsed * 1.9 + i * 0.26, 1.0)
				var p := Vector2(i * 7 - 10, -roundf(rise * 15.0))
				draw_rect(Rect2(p, Vector2(3, 3)), Color(1.0, 0.80, 0.47, sin(rise * PI) * 0.72), false)
		"glint":
			var p := Vector2(roundf(age * 5.0), -roundf(age * 7.0))
			var gold := Color(1.0, 0.84, 0.48, 1.0 - age)
			draw_rect(Rect2(p + Vector2(-4, -1), Vector2(9, 3)), gold)
			draw_rect(Rect2(p + Vector2(-1, -4), Vector2(3, 9)), gold)
		"puff":
			var p := Vector2(roundf(age * 9.0), -roundf(age * 8.0))
			var cream := Color(0.98, 0.84, 0.68, (1.0 - age) * 0.75)
			draw_rect(Rect2(p, Vector2(6, 4)), cream)
			draw_rect(Rect2(p + Vector2(1, -2), Vector2(3, 7)), cream)
		_:
			for i in 3:
				var rise := clampf(age * 1.3 - i * 0.16, 0.0, 1.0)
				var p := Vector2(i * 6 - 7 + roundf(sin(rise * 5.0) * 3.0), -roundf(rise * 16.0))
				var vapor := Color(1.0, 0.93, 0.79, sin(rise * PI) * 0.68)
				draw_rect(Rect2(p, Vector2(3, 4)), vapor)
				draw_rect(Rect2(p + Vector2(1, -3), Vector2(2, 3)), vapor)
