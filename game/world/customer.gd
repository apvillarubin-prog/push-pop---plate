extends "res://game/world/person.gd"

signal departed(guest)
signal abandoned_line(guest)
enum State { LINE, WAIT, EAT, WALK_TO_REACTION, REACT, EXIT }
const ART = preload("res://game/world/customer_art.gd")
const PIXEL_FX = preload("res://game/world/pixel_fx.gd")
const PIXEL_FONT = preload("res://assets/fonts/PixelifySans-Bold.ttf")
const NUMERAL_FONT = preload("res://assets/fonts/diner_digits.tres")
const INK := Color("#312623")
const CREAM := Color("#fff0ca")
const EAT_SECONDS := 0.6
const MAIN_AISLE_Y := 253.0

@export var speed := 86.0
var line_patience := 0.0
var max_line_patience := 0.0
var archetype: String = Session.ARCHETYPE_REGULAR
var number: int
var state := State.LINE
var desired: String
var ticket: Dictionary = {}
var slot := -1
var route := NativeCustomerRoute.new()
var eating_left := 0.0
var reaction_comment := ""
var release_line_x := -INF
var wait_point := Vector2.ZERO
var seated := false
var meal: Sprite2D
var seat_aisle := Vector2.ZERO
var seat_facing := 1
var reaction_point := Vector2.ZERO
var pleased := false
var order_icon: Texture2D
@onready var order_prompt: Label = $OrderPrompt

func set_order_prompt(active: bool, use_touch := false) -> void:
	order_prompt.visible = active and can_order()
	if order_prompt.visible:
		order_prompt.text = "Tap USE to Take Order" if use_touch else "Press [E] to Take Order"

func setup(id: int, food: String, atlas: Texture2D, guest_archetype := Session.ARCHETYPE_REGULAR) -> void:
	number = id
	archetype = guest_archetype
	max_line_patience = Session.patience_for_archetype(archetype)
	line_patience = max_line_patience
	desired = food
	ART.assign(sprite, atlas)

func queue_at(point: Vector2) -> void:
	route.assign(PackedVector2Array([point]))

func can_order() -> bool:
	return state == State.LINE

func animate(displacement: Vector2) -> void:
	if displacement.is_zero_approx() and sprite.animation == &"idle_blink":
		return
	super.animate(displacement)

func wait_for_food(order: Dictionary, place: int, seat: Dictionary) -> void:
	ticket = order
	slot = place
	wait_point = seat.position
	seat_aisle = seat.aisle
	seat_facing = seat.facing
	# The floor between booth rows clears both the customer's feet and sprite.
	reaction_point = seat.get("reaction", Vector2(seat_aisle.x, 284))
	state = State.WAIT
	order_prompt.hide()
	order_icon = DinerUI.dish_icon(ticket.dish)
	queue_redraw()
	var path: Array[Vector2] = [
		Vector2(position.x, 324),
		Vector2(620, 324),
		Vector2(620, MAIN_AISLE_Y),
		Vector2(seat_aisle.x, MAIN_AISLE_Y),
	]
	if not is_equal_approx(seat_aisle.y, MAIN_AISLE_Y):
		path.append(seat_aisle)
	path.append(wait_point)
	route.assign(PackedVector2Array(path))

func _sit() -> void:
	if seated:
		return
	seated = true
	collision_layer = 0
	sprite.play(&"seat_left" if seat_facing < 0 else &"seat_right")

func _start_departure() -> void:
	state = State.EXIT
	if slot >= 0:
		route.assign(PackedVector2Array([Vector2(reaction_point.x, MAIN_AISLE_Y), Vector2(495, 245), Vector2(495, 155)]))
	queue_redraw()

func reaction_pending() -> bool:
	return state in [State.EAT, State.WALK_TO_REACTION, State.REACT]

func _walk_to_reaction() -> void:
	if meal:
		meal.queue_free()
	route.redirect(seat_aisle, reaction_point, seated)
	seated = false
	collision_layer = 4
	state = State.WALK_TO_REACTION
	queue_redraw()

func react(happy: bool) -> void:
	if state not in [State.LINE, State.WAIT]:
		return
	pleased = happy
	Audio.cue("handoff" if happy else "grumble")
	if happy and Session.current_day == 0 and not Session.endless_mode and number in [2, 4]:
		reaction_comment = "Convict\nSara Duterte"
	else:
		reaction_comment = Audio.customer_voice(happy)
	if seated and ticket.get("status") in ["Served", "Disappointed"]:
		state = State.EAT
		eating_left = EAT_SECONDS
		meal = Sprite2D.new()
		meal.texture = DinerUI.dish_icon(desired)
		meal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		meal.position = Vector2(14 * seat_facing, -20)
		meal.scale = Vector2.ONE * 18.0 / maxf(meal.texture.get_width(), meal.texture.get_height())
		add_child(meal)
		var bite := create_tween().set_trans(Tween.TRANS_SINE)
		bite.tween_property(meal, "position", Vector2(8 * seat_facing, -34), EAT_SECONDS * 0.6)
		bite.tween_property(meal, "scale", Vector2.ZERO, EAT_SECONDS * 0.4)
		queue_redraw()
	elif slot >= 0:
		_walk_to_reaction()
	else:
		_start_reaction()

func _start_reaction() -> void:
	state = State.REACT
	order_prompt.hide()
	sprite.play(&"happy" if pleased else &"angry")
	PIXEL_FX.attach(self, Vector2(24, -48) if pleased else Vector2(16, -12), "glint" if pleased else "puff")
	queue_redraw()

func _physics_process(delta: float) -> void:
	if state == State.LINE:
		line_patience -= delta
		if line_patience <= 0:
			var aisle_y := maxf(215, position.y)
			route.assign(PackedVector2Array([Vector2(position.x, aisle_y), Vector2(430, aisle_y), Vector2(430, 215), Vector2(495, 215), Vector2(495, 155)]))
			release_line_x = position.x - 32
			react(false)
		queue_redraw()
	if state == State.EAT:
		eating_left -= delta
		if eating_left <= 0.0:
			_walk_to_reaction()
		return
	if state == State.REACT:
		if not sprite.is_playing():
			_start_departure()
		return
	if not route.is_empty():
		var step := position.direction_to(route.front()) * minf(speed * delta, position.distance_to(route.front()))
		# Customer paths and the two doorway lanes are authored against the room's solid footprints.
		position += step
		if position.x <= release_line_x:
			release_line_x = -INF
			abandoned_line.emit(self)
		if not step.is_zero_approx():
			animate(step)
		if position.distance_squared_to(route.front()) < 0.01:
			route.advance()
			if route.is_empty() and state == State.WALK_TO_REACTION:
				_start_reaction()
	else:
		if state == State.WAIT:
			_sit()
		else:
			animate(Vector2.ZERO)
		if state == State.EXIT:
			set_physics_process(false)
			departed.emit(self)
			queue_free()
	modulate.a = clampf((position.y-110)/34.0,0,1)
	if not ticket.is_empty():
		queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 9, Color(0.10, 0.07, 0.06, 0.25))
	if state in [State.EAT, State.WALK_TO_REACTION, State.EXIT]:
		return
	draw_set_transform(Vector2(0, 83 - ART.HEIGHT))
	if not ticket.is_empty():
		var slot_idx := slot if slot >= 0 else DinerUI.ticket_slot_index(ticket)
		var tag_bg := DinerUI.order_accent(slot_idx)
		var tag_fg := DinerUI.order_accent_text(slot_idx)
		draw_rect(Rect2(-18, -108, 36, 17), INK)
		draw_rect(Rect2(-17, -107, 34, 15), tag_bg)
		draw_string(NUMERAL_FONT, Vector2(-16, -95), "#%02d" % ticket.id, HORIZONTAL_ALIGNMENT_CENTER, 32, 12, tag_fg)
		if archetype != Session.ARCHETYPE_REGULAR:
			_draw_archetype_badge(Vector2(20, -108))
	elif state == State.LINE and archetype != Session.ARCHETYPE_REGULAR:
		_draw_archetype_badge(Vector2(-8, -108))
	if state == State.WAIT or state == State.REACT:
		var x := -45.0 if ticket.is_empty() else (20.0 if seat_facing < 0 else -48.0)
		_draw_bubble(Vector2(x, -115))
	if state == State.REACT:
		_draw_reaction_comment()
	if state == State.WAIT or state == State.LINE:
		draw_rect(Rect2(-16,-90,32,4), Color("#462f2b"))
		var remaining: float = line_patience if ticket.is_empty() else ticket.left
		var max_p: float = max_line_patience if ticket.is_empty() else float(ticket.get("max_patience", Session.patience_seconds))
		var fraction := clampf(remaining / maxf(0.001, max_p), 0, 1)
		draw_rect(Rect2(-16,-90,32*fraction,4), Color("#90da8b") if fraction > 0.3 else Color("#ff835d"))

func _draw_reaction_comment() -> void:
	var lines := reaction_comment.split("\n")
	var left := -49.0
	var top := -154.0
	draw_rect(Rect2(left + 2, top, 94, 30), INK)
	draw_rect(Rect2(left, top + 2, 98, 26), INK)
	draw_rect(Rect2(left + 2, top + 2, 94, 26), CREAM)
	draw_rect(Rect2(-4, top + 29, 8, 5), INK)
	draw_rect(Rect2(-2, top + 28, 4, 4), CREAM)
	for i in lines.size():
		draw_string(PIXEL_FONT, Vector2(left + 4, top + (19 if lines.size() == 1 else 13) + i * 12), lines[i],
			HORIZONTAL_ALIGNMENT_CENTER, 90, 11, INK)


func _draw_archetype_badge(origin: Vector2) -> void:
	draw_rect(Rect2(origin, Vector2(16, 17)), INK)
	if archetype == Session.ARCHETYPE_COMMUTER:
		draw_rect(Rect2(origin + Vector2(1, 1), Vector2(14, 15)), Color("#2b9eb3"))
		draw_rect(Rect2(origin + Vector2(7, 3), Vector2(4, 3)), Color("#ffe066"))
		draw_rect(Rect2(origin + Vector2(5, 6), Vector2(5, 3)), Color("#ffe066"))
		draw_rect(Rect2(origin + Vector2(6, 9), Vector2(4, 3)), Color("#ffe066"))
		draw_rect(Rect2(origin + Vector2(5, 12), Vector2(3, 2)), Color("#ffe066"))
	elif archetype == Session.ARCHETYPE_CRITIC:
		draw_rect(Rect2(origin + Vector2(1, 1), Vector2(14, 15)), Color("#d48c1a"))
		draw_rect(Rect2(origin + Vector2(3, 9), Vector2(10, 4)), Color("#fff1a8"))
		draw_rect(Rect2(origin + Vector2(3, 5), Vector2(2, 4)), Color("#fff1a8"))
		draw_rect(Rect2(origin + Vector2(7, 4), Vector2(2, 5)), Color("#fff1a8"))
		draw_rect(Rect2(origin + Vector2(11, 5), Vector2(2, 4)), Color("#fff1a8"))


func _draw_bubble(origin: Vector2) -> void:
	var fill := CREAM
	if archetype == Session.ARCHETYPE_COMMUTER:
		fill = Color("#dff8ff")
	elif archetype == Session.ARCHETYPE_CRITIC:
		fill = Color("#fff3c2")
	draw_rect(Rect2(origin + Vector2(2, 0), Vector2(24, 24)), INK)
	draw_rect(Rect2(origin + Vector2(0, 2), Vector2(28, 20)), INK)
	draw_rect(Rect2(origin + Vector2(2, 2), Vector2(24, 20)), fill)
	var tail := origin + Vector2(8 if seat_facing < 0 else 19, 22)
	draw_rect(Rect2(tail, Vector2(7, 4)), INK)
	draw_rect(Rect2(tail + Vector2(2, 2), Vector2(4, 5)), INK)
	draw_rect(Rect2(tail + Vector2(2, 0), Vector2(3, 4)), fill)
	if state == State.WAIT:
		var icon_size := order_icon.get_size()
		icon_size *= 19.0 / maxf(icon_size.x, icon_size.y)
		draw_texture_rect(order_icon, Rect2(origin + (Vector2(28, 24) - icon_size) / 2.0, icon_size), false)
	else:
		for eye in [Vector2(7, 8), Vector2(18, 8)]:
			draw_rect(Rect2(origin + eye, Vector2(3, 4)), INK)
		if pleased:
			draw_rect(Rect2(origin + Vector2(10, 16), Vector2(8, 2)), INK)
			draw_rect(Rect2(origin + Vector2(8, 14), Vector2(2, 2)), INK)
			draw_rect(Rect2(origin + Vector2(18, 14), Vector2(2, 2)), INK)
		else:
			draw_rect(Rect2(origin + Vector2(9, 7), Vector2(4, 2)), INK)
			draw_rect(Rect2(origin + Vector2(15, 7), Vector2(4, 2)), INK)
			draw_rect(Rect2(origin + Vector2(10, 14), Vector2(8, 2)), INK)
			draw_rect(Rect2(origin + Vector2(8, 16), Vector2(2, 2)), INK)
			draw_rect(Rect2(origin + Vector2(18, 16), Vector2(2, 2)), INK)
	if archetype == Session.ARCHETYPE_COMMUTER:
		var bolt := origin + Vector2(20, -6)
		draw_rect(Rect2(bolt, Vector2(9, 12)), INK)
		draw_rect(Rect2(bolt + Vector2(4, 2), Vector2(3, 3)), Color("#ffe066"))
		draw_rect(Rect2(bolt + Vector2(2, 5), Vector2(5, 2)), Color("#ffe066"))
		draw_rect(Rect2(bolt + Vector2(3, 7), Vector2(3, 3)), Color("#ffe066"))
	elif archetype == Session.ARCHETYPE_CRITIC:
		var crown := origin + Vector2(6, -7)
		draw_rect(Rect2(crown, Vector2(16, 8)), INK)
		draw_rect(Rect2(crown + Vector2(2, 4), Vector2(12, 3)), Color("#ffd24c"))
		draw_rect(Rect2(crown + Vector2(2, 1), Vector2(2, 3)), Color("#fff1a8"))
		draw_rect(Rect2(crown + Vector2(7, 1), Vector2(2, 3)), Color("#fff1a8"))
		draw_rect(Rect2(crown + Vector2(12, 1), Vector2(2, 3)), Color("#fff1a8"))
