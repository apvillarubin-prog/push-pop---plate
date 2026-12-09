extends "res://game/world/person.gd"

signal departed(guest)
signal abandoned_line(guest)
enum State { LINE, WAIT, REACT, RISING, EXIT }
const ART = preload("res://game/world/customer_art.gd")
const PIXEL_FX = preload("res://game/world/pixel_fx.gd")
const PIXEL_FONT = preload("res://assets/fonts/PixelifySans-Bold.ttf")
const INK := Color("#312623")
const CREAM := Color("#fff0ca")
const SEAT_FRAME := 0.075
const SEATED_HEAD_ROWS := 26.0
const REACTION_SECONDS := 1.75

@export var speed := 86.0
var line_patience := 0.0
var number: int
var state := State.LINE
var desired: String
var ticket: Dictionary = {}
var slot := -1
var route: Array[Vector2] = []
var reaction_left := 0.0
var reaction_comment := ""
var release_line_x := -INF
var wait_point := Vector2.ZERO
var head_top := 0.0
var standing_y := 0.0
var standing_scale := Vector2.ONE
var seated := false
var seat_art: Sprite2D
var seated_head: Sprite2D
var seat_aisle := Vector2.ZERO
var seat_facing := 1
var seat_depth := 0.0
var seat_elapsed := 0.0
var rising_left := 0.0
var pleased := false
var show_order_bubble := false

func set_order_bubble(value: bool) -> void:
	show_order_bubble = value
	queue_redraw()

func setup(id: int, food: String) -> void:
	number = id
	line_patience = Session.patience_seconds
	desired = food
	var atlas := ART.atlas_for(id)
	sprite.sprite_frames = ART.animations(atlas)
	standing_y = -31.0
	standing_scale = Vector2.ONE * 1.72
	var crown := int([5, 5, 3, 2, 7, 2][(id - 1) % ART.ATLASES.size()])
	head_top = (crown - 20.0) * standing_scale.y
	seat_depth = 3.0
	seat_art = Sprite2D.new()
	seat_art.texture = atlas
	seat_art.region_enabled = true
	seat_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	seat_art.scale = standing_scale
	add_child(seat_art)
	# The head stays readable in the aisle while the tabletop still masks the lap.
	seated_head = Sprite2D.new()
	seated_head.texture = atlas
	seated_head.region_enabled = true
	seated_head.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	seated_head.scale = standing_scale
	seated_head.z_index = 1
	add_child(seated_head)
	_stand()
	sprite.play("idle")

func queue_at(point: Vector2) -> void:
	route.assign([point])

func wait_for_food(order: Dictionary, place: int, seat: Dictionary) -> void:
	ticket = order
	slot = place
	wait_point = seat.position
	seat_aisle = seat.aisle
	seat_facing = seat.facing
	state = State.WAIT
	route.assign([Vector2(position.x, 324), Vector2(620, 324),
		Vector2(620, seat_aisle.y), seat_aisle, wait_point])

func _stand() -> void:
	seated = false
	sprite.position.y = standing_y
	sprite.scale = standing_scale
	sprite.show()
	seat_art.hide()
	seated_head.hide()
	collision_layer = 4

func _sit(delta: float) -> void:
	if seat_elapsed == 0.0:
		collision_layer = 0
		sprite.play("walk_left" if seat_facing < 0 else "walk_right")
		sprite.pause()
		sprite.frame = 0
	seat_elapsed += delta
	var frame := mini(2, floori(seat_elapsed / SEAT_FRAME))
	if frame == 0:
		return
	seated = frame == 2
	var blink := seated and fposmod(seat_elapsed + number * 0.61, 3.6 + float(number % 3) * 0.48) < 0.13
	var shift_posture := seated and fposmod(seat_elapsed + number * 0.87, 6.1 + number % 3) < 0.22
	var pose := 24 if frame == 1 or shift_posture else 16
	_show_seat_pose(seat_depth * frame / 2.0, 18 if blink else pose)

func _show_seat_pose(depth: float, frame := 16) -> void:
	sprite.hide()
	seat_art.show()
	seat_art.region_rect = ART.cell_rect(frame + int(seat_facing < 0))
	seat_art.position.y = standing_y + depth
	var head_rect := seat_art.region_rect
	head_rect.size.y = SEATED_HEAD_ROWS
	seated_head.region_rect = head_rect
	seated_head.position.y = seat_art.position.y + (SEATED_HEAD_ROWS - ART.CELL.y) * standing_scale.y / 2.0
	seated_head.show()

func _leave_seat() -> void:
	state = State.EXIT
	_stand()
	if slot >= 0:
		route.append_array([seat_aisle, Vector2(620, seat_aisle.y), Vector2(495, 245), Vector2(495, 155)])

func react(happy: bool) -> void:
	if state in [State.REACT, State.RISING, State.EXIT]:
		return
	state = State.REACT
	reaction_left = REACTION_SECONDS
	pleased = happy
	if seat_elapsed > 0.0:
		seated = true
		_show_seat_pose(seat_depth)
	else:
		sprite.play("happy" if happy else "angry")
	Audio.cue("handoff" if happy else "grumble")
	reaction_comment = Audio.customer_voice(happy)
	PIXEL_FX.attach(self, Vector2(24, -48) if happy else Vector2(16, -12), "glint" if happy else "puff")
	queue_redraw()

func _physics_process(delta: float) -> void:
	if state == State.LINE:
		line_patience -= delta
		if line_patience <= 0:
			route.clear()
			var aisle_y := maxf(215, position.y)
			route.assign([Vector2(position.x, aisle_y), Vector2(430, aisle_y), Vector2(430, 215), Vector2(495, 215), Vector2(495, 155)])
			release_line_x = position.x - 32
			react(false)
		queue_redraw()
	if state == State.REACT:
		reaction_left -= delta
		var bounce := roundf(absf(sin((REACTION_SECONDS - reaction_left) * 9.0)) * (3.0 if pleased else 2.0))
		if seated:
			_show_seat_pose(seat_depth, 20 if pleased else 22)
		else:
			sprite.position.y = standing_y - bounce
		queue_redraw()
		if reaction_left <= 0:
			if seated:
				state = State.RISING
				rising_left = SEAT_FRAME * 2
			else:
				_leave_seat()
		return
	if state == State.RISING:
		rising_left -= delta
		if rising_left <= 0:
			_leave_seat()
			animate(Vector2.DOWN)
		else:
			_show_seat_pose(seat_depth / 2.0 if rising_left <= SEAT_FRAME else seat_depth,
				24 if rising_left <= SEAT_FRAME else 16)
		queue_redraw()
		return
	if not route.is_empty():
		var step := position.direction_to(route[0]) * minf(speed * delta, position.distance_to(route[0]))
		# Customer paths and the two doorway lanes are authored against the room's solid footprints.
		position += step
		if position.x <= release_line_x:
			release_line_x = -INF
			abandoned_line.emit(self)
		animate(step)
		if position.distance_squared_to(route[0]) < 0.01:
			route.pop_front()
	else:
		if state == State.WAIT:
			_sit(delta)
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
	if state in [State.EXIT, State.RISING]:
		return
	var pose_y := seat_art.position.y if seat_art and seat_art.visible else sprite.position.y
	draw_set_transform(Vector2(0, roundf(pose_y + head_top) + 83))
	if not ticket.is_empty():
		draw_rect(Rect2(-17, -106, 34, 16), INK)
		draw_string(PIXEL_FONT, Vector2(-16, -94), "#%02d" % ticket.id, HORIZONTAL_ALIGNMENT_CENTER, 32, 12, CREAM)
	if state == State.WAIT or state == State.REACT or show_order_bubble:
		var x := -45.0 if ticket.is_empty() else (20.0 if seat_facing < 0 else -48.0)
		_draw_bubble(Vector2(x, -115))
	if state == State.REACT:
		_draw_reaction_comment()
	if state == State.WAIT or state == State.LINE:
		draw_rect(Rect2(-16,-90,32,4), Color("#462f2b"))
		var remaining: float = line_patience if ticket.is_empty() else ticket.left
		var fraction := clampf(remaining / Session.patience_seconds, 0, 1)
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


func _draw_bubble(origin: Vector2) -> void:
	draw_rect(Rect2(origin + Vector2(2, 0), Vector2(24, 24)), INK)
	draw_rect(Rect2(origin + Vector2(0, 2), Vector2(28, 20)), INK)
	draw_rect(Rect2(origin + Vector2(2, 2), Vector2(24, 20)), CREAM)
	var tail := origin + Vector2(8 if seat_facing < 0 else 19, 22)
	draw_rect(Rect2(tail, Vector2(7, 4)), INK)
	draw_rect(Rect2(tail + Vector2(2, 2), Vector2(4, 5)), INK)
	draw_rect(Rect2(tail + Vector2(2, 0), Vector2(3, 4)), CREAM)
	if state == State.LINE:
		draw_string(PIXEL_FONT, origin + Vector2(3, 18), "?", HORIZONTAL_ALIGNMENT_CENTER, 22, 16, INK)
	elif state == State.WAIT:
		var count := 1 + int(Session.clock / 0.33) % 3
		for i in count:
			draw_rect(Rect2(origin + Vector2(7 + i * 6, 13), Vector2(3, 3)), INK)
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
