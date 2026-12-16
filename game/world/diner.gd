extends Node2D

const PIXEL_FX = preload("res://game/world/pixel_fx.gd")
const DINING_ROOM = preload("res://game/world/dining_room_art.gd")
const Guest = preload("res://game/world/Customer.tscn")
const CUSTOMER_ART = preload("res://game/world/customer_art.gd")
const Job = preload("res://game/model/cooking_job.gd")
const LINE_HEAD := Vector2(587, 348)
const BOOTH_SEATS := [
	{"position": Vector2(649, 203), "aisle": Vector2(649, 253), "reaction": Vector2(649, 284), "facing": 1, "lip": 0},
	{"position": Vector2(727, 203), "aisle": Vector2(727, 253), "reaction": Vector2(727, 284), "facing": -1, "lip": 0},
	{"position": Vector2(849, 203), "aisle": Vector2(849, 253), "reaction": Vector2(849, 284), "facing": 1, "lip": 1},
	{"position": Vector2(252, 203), "aisle": Vector2(252, 253), "reaction": Vector2(252, 284), "facing": 1, "lip": 2},
	{"position": Vector2(336, 203), "aisle": Vector2(336, 253), "reaction": Vector2(336, 284), "facing": -1, "lip": 2},
	{"position": Vector2(846, 352), "aisle": Vector2(768, 352), "reaction": Vector2(768, 340), "facing": 1, "lip": 3},
	{"position": Vector2(137, 352), "aisle": Vector2(210, 352), "reaction": Vector2(210, 340), "facing": -1, "lip": 4},
]
const TABLE_LIPS := [
	{"region": Rect2(912, 287, 78, 9), "solid": "BoothNE1"},
	{"region": Rect2(1199, 287, 78, 9), "solid": "BoothNE2"},
	{"region": Rect2(373, 287, 84, 9), "solid": "BoothNorthLeftCenter"},
	{"region": Rect2(1199, 493, 78, 9), "solid": "BoothME"},
	{"region": Rect2(98, 493, 78, 9), "solid": "BoothMW"},
]
const MAX_ACTIVE_SEATS := 3
# Reach across the counter from the chef's cashier position to the line head.
const ORDER_REACH := 180.0
const LINE_STEP := Vector2(0, 61)
const MAX_WAITING_GUESTS := 3
const AFTER_PUNCH_SPACING := 0.5
const BELL_POSITION := Vector2(532, 378)
const BELL_STAND := Vector2(546, 492)
const BELL_REACH := 84.0
const BELL_BONUS := 15
const BELL_PROMPT := "E   Ring Bell — Call Next Guest (+15 pts)"
const ENDLESS_SPACING_START := 9.0
const ENDLESS_SPACING_MIN := 4.5
const ENDLESS_SPACING_STEP := 0.25
var line := KitchenQueue.new()
var guests: Dictionary = {}
var slots: Array = []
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
var service_bell: Node2D
var bell_ready := false
var bell_ring_left := 0.0
var _endless_cast_pool: Array = []
var _endless_dish_pool: Array = []

func resolved_count() -> int:
	return correct + poor + expired

func _ready() -> void:
	slots.resize(BOOTH_SEATS.size())
	slots.fill(-1)
	var cfg := Session.current_level()
	menu = cfg.menu.duplicate()
	if not Session.deterministic_menus:
		_shuffle_menu(menu)
	daily_cast = CUSTOMER_ART.regular_cast()
	if Session.can_spawn_punch():
		var punch_index := menu.size() - 1
		daily_cast.insert(punch_index, CUSTOMER_ART.PUNCH)
		menu.insert(punch_index, Session.BANANA)
	assert(menu.size() <= daily_cast.size(), "The shift needs one unique character sheet per customer.")
	arrival_spacing = cfg.arrival_spacing
	Session.customer_resolved.connect(_on_resolved)
	_add_table_lips()
	_add_service_bell()


func _shuffle_menu(items: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = items[i]
		items[i] = items[j]
		items[j] = tmp


func _add_service_bell() -> void:
	service_bell = Node2D.new()
	service_bell.name = "ServiceBell"
	service_bell.position = BELL_POSITION
	service_bell.draw.connect(_draw_service_bell)
	add_child(service_bell)


func set_bell_ready(ready: bool) -> void:
	if bell_ready != ready:
		bell_ready = ready
		if is_instance_valid(service_bell):
			service_bell.queue_redraw()


func _draw_service_bell() -> void:
	var pressed := 2.0 if bell_ring_left > 0.14 else 0.0
	var ink := Color("#292324")
	var base := Color("#4a3629")
	var dome_shade := Color("#9c6318")
	var dome := Color("#e0a630") if bell_ready else Color("#c98f24")
	var dome_light := Color("#fff0b5") if bell_ready or bell_ring_left > 0.0 else Color("#f3cc6a")
	# Drop shadow on the counter
	service_bell.draw_rect(Rect2(-9, 2, 18, 4), Color(0.16, 0.12, 0.11, 0.35))
	# Base plate
	service_bell.draw_rect(Rect2(-9, -1, 18, 5), ink)
	service_bell.draw_rect(Rect2(-8, 0, 16, 3), base)
	service_bell.draw_rect(Rect2(-7, 0, 14, 1), Color("#735643"))
	# Brass dome
	service_bell.draw_rect(Rect2(-8, -7, 16, 7), ink)
	service_bell.draw_rect(Rect2(-6, -9, 12, 2), ink)
	service_bell.draw_rect(Rect2(-7, -6, 14, 5), dome_shade)
	service_bell.draw_rect(Rect2(-6, -7, 12, 5), dome)
	service_bell.draw_rect(Rect2(-5, -8, 10, 2), dome)
	# Highlight specular pixels
	service_bell.draw_rect(Rect2(-4, -7, 3, 2), dome_light)
	service_bell.draw_rect(Rect2(-5, -5, 2, 2), dome_light)
	# Top plunger button
	service_bell.draw_rect(Rect2(-3, -12 + pressed, 6, 4), ink)
	service_bell.draw_rect(Rect2(-2, -11 + pressed, 4, 2), dome_light)
	# Crisp ring ticks when rung
	if bell_ring_left > 0.0:
		var alpha := clampf(bell_ring_left / 0.28, 0.0, 1.0)
		var ring_col := Color(1.0, 0.94, 0.71, alpha)
		service_bell.draw_rect(Rect2(-13, -10, 2, 4), ring_col)
		service_bell.draw_rect(Rect2(-11, -13, 2, 2), ring_col)
		service_bell.draw_rect(Rect2(11, -10, 2, 4), ring_col)
		service_bell.draw_rect(Rect2(9, -13, 2, 2), ring_col)

func _add_table_lips() -> void:
	var background: TextureRect = $Background
	var texture_size := background.texture.get_size()
	var cover := maxf(background.size.x / texture_size.x, background.size.y / texture_size.y)
	var origin := (background.size - texture_size * cover) / 2.0
	for entry: Dictionary in TABLE_LIPS:
		var region: Rect2 = entry.region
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
		var front := $Solids.get_node(String(entry.solid)) as CollisionShape2D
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
		lip.visible = false
	for seat_idx in mini(slots.size(), BOOTH_SEATS.size()):
		var guest = guests.get(slots[seat_idx])
		if is_instance_valid(guest) and guest.seated:
			table_lips[int(BOOTH_SEATS[seat_idx].lip)].visible = true


func _process(delta: float) -> void:
	if bell_ring_left > 0.0:
		bell_ring_left = maxf(0.0, bell_ring_left - delta)
		if is_instance_valid(service_bell):
			service_bell.queue_redraw()
	if not Session.running:
		return
	var open := false
	for guest in guests.values():
		if guest.position.y < 163:
			open = true
			break
	$OpenDoor.visible = open
	if not _has_more_guests():
		return
	arrival_in -= delta
	if arrival_in <= 0 and line.size() < MAX_WAITING_GUESTS:
		var spawned := next_guest
		spawn_guest()
		if next_guest != spawned:
			_reset_arrival_timer(spawned)


func _has_more_guests() -> bool:
	return Session.endless_mode or next_guest <= menu.size()


func endless_arrival_spacing(spawned: int) -> float:
	return maxf(ENDLESS_SPACING_MIN, ENDLESS_SPACING_START - float(maxi(0, spawned - 1)) * ENDLESS_SPACING_STEP)


func _next_endless_cast() -> Texture2D:
	if _endless_cast_pool.is_empty():
		_endless_cast_pool = CUSTOMER_ART.regular_cast()
	return _endless_cast_pool.pop_back()


func _next_endless_dish() -> String:
	if _endless_dish_pool.is_empty():
		_endless_dish_pool = Job.DISHES.duplicate()
		if not Session.deterministic_menus:
			_shuffle_menu(_endless_dish_pool)
	return String(_endless_dish_pool.pop_back())


func _reset_arrival_timer(spawned: int) -> void:
	if Session.endless_mode:
		arrival_in = endless_arrival_spacing(spawned)
		return
	var punch_index := menu.find(Session.BANANA)
	if spawned - 1 == punch_index:
		arrival_in = AFTER_PUNCH_SPACING
	else:
		var regular_index := spawned - 1
		if punch_index >= 0 and spawned - 1 > punch_index:
			regular_index -= 1
		arrival_in = float(arrival_spacing[regular_index % arrival_spacing.size()])


func _doorway_clear() -> bool:
	if line.is_empty():
		return true
	var last = line.snapshot().back()
	return last.position.y >= 179.0


func can_ring_bell(point: Vector2) -> bool:
	if not Session.running or line.size() >= MAX_WAITING_GUESTS or not _has_more_guests():
		return false
	if point.distance_squared_to(BELL_STAND) > BELL_REACH * BELL_REACH:
		return false
	if _order_guest_at(point) != null:
		return false
	return _doorway_clear()


func _ring_bell() -> bool:
	var spawned := next_guest
	spawn_guest()
	if next_guest == spawned:
		return false
	_reset_arrival_timer(spawned)
	var points := Session.award_points(BELL_BONUS)
	Session.stats_changed.emit()
	bell_ring_left = 0.28
	if is_instance_valid(service_bell):
		service_bell.queue_redraw()
	if visible:
		PIXEL_FX.attach(self, BELL_POSITION + Vector2(0, -10), "glint")
	Audio.cue("entry_chime", 1.35)
	Session.notice.emit("Bell rung · +%d points" % points)
	return true

func spawn_guest(food := "") -> void:
	if line.size() >= MAX_WAITING_GUESTS or not _has_more_guests():
		return
	if not _doorway_clear():
		return
	var guest = Guest.instantiate()
	add_child(guest)
	guest.position = $Entrance.position
	if visible:
		PIXEL_FX.attach(self, guest.position - Vector2(0, 6), "welcome").z_index = -2
	guest.modulate.a = 0
	var atlas: Texture2D
	var dish: String
	if Session.endless_mode:
		atlas = _next_endless_cast()
		dish = _next_endless_dish() if food.is_empty() else food
	else:
		atlas = daily_cast[next_guest - 1]
		dish = menu[next_guest - 1] if food.is_empty() else food
		if atlas == CUSTOMER_ART.PUNCH:
			dish = Session.BANANA
			Session.record_punch_appearance()
	var archetype := Session.ARCHETYPE_REGULAR if dish == Session.BANANA else Session.roll_archetype()
	guest.setup(next_guest, dish, atlas, archetype)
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
	if can_ring_bell(point):
		return BELL_PROMPT
	return ""


func active_seat_count() -> int:
	var count := 0
	for id in slots:
		if id != -1:
			count += 1
	return count


func has_open_seat() -> bool:
	return active_seat_count() < MAX_ACTIVE_SEATS and slots.has(-1)


func _pick_open_seat() -> int:
	if not has_open_seat():
		return -1
	if Session.deterministic_menus:
		return slots.find(-1)
	var occupied_lips := {}
	for i in mini(slots.size(), BOOTH_SEATS.size()):
		if slots[i] != -1:
			occupied_lips[int(BOOTH_SEATS[i].lip)] = true
	var preferred: Array[int] = []
	var available: Array[int] = []
	for i in mini(slots.size(), BOOTH_SEATS.size()):
		if slots[i] == -1:
			available.append(i)
			if not occupied_lips.has(int(BOOTH_SEATS[i].lip)):
				preferred.append(i)
	var pool := preferred if not preferred.is_empty() else available
	return -1 if pool.is_empty() else pool[randi_range(0, pool.size() - 1)]


func _order_guest_at(point: Vector2) -> Node:
	if not Session.running or line.is_empty() or not has_open_seat():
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
		var slot := _pick_open_seat()
		if slot == -1:
			return false
		line.dequeue()
		slots[slot] = guest.number
		guest.wait_for_food(Session.take_order(guest.number, guest.desired, -1.0, slot, guest.archetype), slot, BOOTH_SEATS[slot])
		Audio.cue("order_received")
		PIXEL_FX.attach(self, guest.position, "glint").z_index = -2
		_update_line()
		return true
	if can_ring_bell(point):
		return _ring_bell()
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
	Session.record_line_abandon()
	check_finished()

func _on_departed(guest) -> void:
	if guest.slot >= 0 and guest.slot < slots.size() and slots[guest.slot] == guest.number:
		slots[guest.slot] = -1
	guests.erase(guest.number)

func check_finished() -> void:
	if not Session.running:
		return
	if Session.endless_mode:
		if Session.endless_expired >= Session.ENDLESS_MAX_EXPIRED or Session.satisfaction <= 0:
			Session.running = false
			Audio.stop_music()
			var tree := get_tree()
			await tree.create_timer(1.25, false).timeout
			if is_inside_tree():
				shift_finished.emit()
		return
	if resolved_count() == menu.size():
		Session.running = false
		Session.award_early_finish_bonus(correct > 0)
		Audio.stop_music()
		var tree := get_tree()
		await tree.create_timer(1.75, false).timeout
		while is_inside_tree() and guests.values().any(func(guest): return guest.reaction_pending()):
			await tree.physics_frame
		if is_inside_tree():
			shift_finished.emit()
