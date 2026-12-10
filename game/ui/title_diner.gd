extends Node2D

const CHEF_SCENE = preload("res://game/world/Chef.tscn")
const CUSTOMER_ART = preload("res://game/world/customer_art.gd")
const PIXEL_FX = preload("res://game/world/pixel_fx.gd")
const SERVICE_DOOR_ART = preload("res://game/world/service_door.gd")
const ENTRANCE := Vector2(495, 165)
const ENTRY_AISLE := Vector2(495, 253)
const SERVICE_DOOR := Vector2(674, 524)
const BEHIND_DOOR := Vector2(674, 554)
const DOOR_APPROACH := Vector2(710, 487)
const DINER_AISLE := Vector2(710, 288)
const CHEF_SPEED := 91.0
const GUEST_SPEED := 76.0
const DISHES := ["Burger", "Pizza", "Fried Chicken"]
const SEATS := [Vector2(649, 203), Vector2(727, 203), Vector2(849, 203)]
const SERVE_FROM := [Vector2(668, 288), Vector2(717, 288), Vector2(868, 288)]
const TABLE_PLATES := [Vector2(677, 184), Vector2(707, 194), Vector2(881, 187)]

var chef := Node2D.new()
var service_door := SERVICE_DOOR_ART.new()
var chef_sprite: AnimatedSprite2D
var tray := Node2D.new()
var customers: Array[AnimatedSprite2D] = []
var seated: Array[bool] = [false, false, false]
var plates: Array[Node2D] = []
var elapsed := 0.0
var cast_offset := 0


func _ready() -> void:
	# Use the same room-space scale and vertical origin as a playable shift.
	scale = Vector2.ONE * Display.ART_SCALE
	position.y = Display.EXTRA_HEIGHT * Display.ART_SCALE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var gameplay_chef := CHEF_SCENE.instantiate()
	chef_sprite = gameplay_chef.get_node("Sprite")
	gameplay_chef.remove_child(chef_sprite)
	gameplay_chef.free()
	chef.add_child(chef_sprite)
	add_child(chef)
	for dish in DISHES:
		var guest := AnimatedSprite2D.new()
		guest.scale = Vector2.ONE * 1.72
		guest.offset.y = -31.0 / 1.72
		add_child(guest)
		customers.append(guest)
		var plate := _make_plate(dish)
		add_child(plate)
		plates.append(plate)
	chef.add_child(tray)
	service_door.position = SERVICE_DOOR
	add_child(service_door)
	_begin_scene()


func _make_plate(dish: String) -> Node2D:
	var plate := Node2D.new()
	var rim := Polygon2D.new()
	rim.color = Color("#fff0ca")
	rim.polygon = PackedVector2Array([Vector2(-14, 0), Vector2(14, 0), Vector2(11, 3), Vector2(-11, 3)])
	plate.add_child(rim)
	var food := Sprite2D.new()
	food.texture = DinerUI.dish_icon(dish)
	var extent := food.texture.get_size()
	food.scale = Vector2.ONE * 26.0 / maxf(extent.x, extent.y)
	food.position.y = -5
	plate.add_child(food)
	return plate


func _begin_scene() -> void:
	chef.hide()
	var all_seated_at := 0.0
	for i in DISHES.size():
		seated[i] = false
		plates[i].hide()
		var guest := customers[i]
		guest.hide()
		guest.position = ENTRANCE
		guest.modulate.a = 0.0
		guest.flip_h = false
		var atlas := CUSTOMER_ART.atlas_for(1 + (i + cast_offset) % CUSTOMER_ART.ATLASES.size())
		guest.sprite_frames = CUSTOMER_ART.animations(atlas).duplicate()
		guest.sprite_frames.add_animation(&"seated")
		for animation in CUSTOMER_ART.WALK:
			guest.sprite_frames.set_animation_speed(animation, 6.5)
		var face := int(i == 1)
		for cell in [16 + face, 18 + face]:
			var pose := AtlasTexture.new()
			pose.atlas = atlas
			pose.region = CUSTOMER_ART.cell_rect(cell)
			guest.sprite_frames.add_frame(&"seated", pose)
		var arrival := create_tween()
		var arrival_delay := 0.12 + i * 0.75
		arrival.tween_interval(arrival_delay)
		arrival.tween_callback(guest.show)
		_walk(arrival, guest, guest, ENTRANCE, ENTRY_AISLE, GUEST_SPEED)
		arrival.parallel().tween_property(guest, "modulate:a", 1.0, 0.42)
		var turn := Vector2(SEATS[i].x, ENTRY_AISLE.y)
		_walk(arrival, guest, guest, ENTRY_AISLE, turn, GUEST_SPEED)
		_walk(arrival, guest, guest, turn, SEATS[i], GUEST_SPEED)
		arrival.tween_callback(_seat_guest.bind(i))
		var journey := ENTRANCE.distance_to(ENTRY_AISLE) + ENTRY_AISLE.distance_to(turn) + turn.distance_to(SEATS[i])
		all_seated_at = maxf(all_seated_at, arrival_delay + journey / GUEST_SPEED)

	var service := create_tween()
	service.tween_interval(all_seated_at + 0.25)
	for i in DISHES.size():
		var turn := Vector2(SERVE_FROM[i].x, DINER_AISLE.y)
		service.tween_callback(_pick_up.bind(i))
		_walk(service, chef, chef_sprite, BEHIND_DOOR, SERVICE_DOOR, CHEF_SPEED)
		service.parallel().tween_property(chef, "modulate:a", 1.0, 0.32)
		_walk(service, chef, chef_sprite, SERVICE_DOOR, DOOR_APPROACH, CHEF_SPEED)
		_walk(service, chef, chef_sprite, DOOR_APPROACH, DINER_AISLE, CHEF_SPEED)
		_walk(service, chef, chef_sprite, DINER_AISLE, turn, CHEF_SPEED)
		_walk(service, chef, chef_sprite, turn, SERVE_FROM[i], CHEF_SPEED)
		service.tween_callback(_serve.bind(i))
		service.tween_property(plates[i], "position", TABLE_PLATES[i], 0.48).set_trans(Tween.TRANS_QUAD)
		service.tween_callback(_served_effect.bind(i))
		service.tween_interval(0.7)
		_walk(service, chef, chef_sprite, SERVE_FROM[i], turn, CHEF_SPEED)
		_walk(service, chef, chef_sprite, turn, DINER_AISLE, CHEF_SPEED)
		_walk(service, chef, chef_sprite, DINER_AISLE, DOOR_APPROACH, CHEF_SPEED)
		service.tween_callback(service_door.open.bind(0.85))
		_walk(service, chef, chef_sprite, DOOR_APPROACH, SERVICE_DOOR, CHEF_SPEED)
		_walk(service, chef, chef_sprite, SERVICE_DOOR, BEHIND_DOOR, CHEF_SPEED)
		service.parallel().tween_property(chef, "modulate:a", 0.0, 0.30)
		service.tween_callback(chef.hide)
		service.tween_interval(0.55)
	service.tween_interval(all_seated_at + 0.25)
	service.tween_callback(_send_guests_home)
	service.tween_interval(8.0)
	service.tween_callback(_begin_scene)


func _walk(motion: Tween, actor: Node2D, sprite: AnimatedSprite2D, from: Vector2,
		destination: Vector2, speed: float) -> void:
	var heading := destination - from
	var animation: StringName
	if heading.is_zero_approx():
		return
	if absf(heading.x) > absf(heading.y):
		animation = &"walk_right" if heading.x > 0.0 else &"walk_left"
	else:
		animation = &"walk_down" if heading.y > 0.0 else &"walk_up"
	motion.tween_callback(sprite.play.bind(animation, 0.75))
	motion.tween_property(actor, "position", destination, heading.length() / speed)


func _seat_guest(i: int) -> void:
	seated[i] = true
	customers[i].animation = &"seated"
	customers[i].pause()
	customers[i].frame = 0


func _pick_up(i: int) -> void:
	chef.position = BEHIND_DOOR
	chef.modulate.a = 0.0
	chef.show()
	service_door.open(0.85)
	var plate := plates[i]
	plate.reparent(tray, false)
	plate.position = Vector2.ZERO
	plate.show()


func _serve(i: int) -> void:
	chef_sprite.play(&"idle")
	plates[i].reparent(self)


func _served_effect(i: int) -> void:
	PIXEL_FX.attach(plates[i], Vector2(0, -9), "steam")
	PIXEL_FX.attach(self, SEATS[i] + Vector2(0, -47), "glint")


func _send_guests_home() -> void:
	cast_offset = (cast_offset + 3) % CUSTOMER_ART.ATLASES.size()
	for i in DISHES.size():
		var guest := customers[i]
		var exit := create_tween()
		exit.tween_interval(i * 0.32)
		exit.tween_callback(_clear_place.bind(i))
		var turn := Vector2(SEATS[i].x, ENTRY_AISLE.y)
		_walk(exit, guest, guest, SEATS[i], turn, GUEST_SPEED)
		_walk(exit, guest, guest, turn, ENTRY_AISLE, GUEST_SPEED)
		var threshold := ENTRANCE + Vector2(0, 24)
		_walk(exit, guest, guest, ENTRY_AISLE, threshold, GUEST_SPEED)
		_walk(exit, guest, guest, threshold, ENTRANCE, GUEST_SPEED)
		exit.parallel().tween_property(guest, "modulate:a", 0.0, 0.30)
		exit.tween_callback(guest.hide)


func _clear_place(i: int) -> void:
	seated[i] = false
	plates[i].hide()


func _process(delta: float) -> void:
	elapsed += delta
	var hand := Vector2(-20, -20)
	match chef_sprite.animation:
		&"walk_right":
			hand.x = 20
		&"walk_up":
			hand = Vector2(11, -32)
	tray.position = hand + Vector2(0, chef_sprite.frame % 2 * 2)
	for i in customers.size():
		if seated[i]:
			customers[i].frame = int(fposmod(elapsed + i * 1.1, 4.6) < 0.14)
