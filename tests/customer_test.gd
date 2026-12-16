extends Node

const ART = preload("res://game/world/customer_art.gd")
const DINER = preload("res://game/world/Diner.tscn")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func verify_rest_cycles() -> void:
	var resting: Array[AnimatedSprite2D] = []
	for sheet in ART.SHEETS:
		for rest in ART.REST_ANIMATIONS:
			var sprite := AnimatedSprite2D.new()
			add_child(sprite)
			ART.assign(sprite, sheet)
			sprite.set_meta(&"loops_before_blink", 1)
			sprite.play(rest)
			resting.append(sprite)
	await get_tree().create_timer(1.1).timeout
	for sprite in resting:
		check(str(sprite.animation).ends_with("_blink"), "Rest animation enters its blink loop")
	await get_tree().create_timer(1.0).timeout
	for sprite in resting:
		check(sprite.animation in ART.REST_ANIMATIONS, "Rest animation returns to its open loop")
		sprite.queue_free()

func _ready() -> void:
	Session.sound_on = false
	check(ART.SHEETS.size() >= 14, "Missing customer sheets")
	var sprites: Array[AnimatedSprite2D] = []
	var count := 0
	for sheet in ART.SHEETS:
		var image := Image.load_from_file(ProjectSettings.globalize_path(sheet.resource_path))
		var frames := ART.animations(sheet)
		for row in ART.ROWS:
			var anim: StringName = row[0]
			var label: String = sheet.resource_path + " " + str(anim)
			var once := anim in [&"happy", &"angry"]
			if once:
				check(frames.get_animation_speed(anim) == 9.0, label + " plays at 75% speed")
			check(frames.get_frame_count(anim) == row[1] and frames.get_animation_speed(anim) == row[2]
				and frames.get_animation_loop(anim) != once, label)
			for i in row[1]:
				var rect := Rect2i(frames.get_frame_texture(anim, i).region)
				var used := image.get_region(rect).get_used_rect()
				check(used.size.y > rect.size.y * 0.5 and used.size.x > rect.size.x * 0.25, label + str(i))
				count += 1
			var sprite := AnimatedSprite2D.new()
			add_child(sprite)
			sprite.sprite_frames = frames
			sprite.play(anim)
			sprites.append(sprite)
	await get_tree().create_timer(1.5).timeout
	for sprite in sprites:
		var loop := sprite.sprite_frames.get_animation_loop(sprite.animation)
		check(sprite.is_playing() == loop and (loop or sprite.frame == 11), str(sprite.animation))
		sprite.queue_free()
	print("Checked ", count, " frames and ", sprites.size(), " animations")
	await verify_rest_cycles()
	Session.new_shift()
	Session.deterministic_menus = true
	Session.punch_seen = true
	var diner := DINER.instantiate()
	add_child(diner)
	diner.set_process(false)
	var seen := {}
	for atlas in diner.daily_cast:
		check(not seen.has(atlas), "The daily cast contains each sheet once")
		seen[atlas] = true
	seen.clear()
	diner.menu = ["Burger", "Fried Chicken", "Pizza", "Burger", "Burger"]
	check(not diner.interact_at(diner.LINE_HEAD), "An empty line cannot generate an order")
	for i in 4:
		diner.spawn_guest()
		var guest = diner.guests[i + 1]
		check(not seen.has(guest.sprite.sprite_frames), "A customer appears only once per day")
		seen[guest.sprite.sprite_frames] = true
		guest.speed = 900
		guest.set_meta("appearance", guest.sprite.sprite_frames)
		var directions := {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}
		for direction in directions:
			guest.animate(directions[direction])
			check(guest.sprite.animation == "walk_" + direction, direction)
		guest.animate(Vector2.ZERO)
		check(guest.sprite.animation == "idle", "Idle")
		guest.position = diner.LINE_HEAD
		if i < 3:
			var outside: Vector2 = diner.LINE_HEAD + Vector2(diner.ORDER_REACH + 1, 0)
			check(diner.update_order_prompt(diner.LINE_HEAD, true) and guest.order_prompt.visible
				and guest.order_prompt.text == "Press [E] to Take Order",
				"Nearby customer shows the prompt")
			check(not diner.update_order_prompt(outside, true) and not guest.order_prompt.visible,
				"Walking away hides the prompt")
			check(not diner.interact_at(outside), "Cannot take the order out of range")
			var cashier: Vector2 = diner.get_node("Register").position
			check(diner.update_order_prompt(cashier, true) and guest.order_prompt.visible,
				"Chef sees the customer prompt from behind the cashier counter")
			check(diner.interact_at(cashier) and not guest.order_prompt.visible,
				"Taking the order hides the prompt immediately")
			check(guest.order_icon == DinerUI.dish_icon(guest.ticket.dish), "Order bubble uses the ticket's dish sprite")
			check(not diner.update_order_prompt(diner.LINE_HEAD, true) and not diner.interact_at(diner.LINE_HEAD),
				"An accepted order cannot be taken again")
			await get_tree().create_timer(1.0).timeout
			check(guest.seated and guest.sprite.animation == ("seat_left" if i == 1 else "seat_right"), "Seat")
		else:
			check(not diner.update_order_prompt(diner.LINE_HEAD, true) and not diner.interact_at(diner.LINE_HEAD),
				"A full order queue blocks the prompt and interaction")
			guest.line_patience = 0
	for i in 3:
		var guest = diner.guests[i + 1]
		if i == 2:
			Session._plate_ticket(guest.ticket, true)
			Session.select_slot(0)
			check(Session.lock_delivery(guest.ticket), "Start delivery before deadline")
			guest.ticket.left = 0
			check(not Session.deliver(guest.ticket), "Late order rejected")
		else:
			Session._plate_ticket(guest.ticket, i == 0)
			Session.select_slot(0)
			check(Session.lock_delivery(guest.ticket) and Session.deliver(guest.ticket), "Delivery")
			check(guest.state == guest.State.EAT, "Eating")
	await get_tree().create_timer(0.8).timeout
	for id in diner.guests:
		var guest = diner.guests[id]
		check(guest.sprite.sprite_frames == guest.get_meta("appearance"), "Appearance")
		check(guest.sprite.animation == ("happy" if id == 1 else "angry") and guest.sprite.is_playing(), "Reaction %d" % id)
		if id <= 3:
			check(not guest.seated and guest.position.is_equal_approx(guest.reaction_point),
				"Customer %d reacts after reaching the aisle" % id)
			for obstacle: CollisionShape2D in diner.get_node("Solids").get_children():
				if obstacle.shape is RectangleShape2D:
					var size: Vector2 = obstacle.shape.size
					var bounds := Rect2(obstacle.position - size * 0.5, size)
					check(not bounds.grow(5).has_point(guest.position), "Reaction point clears " + str(obstacle.name))
	await get_tree().create_timer(2.5).timeout
	check(diner.guests.is_empty() and diner.line.is_empty(), "Departures")
	check(diner.correct == 1 and diner.poor == 1 and diner.expired == 2, "Outcomes")
	diner.free()
	await verify_multi_booth_and_archetypes()
	print("Customer test failures: ", failures)
	get_tree().quit(int(failures > 0))


func verify_multi_booth_and_archetypes() -> void:
	# 1. Verify all 7 BOOTH_SEATS aisle & reaction points clear every Solids shape and are reachable.
	Session.select_day(2)
	Session.new_shift()
	Session.deterministic_menus = false
	var diner := DINER.instantiate()
	add_child(diner)
	diner.set_process(false)
	check(diner.BOOTH_SEATS.size() == 7 and diner.MAX_ACTIVE_SEATS == 3,
		"Diner has 7 booth seats across 5 booths while capping active seats at 3")
	for i in diner.BOOTH_SEATS.size():
		var seat: Dictionary = diner.BOOTH_SEATS[i]
		check(seat.position.distance_to(seat.aisle) <= 84.0, "Seat %d reachable from its aisle" % i)
		for pt_key in ["aisle", "reaction"]:
			var pt: Vector2 = seat[pt_key]
			for obstacle: CollisionShape2D in diner.get_node("Solids").get_children():
				if obstacle.shape is RectangleShape2D:
					var size: Vector2 = obstacle.shape.size
					var bounds := Rect2(obstacle.position - size * 0.5, size)
					check(not bounds.grow(5).has_point(pt),
						"Seat %d %s clears %s" % [i, pt_key, obstacle.name])

	# 2. Non-deterministic seating distributes across booths beyond the first 3 seats.
	var used_seats := {}
	for attempt in 12:
		diner.slots.fill(-1)
		for s in 3:
			var picked: int = diner._pick_open_seat()
			check(picked != -1, "Open seat picked")
			diner.slots[picked] = s + 1
			used_seats[picked] = true
		check(not diner.has_open_seat(), "MAX_ACTIVE_SEATS = 3 blocks a 4th active seated order")
	check(used_seats.size() > 3, "Non-deterministic seating uses booths beyond the first 3 seats")
	diner.free()

	# 3. Archetype assignment: Days 1-2 & deterministic_menus stay REGULAR; Days 3-6 roll all three.
	Session.deterministic_menus = true
	Session.select_day(3)
	for _i in 20:
		check(Session.roll_archetype() == Session.ARCHETYPE_REGULAR, "Deterministic mode forces REGULAR")
	Session.deterministic_menus = false
	for day in [0, 1]:
		Session.select_day(day)
		for _i in 20:
			check(Session.roll_archetype() == Session.ARCHETYPE_REGULAR, "Day %d assigns only REGULAR" % (day + 1))
	Session.select_day(2)
	var seen_types := {}
	for _i in 200:
		seen_types[Session.roll_archetype()] = true
	check(seen_types.has(Session.ARCHETYPE_REGULAR) and seen_types.has(Session.ARCHETYPE_COMMUTER)
		and seen_types.has(Session.ARCHETYPE_CRITIC), "Day 3+ rolls REGULAR, COMMUTER, and CRITIC")

	# 4. Commuter & Critic patience, scoring, Petot, Satisfaction, and +10% next-dish boost.
	Session.select_day(2)
	Session.new_shift()
	Session.time_left = Session.shift_duration # outside rush
	var comm_t := Session.take_order(1, "Burger", -1.0, 0, Session.ARCHETYPE_COMMUTER)
	check(is_equal_approx(comm_t.max_patience, Session.patience_seconds * 0.72), "Commuter has 0.72x patience")
	Session._plate_ticket(comm_t, true)
	Session.select_slot(0)
	Session.lock_delivery(comm_t)
	Session.deliver(comm_t)
	check(Session.score == Session.score_happy + Session.speed_tip_bonus * 2
		and Session.petot == Session.petot_happy + Session.COMMUTER_EXTRA_PETOT,
		"Fast Commuter awards 2x speed_tip_bonus (+100 pts) and +3 extra Petot")

	Session.new_shift()
	Session.time_left = Session.shift_duration
	Session.satisfaction = 50
	var crit_t := Session.take_order(1, "Burger", -1.0, 0, Session.ARCHETYPE_CRITIC)
	check(is_equal_approx(crit_t.max_patience, Session.patience_seconds * 0.85), "Critic has 0.85x patience")
	Session._plate_ticket(crit_t, true)
	Session.select_slot(0)
	Session.lock_delivery(crit_t)
	Session.deliver(crit_t)
	check(Session.satisfaction == Session.MAX_SATISFACTION and Session.critic_boost_active
		and Session.score == Session.score_happy + Session.speed_tip_bonus + Session.CRITIC_SERVE_BONUS,
		"Critic refills Satisfaction to 100%, adds +120 bonus pts, and arms +10% boost")
	var score_after_critic := Session.score
	var reg_t := Session.take_order(2, "Burger", -1.0, 1, Session.ARCHETYPE_REGULAR)
	Session._plate_ticket(reg_t, true)
	Session.select_slot(0)
	Session.lock_delivery(reg_t)
	Session.deliver(reg_t)
	var expected_next := roundi(float(Session.score_happy + Session.speed_tip_bonus + Session.combo_step_bonus) * 1.10)
	check(not Session.critic_boost_active and Session.score - score_after_critic == expected_next,
		"Next dish receives +10% Critic score boost and consumes the boost")

	var crit_exp := Session.take_order(3, "Burger", 0.01, 2, Session.ARCHETYPE_CRITIC)
	Session._resolve(crit_exp, false, "Expired")
	check(Session.satisfaction == Session.MAX_SATISFACTION - (Session.late_order_penalty + Session.CRITIC_EXPIRE_PENALTY),
		"Expired Critic costs extra -10 Satisfaction")

	# 5. HUD OrderTicket ArchetypeBadge visibility.
	Session.new_shift()
	var hud := preload("res://game/ui/HUD.tscn").instantiate()
	add_child(hud)
	Session.take_order(1, "Burger", -1.0, 0, Session.ARCHETYPE_REGULAR)
	Session.take_order(2, "Pizza", -1.0, 1, Session.ARCHETYPE_COMMUTER)
	Session.take_order(3, "Fried Chicken", -1.0, 2, Session.ARCHETYPE_CRITIC)
	hud.sync()
	check(hud.cards.size() == 3, "HUD renders 3 OrderTicket cards")
	check(not hud.cards[0].get_node("VBox/SummaryRow/PortraitSlot/ArchetypeBadge").visible,
		"REGULAR ticket hides ArchetypeBadge")
	var b1 = hud.cards[1].get_node("VBox/SummaryRow/PortraitSlot/ArchetypeBadge")
	var b2 = hud.cards[2].get_node("VBox/SummaryRow/PortraitSlot/ArchetypeBadge")
	check(b1.visible and b1.archetype == Session.ARCHETYPE_COMMUTER, "COMMUTER ticket shows ArchetypeBadge")
	check(b2.visible and b2.archetype == Session.ARCHETYPE_CRITIC, "CRITIC ticket shows ArchetypeBadge")
	hud.free()
