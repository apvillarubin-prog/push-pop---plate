extends Node2D

const PIXEL_FX = preload("res://game/world/pixel_fx.gd")
const DINING_ROOM = preload("res://game/world/dining_room_art.gd")
const Guest = preload("res://game/world/Customer.tscn")
const CUSTOMER_ART = preload("res://game/world/customer_art.gd")
const Job = preload("res://game/model/cooking_job.gd")
const LINE_HEAD := Vector2(587, 348)
const BOOTH_SEATS := [
	{"position": Vector2(649, 203), "aisle": Vector2(649, 253), "facing": 1},
	{"position": Vector2(727, 203), "aisle": Vector2(727, 253), "facing": -1},
	{"position": Vector2(849, 203), "aisle": Vector2(849, 253), "facing": 1},
]
const TABLE_LIPS := [Rect2(912, 287, 78, 9), Rect2(1199, 287, 78, 9)]
# Reach across the counter from the chef's cashier position to the line head.
const ORDER_REACH := 180.0
const LINE_STEP := Vector2(0, 61)
const MAX_WAITING_GUESTS := 3
const AFTER_PUNCH_SPACING := 0.5
var line := KitchenQueue.new()
var guests: Dictionary = {}
var slots := [-1, -1, -1]
var arrival_in := 0.5
var arrival_spacing: Array
var menu: Array = [Job.BURGER, Job.CHICKEN, Job.PIZZA, Job.CHICKEN, Job.PIZZA, Job.BURGER]
signal shift_finished
signal delivery_requested(ticket: Dictionary, guest: Node)
var correct := 0
var poor := 0
var expired := 0
var next_guest := 1
var daily_cast: Array
var order_prompt_guest: Node
var table_lips: Array[Sprite2D] = []

func resolved_count() -> int:
	return correct + poor + expired

func _ready() -> void:
	var cfg := Session.current_level()
	menu = cfg.menu.duplicate()
	daily_cast = CUSTOMER_ART.regular_cast()
	if Session.can_spawn_punch():
		var punch_index := menu.size() - 1
		daily_cast.insert(punch_index, CUSTOMER_ART.PUNCH)
		menu.insert(punch_index, Session.BANANA)
	assert(menu.size() <= daily_cast.size(), "The shift needs one unique character sheet per customer.")
	arrival_spacing = cfg.arrival_spacing
	Session.customer_resolved.connect(_on_resolved)
	_add_table_lips()

func _add_table_lips() -> void:
	var background: TextureRect = $Background
	var texture_size := background.texture.get_size()
	var cover := maxf(background.size.x / texture_size.x, background.size.y / texture_size.y)
	var origin := (background.size - texture_size * cover) / 2.0
	for region: Rect2 in TABLE_LIPS:
		var lip := Sprite2D.new()
		lip.texture = background.texture
		lip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		lip.region_enabled = true
		lip.region_rect = region
		lip.centered = false
		if Session.current_day > 0:
			lip.material = DINING_ROOM.booth_material(Session.current_day)
		var draw_position := background.position + origin + region.position * cover
		# Sort at the booth's front edge, where a walking character's feet pass it.
		var front := $Solids/BoothNE1 as CollisionShape2D
		var front_y := front.position.y + (front.shape as RectangleShape2D).size.y / 2.0
		lip.position = Vector2(draw_position.x, front_y)
		lip.offset.y = (draw_position.y - front_y) / cover
		lip.scale = Vector2.ONE * cover
		lip.hide()
		add_child(lip)
		table_lips.append(lip)

func tint_table_lips(scan_opacity: float) -> void:
	var tint: Color = $Background.modulate if Session.current_day == 0 else Color.WHITE
	for lip in table_lips:
		lip.modulate = tint.darkened(scan_opacity)
	var first_guest = guests.get(slots[0])
	var second_guest = guests.get(slots[1])
	var right_guest = guests.get(slots[2])
	table_lips[0].visible = (is_instance_valid(first_guest) and first_guest.seated) \
		or (is_instance_valid(second_guest) and second_guest.seated)
	table_lips[1].visible = is_instance_valid(right_guest) and right_guest.seated


func _process(delta: float) -> void:
	if not Session.running:
		return
	var open := false
	for guest in guests.values():
		if guest.position.y < 163:
			open = true
			break
	$OpenDoor.visible = open
	if next_guest > menu.size():
		return
	arrival_in -= delta
	if arrival_in <= 0 and line.size() < MAX_WAITING_GUESTS:
		var spawned := next_guest
		spawn_guest()
		if next_guest != spawned:
			var punch_index := menu.find(Session.BANANA)
			if spawned - 1 == punch_index:
				arrival_in = AFTER_PUNCH_SPACING
			else:
				var regular_index := spawned - 1
				if punch_index >= 0 and spawned - 1 > punch_index:
					regular_index -= 1
				arrival_in = float(arrival_spacing[regular_index % arrival_spacing.size()])

func spawn_guest(food := "") -> void:
	if line.size() >= MAX_WAITING_GUESTS or next_guest > menu.size():
		return
	var last = line.snapshot().back() if not line.is_empty() else null
	if last and last.position.y < 179:
		return
	var guest = Guest.instantiate()
	add_child(guest)
	guest.position = $Entrance.position
	if visible:
		PIXEL_FX.attach(self, guest.position - Vector2(0, 6), "welcome").z_index = -2
	guest.modulate.a = 0
	var atlas: Texture2D = daily_cast[next_guest - 1]
	var dish: String = menu[next_guest - 1] if food.is_empty() else food
	if atlas == CUSTOMER_ART.PUNCH:
		dish = Session.BANANA
		Session.record_punch_appearance()
	guest.setup(next_guest, dish, atlas)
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

func prompt_at(point: Vector2) -> String:
	var ticket := Session.selected_ticket()
	if not ticket.is_empty():
		var guest := _seated_guest_at(point)
		if guest:
			if can_deliver(ticket, guest):
				return "E   Serve #%02d  •  %s" % [ticket.id, ticket.dish]
			return "This plate belongs to customer #%02d." % ticket.customer
	return ""


func _order_guest_at(point: Vector2) -> Node:
	if not Session.running or line.is_empty() or not slots.has(-1):
		return null
	var guest = line.front()
	if guest.can_order() and point.distance_squared_to(guest.position) <= ORDER_REACH * ORDER_REACH:
		return guest
	return null


func update_order_prompt(point: Vector2, enabled: bool, use_touch := false) -> bool:
	var guest := _order_guest_at(point) if enabled else null
	if guest and prompt_at(point).begins_with("E   Serve"):
		guest = null
	if is_instance_valid(order_prompt_guest) and order_prompt_guest != guest:
		order_prompt_guest.set_order_prompt(false)
	order_prompt_guest = guest
	if guest:
		guest.set_order_prompt(true, use_touch)
	return guest != null


func _seated_guest_at(point: Vector2) -> Node:
	var nearest: Node
	var limit := 84.0
	for guest in guests.values():
		if guest.state != guest.State.WAIT or not guest.seated:
			continue
		var distance: float = point.distance_to(guest.position)
		if distance < limit:
			limit = distance
			nearest = guest
	return nearest


func interact_at(point: Vector2) -> bool:
	if not Session.running:
		return false
	var action := prompt_at(point)
	if action.begins_with("E   Serve"):
		var ticket := Session.selected_ticket()
		delivery_requested.emit(ticket, guests[ticket.customer])
		return true
	var guest := _order_guest_at(point)
	if guest:
		line.dequeue()
		var slot := slots.find(-1)
		slots[slot] = guest.number
		guest.wait_for_food(Session.take_order(guest.number, guest.desired, -1.0, slot), slot, BOOTH_SEATS[slot])
		Audio.cue("order_received")
		PIXEL_FX.attach(self, guest.position, "glint").z_index = -2
		_update_line()
		return true
	return false


func can_deliver(ticket: Dictionary, guest: Node) -> bool:
	return (Session.running and not ticket.is_empty() and is_same(ticket, Session.selected_ticket())
		and is_instance_valid(guest) and guests.get(ticket.customer) == guest
		and guest.state == guest.State.WAIT and guest.seated and ticket.dish == guest.desired)


func can_pick_up_banana() -> bool:
	var ticket := Session.banana_order()
	if ticket.is_empty():
		return false
	var guest: Node = guests.get(ticket.customer)
	return is_instance_valid(guest) and guest.state == guest.State.WAIT and guest.desired == Session.BANANA


func finish_delivery(ticket: Dictionary, guest: Node, puzzle_bonus := false) -> void:
	if can_deliver(ticket, guest):
		Session.deliver(ticket, puzzle_bonus)


func _on_resolved(id: int, happy: bool) -> void:
	if guests.has(id):
		var slot := slots.find(id)
		if slot != -1:
			slots[slot] = -1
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
	if guest.slot >= 0 and slots[guest.slot] == guest.number:
		slots[guest.slot] = -1
	guests.erase(guest.number)

func check_finished() -> void:
	if Session.running and resolved_count() == menu.size():
		Session.running = false
		Session.award_early_finish_bonus(correct > 0)
		Audio.stop_music()
		var tree := get_tree()
		await tree.create_timer(1.75, false).timeout
		while is_inside_tree() and guests.values().any(func(guest): return guest.reaction_pending()):
			await tree.physics_frame
		if is_inside_tree():
			shift_finished.emit()
