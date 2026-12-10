extends Node2D

signal opened

const INK := Color("#292324")
const TRIM := Color("#548373")
const TRIM_LIGHT := Color("#8eb39a")
const TRIM_SHADE := Color("#304c44")
const LIGHT := Color("#ffe39a")

var swing := 0.0:
	set(value):
		swing = value
		queue_redraw()
var motion: Tween

func open(hold_seconds := 0.22) -> void:
	opened.emit()
	if motion:
		motion.kill()
	motion = create_tween()
	motion.tween_property(self, "swing", 1.0, 0.16)
	motion.tween_interval(hold_seconds)
	motion.tween_property(self, "swing", 0.0, 0.24)

func _draw() -> void:
	# Both walls end at the 84-pixel sill. The green jambs leave 72 clear pixels.
	var wall := Color("#302624")
	draw_rect(Rect2(-77, 6, 35, 10), wall)
	draw_rect(Rect2(42, 6, 35, 10), wall)
	draw_colored_polygon(PackedVector2Array([Vector2(-35, 3), Vector2(35, 3),
		Vector2(47, -25), Vector2(-47, -25)]), Color(1.0, 0.77, 0.39, 0.18))
	draw_rect(Rect2(-42, -15, 84, 28), INK)
	draw_rect(Rect2(-36, -11, 72, 23), Color("#584939"))
	draw_rect(Rect2(-35, -5, 70, 16), Color("#c29860"))
	draw_rect(Rect2(-35, 3, 70, 8), LIGHT)
	draw_rect(Rect2(-35, 10, 70, 2), Color("#fff0b5"))
	for x in [-44, 36]:
		draw_rect(Rect2(x, -17, 8, 31), TRIM_SHADE)
		draw_rect(Rect2(x + 2, -15, 4, 26), TRIM)
		draw_rect(Rect2(x + 2, -15, 2, 24), TRIM_LIGHT)
	draw_rect(Rect2(-43, -18, 86, 3), TRIM_SHADE)
	var hinge := Vector2(-36, 6)
	var angle := lerpf(-0.55, -1.39, swing)
	var tip := (hinge + Vector2.from_angle(angle) * 54.0).round()
	var rise := Vector2(0, -11)
	draw_colored_polygon(PackedVector2Array([hinge, tip, tip + rise, hinge + rise]), INK)
	draw_colored_polygon(PackedVector2Array([hinge + Vector2(3, -2), tip + Vector2(-3, -2),
		tip + rise + Vector2(-3, 2), hinge + rise + Vector2(3, 2)]), TRIM)
	draw_line(hinge.lerp(tip, 0.22) + Vector2(0, -6), hinge.lerp(tip, 0.72) + Vector2(0, -6), LIGHT, 3)
	draw_rect(Rect2(hinge + Vector2(-2, -10), Vector2(4, 12)), Color("#91724c"))
