extends "res://game/world/person.gd"

signal departed(guest)
signal abandoned_line(guest)
enum State { LINE, WAIT, REACT, EXIT }
const LOOKS := [
	{"frames": preload("res://assets/characters/npc1.tres"), "atlas": preload("res://assets/characters/npc1.png"), "face": Rect2(34, 34, 58, 56), "baseline": -55.3, "scale": 1.063},
	{"frames": preload("res://assets/characters/npc2.tres"), "atlas": preload("res://assets/characters/npc2.png"), "face": Rect2(32, 28, 58, 56), "baseline": -47.4, "scale": 1.077},
	{"frames": preload("res://assets/characters/npc3.tres"), "atlas": preload("res://assets/characters/npc3.png"), "face": Rect2(34, 34, 58, 56), "baseline": -53.8, "scale": 1.077},
	{"frames": preload("res://assets/characters/npc4.tres"), "atlas": preload("res://assets/characters/npc4.png"), "face": Rect2(44, 28, 104, 96), "baseline": -45.0, "scale": 0.600},
]

static func portrait_for(customer_id: int) -> AtlasTexture:
	var idx := posmod(customer_id - 1, LOOKS.size())
	var look: Dictionary = LOOKS[idx]
	var tex := AtlasTexture.new()
	tex.atlas = look.atlas
	tex.region = look.face
	return tex

@export var speed := 86.0
var line_patience := 0.0
var number: int
var state := State.LINE
var desired: String
var ticket: Dictionary = {}
var slot := -1
var route: Array[Vector2] = []
var reaction_left := 0.0
var release_line_x := -INF
var wait_point := Vector2.ZERO
var label_offset := 0.0

func setup(id: int, food: String) -> void:
	number = id
	line_patience = Session.patience_seconds
	desired = food
	var look: Dictionary = LOOKS[(id - 1) % LOOKS.size()]
	sprite.sprite_frames = look.frames
	sprite.position.y = look.baseline
	sprite.scale = Vector2.ONE * look.scale
	label_offset = look.get("label_offset", 0.0)
	sprite.play("idle")

func queue_at(point: Vector2) -> void:
	route.assign([point])

func wait_for_food(order: Dictionary, place: int, point: Vector2) -> void:
	ticket = order
	slot = place
	wait_point = point
	state = State.WAIT
	route.assign([Vector2(point.x, position.y), point])

func react(happy: bool) -> void:
	state = State.REACT
	reaction_left = 1.35
	sprite.play("happy" if happy else "angry")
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
		if reaction_left <= 0:
			state = State.EXIT
			# Finish the reserved aisle first, even if patience expired on the way in.
			if slot >= 0:
				route.append_array([Vector2(635, position.y), Vector2(635, 245), Vector2(495, 245), Vector2(495, 155)])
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
		animate(Vector2.ZERO)
		if state == State.EXIT:
			set_physics_process(false)
			departed.emit(self)
			queue_free()
	modulate.a = clampf((position.y-110)/34.0,0,1)
	if not ticket.is_empty():
		queue_redraw()

func _draw() -> void:
	if state == State.EXIT:
		return
	draw_set_transform(Vector2(0, label_offset))
	var font := ThemeDB.fallback_font
	if not ticket.is_empty():
		draw_rect(Rect2(-17,-106,34,16), Color("#312623"))
		draw_string(font, Vector2(-16,-94), "#%02d" % ticket.id, HORIZONTAL_ALIGNMENT_CENTER, 32, 12, Color("#ffe9b1"))
	if state == State.WAIT or state == State.LINE:
		draw_rect(Rect2(-16,-90,32,4), Color("#462f2b"))
		var remaining: float = line_patience if ticket.is_empty() else ticket.left
		var fraction := clampf(remaining / Session.patience_seconds, 0, 1)
		draw_rect(Rect2(-16,-90,32*fraction,4), Color("#90da8b") if fraction > 0.3 else Color("#ff835d"))
