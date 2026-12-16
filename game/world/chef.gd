extends "res://game/world/person.gd"

const PIXEL_FX = preload("res://game/world/pixel_fx.gd")
const EXPRESSIONS = preload("res://assets/characters/chef_expressions.png")

@export var speed := 187.0
var controls_enabled := true
var footstep_time := 0.0
var ignore_south_until_released := false
var facing := Vector2.DOWN
var plate: Node2D
var dish_icon: Sprite2D
var plate_settle_pending := false
var shown_order := 0
var plate_motion: Tween
var face: Sprite2D
var face_random := RandomNumberGenerator.new()
var expression := 0
var expression_left := 0.0
var expression_wait := 2.2
var idle_bob_time := 0.0
var grin_left := 0.0

func _ready() -> void:
	Session.chef_skin_changed.connect(_apply_skin)
	_apply_skin()
	face = Sprite2D.new()
	face.texture = EXPRESSIONS
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.region_enabled = true
	sprite.add_child(face)
	sprite.frame_changed.connect(_refresh_expression)
	sprite.animation_changed.connect(_refresh_expression)
	_refresh_expression()
	plate = Node2D.new()
	plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var rim := Polygon2D.new()
	rim.color = Color("#fff0ca")
	rim.polygon = PackedVector2Array([Vector2(-15, -1), Vector2(15, -1), Vector2(15, 2),
		Vector2(11, 5), Vector2(-11, 5), Vector2(-15, 2)])
	plate.add_child(rim)
	dish_icon = Sprite2D.new()
	dish_icon.position.y = -5
	plate.add_child(dish_icon)
	add_child(plate)
	Session.inventory_changed.connect(_sync_plate)
	Session.plated.connect(_on_plated)
	_sync_plate()

func _apply_skin() -> void:
	Session.ChefArt.apply(sprite, Session.chef_skins.current())
	sprite.play("idle")

func _on_plated(_dish: String, slot: int) -> void:
	if slot == Session.selected_slot:
		plate_settle_pending = true

func _settle_plate() -> void:
	plate_settle_pending = false
	grin_left = 0.8
	_refresh_expression()
	dish_icon.position.y = -12.0
	plate_motion = create_tween()
	plate_motion.tween_property(dish_icon, "position:y", -5.0, 0.29).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	PIXEL_FX.attach(plate, Vector2(0, -15), "steam")

func _sync_plate() -> void:
	var order: int = Session.hand.get("order", 0)
	plate.visible = order != 0
	if shown_order == order:
		return
	shown_order = order
	if plate_motion:
		plate_motion.kill()
	dish_icon.position.y = -5.0
	plate_settle_pending = false
	if plate.visible:
		dish_icon.texture = DinerUI.dish_icon(Session.hand.dish)
		var extent := dish_icon.texture.get_size()
		dish_icon.scale = Vector2.ONE * 26.0 / maxf(extent.x, extent.y)

func _draw() -> void:
	draw_set_transform(Vector2(0, -1), 0, Vector2(1, 0.38))
	draw_circle(Vector2.ZERO, 11, Color(0.10, 0.07, 0.06, 0.30))

func _physics_process(_delta: float) -> void:
	# The pizza animation runs in the world even while the station tab is open.
	if plate_settle_pending and plate.visible and (controls_enabled or Session.hand.dish in ["Pizza", "Fried Chicken"]):
		_settle_plate()
	var direction := Vector2.ZERO
	if controls_enabled and Session.running:
		direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if ignore_south_until_released:
			if not Input.is_action_pressed("move_down"):
				ignore_south_until_released = false
			else:
				direction.y = minf(0.0, direction.y)
	velocity = direction * speed
	move_and_slide()
	var step := get_position_delta()
	# Collision recovery can nudge a stationary body away from a counter.
	var walking := direction.dot(step) > 0.01
	footstep_time = maxf(0.0, footstep_time - _delta)
	if walking and footstep_time <= 0.0:
		footstep_time = 0.23
		PIXEL_FX.attach(get_parent(), position - direction * 7.0, "crumbs", 0.7).z_index = -2
	if walking:
		facing = Vector2(signf(direction.x), 0) if absf(direction.x) > absf(direction.y) else Vector2(0, signf(direction.y))
		animate(step)
	elif facing == Vector2.DOWN:
		animate(Vector2.ZERO)
	else:
		# Hold a directional frame so the carried plate stays in the same hand.
		sprite.pause()
		sprite.frame = 0
	var bob := 2.0 if walking and sprite.frame % 2 else 0.0
	plate.position = Vector2(facing.x * 20.0, -20.0 + bob)
	plate.show_behind_parent = facing == Vector2.UP
	if facing == Vector2.UP:
		plate.position = Vector2(11, -32 + bob)
	var idle_in_kitchen := controls_enabled and direction.is_zero_approx() and get_parent().name == &"Kitchen"
	idle_bob_time = idle_bob_time + _delta if idle_in_kitchen else 0.0
	sprite.offset.y = -1.0 if idle_in_kitchen and fposmod(idle_bob_time, 2.9) > 2.5 else 0.0
	face.offset = sprite.offset
	_tick_expression(_delta, walking)

func _tick_expression(delta: float, walking: bool) -> void:
	grin_left = maxf(0.0, grin_left - delta)
	expression_left = maxf(0.0, expression_left - delta)
	expression_wait -= delta
	if expression_wait <= 0.0:
		expression = 2 if not walking and face_random.randf() < 0.40 else 1
		expression_left = 0.28 if expression == 2 else 0.11
		expression_wait = face_random.randf_range(1.9, 4.9)
	_refresh_expression()

func _refresh_expression() -> void:
	if not face:
		return
	var original := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame) as AtlasTexture
	face.visible = original != null and grin_left <= 0.0 and sprite.animation != &"walk_up"
	if not face.visible:
		return
	var pose := expression if expression_left > 0.0 else 0
	var region := original.region
	region.position.y += pose * original.atlas.get_height()
	face.region_rect = region
