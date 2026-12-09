extends Node2D

const CHEF = preload("res://assets/characters/new_chef.tres")
const BURGER = preload("res://assets/food/burger.png")
const ENTRANCE := Vector2(944, 428)
const AISLE := Vector2(944, 720)
const COUNTER_AISLE := Vector2(1376, 720)
const SERVE_AT := Vector2(1376, 890)
const COUNTER_TOP := Vector2(1282, 827)
const CARRY_OFFSET := Vector2(-47, -63)

var chef := AnimatedSprite2D.new()
var plated_burger := Node2D.new()
var carrying := false
var steam_age := 4.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	chef.sprite_frames = CHEF
	chef.offset.y = -55
	chef.scale = Vector2(1.45, 1.45)
	add_child(chef)
	var plate := Polygon2D.new()
	plate.color = Color("#fff0ca")
	plate.polygon = PackedVector2Array([
		Vector2(-25, 9), Vector2(25, 9), Vector2(25, 13), Vector2(19, 13),
		Vector2(19, 17), Vector2(-19, 17), Vector2(-19, 13), Vector2(-25, 13),
	])
	plated_burger.add_child(plate)
	var burger := Sprite2D.new()
	burger.texture = BURGER
	burger.scale = Vector2(50, 50) / maxf(BURGER.get_width(), BURGER.get_height())
	burger.position.y = -5
	plated_burger.add_child(burger)
	add_child(plated_burger)
	_begin_scene()


func _begin_scene() -> void:
	chef.position = ENTRANCE
	chef.play("walk_down")
	chef.modulate.a = 0.0
	plated_burger.position = ENTRANCE + CARRY_OFFSET
	plated_burger.modulate.a = 0.0
	carrying = true
	steam_age = 4.0
	var scene := create_tween()
	scene.tween_property(chef, "modulate:a", 1.0, 0.3)
	scene.tween_property(chef, "position", AISLE, 1.4)
	scene.tween_callback(chef.play.bind(&"walk_right"))
	scene.tween_property(chef, "position", COUNTER_AISLE, 2.05)
	scene.tween_callback(chef.play.bind(&"walk_down"))
	scene.tween_property(chef, "position", SERVE_AT, 0.8)
	scene.tween_callback(_put_down)
	scene.tween_property(plated_burger, "position", COUNTER_TOP, 0.28)
	scene.tween_callback(func(): steam_age = 0.0)
	scene.tween_interval(0.92)
	scene.tween_callback(chef.play.bind(&"walk_up"))
	scene.tween_property(chef, "position", COUNTER_AISLE, 0.8)
	scene.tween_callback(chef.play.bind(&"walk_left"))
	scene.tween_property(chef, "position", AISLE, 2.05)
	scene.tween_callback(chef.play.bind(&"walk_up"))
	scene.tween_property(chef, "position", ENTRANCE, 1.4)
	scene.tween_property(chef, "modulate:a", 0.0, 0.3)
	scene.tween_interval(1.6)
	scene.tween_property(plated_burger, "modulate:a", 0.0, 0.45)
	scene.tween_interval(0.75)
	scene.tween_callback(_begin_scene)


func _put_down() -> void:
	chef.play("idle")
	carrying = false
	plated_burger.position = chef.position + CARRY_OFFSET


func _process(delta: float) -> void:
	if carrying:
		plated_burger.position = (chef.position + CARRY_OFFSET).round()
		plated_burger.modulate.a = chef.modulate.a
	if steam_age < 3.5:
		steam_age = minf(3.5, steam_age + delta)
		queue_redraw()


func _draw() -> void:
	for i in 3:
		var age := steam_age - i * 0.48
		if age < 0.0 or age > 1.8:
			continue
		var pos := COUNTER_TOP + Vector2(sin(age * 4.0 + i) * 10.0 + i * 7.0 - 7.0, -25.0 - age * 28.0)
		draw_rect(Rect2(pos.snapped(Vector2(4, 4)), Vector2(8, 8)),
			Color(1.0, 0.94, 0.81, sin(age * PI / 1.8) * 0.62))
