extends Node2D

const Guest = preload("res://game/world/Customer.tscn")
const Job = preload("res://game/model/cooking_job.gd")
const LINE_HEAD := Vector2(560, 354)
const BOOTH_SEATS := [
	{"position": Vector2(649, 203), "aisle": Vector2(649, 253), "facing": 1},
	{"position": Vector2(727, 203), "aisle": Vector2(727, 253), "facing": -1},
	{"position": Vector2(849, 203), "aisle": Vector2(849, 253), "facing": 1},
]
const TABLE_LIPS := [Rect2(912, 287, 78, 9), Rect2(1199, 287, 78, 9)]
const REGISTER_REACH := Rect2(375, 315, 315, 205)
const LINE_STEP := Vector2(0, 65)
var line := KitchenQueue.new()
var guests: Dictionary = {}
var slots := [-1, -1, -1]
var arrival_in := 0.5
var menu: Array = [Job.BURGER, Job.CHICKEN, Job.PIZZA, Job.CHICKEN, Job.PIZZA, Job.BURGER]
signal shift_finished
signal delivery_requested(ticket: Dictionary, guest: Node)
var correct := 0
var poor := 0
var expired := 0
var next_guest := 1
var order_bubble_guest: Node

func resolved_count() -> int:
	return correct + poor + expired

func _ready() -> void:
	var cfg := Session.current_level()
	menu = cfg.menu.duplicate()
	Session.customer_resolved.connect(_on_resolved)
	_add_table_lips()

func _add_table_lips() -> void:
	var background: TextureRect = $Background
	var texture_size := background.texture.get_size()
	var cover := maxf(background.size.x / texture_size.x, background.size.y / texture_size.y)
	var origin := (background.size - texture_size * cover) / 2.0
	for region in TABLE_LIPS:
		var lip := Sprite2D.new()
		lip.texture = background.texture
		lip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		lip.region_enabled = true
		lip.region_rect = region
		lip.centered = false
		lip.position = origin + region.position * cover
		lip.scale = Vector2.ONE * cover
		lip.z_as_relative = false
		lip.z_index = 2
		background.add_child(lip)

func _process(delta: float) -> void:
	var front = line.front() if not line.is_empty() else null
	var ready_guest = front if Session.running and slots.has(-1) and _at_register(front) else null
	if ready_guest != order_bubble_guest:
		if is_instance_valid(order_bubble_guest):
			order_bubble_guest.set_order_bubble(false)
		order_bubble_guest = ready_guest
		if ready_guest:
			ready_guest.set_order_bubble(true)
	if not Session.running:
		return
	var open := false
	for guest in guests.values():
		if guest.position.y < 163:
			open = true
			break
	$OpenDoor.visible = open
	if next_guest > menu.size() or (next_guest > 1 and resolved_count() == 0):
		return
	arrival_in -= delta
	if arrival_in <= 0 and line.size() < 4:
		spawn_guest()
		arrival_in = maxf(2.0, Session.spawn_interval)

func spawn_guest(food := "") -> void:
	if line.size() >= 4 or next_guest > menu.size():
		return
	var last = line.snapshot().back() if not line.is_empty() else null
	if last and last.position.y < 179:
		return
	var guest = Guest.instantiate()
	add_child(guest)
	guest.position = $Entrance.position
	guest.modulate.a = 0
	guest.setup(next_guest, menu[next_guest - 1] if food.is_empty() else food)
	guests[next_guest] = guest
	next_guest += 1
	line.enqueue(guest)
	Audio.cue("entry_chime")
	guest.departed.connect(_on_departed)
	guest.abandoned_line.connect(_on_abandoned_line)
	_update_line()

func _update_line() -> void:
	var index := 0
	for guest in line.snapshot():
		if guest.state == guest.State.LINE:
			guest.queue_at(LINE_HEAD - LINE_STEP * index)
		index += 1

func _at_register(guest: Node) -> bool:
	return is_instance_valid(guest) and guest.state == guest.State.LINE and guest.route.is_empty()

func prompt_at(point: Vector2) -> String:
	var ticket := Session.current()
	if not ticket.is_empty():
		var guest = guests.get(ticket.customer)
		if can_deliver(ticket, guest) and point.distance_to(guest.position) < 84:
			return "E   Serve #%02d  •  %s" % [ticket.id, ticket.dish]
	if REGISTER_REACH.has_point(point):
		if not line.is_empty() and _at_register(line.front()):
			if slots.find(-1) < 0:
				return "Waiting area full"
			return "E   Take order"
		return "Cashier  •  Waiting for customer"
	return ""

func interact_at(point: Vector2) -> void:
	var action := prompt_at(point)
	if action.begins_with("E   Serve"):
		var ticket := Session.current()
		delivery_requested.emit(ticket, guests[ticket.customer])
	elif action == "E   Take order":
		var guest = line.dequeue()
		var slot := slots.find(-1)
		slots[slot] = guest.number
		guest.wait_for_food(Session.take_order(guest.number, guest.desired), slot, BOOTH_SEATS[slot])
		Audio.cue("ticket")
		_update_line()

func can_deliver(ticket: Dictionary, guest: Node) -> bool:
	return (Session.running and not ticket.is_empty() and is_same(ticket, Session.current())
		and ticket.status == "Ready" and ticket.left > 0
		and Session.hand.get("order") == ticket.id and Session.hand.get("dish") == ticket.dish
		and is_instance_valid(guest) and guests.get(ticket.customer) == guest
		and guest.state == guest.State.WAIT and guest.seated)

func finish_delivery(ticket: Dictionary, guest: Node) -> void:
	if can_deliver(ticket, guest):
		Session.deliver(ticket.customer)

func _on_resolved(id: int, happy: bool) -> void:
	if guests.has(id):
		guests[id].react(happy)
		if happy:
			correct += 1
		elif guests[id].ticket.status == "Expired":
			expired += 1
		else:
			poor += 1
		check_finished()

func _on_abandoned_line(guest) -> void:
	line.withdraw(guest)
	_update_line()
	Session.notice.emit("A customer left the line.")
	expired += 1
	check_finished()

func _on_departed(guest) -> void:
	if guest.slot >= 0:
		slots[guest.slot] = -1
	guests.erase(guest.number)

func check_finished() -> void:
	if Session.running and resolved_count() == menu.size():
		Session.running = false
		Audio.stop_music()
		await get_tree().create_timer(1.75, false).timeout
		shift_finished.emit()
