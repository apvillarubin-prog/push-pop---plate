extends Node

const BurgerSolver = preload("res://tests/burger_solver.gd")
const BurgerInput = preload("res://tests/burger_input.gd")
const TraySolver = preload("res://tests/tray_solver.gd")
const Job = preload("res://game/model/cooking_job.gd")

var game
var failures := 0
var checks := 0


func _ready() -> void:
	run.call_deferred()


func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(description)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func press_action(action: StringName) -> void:
	var input := InputEventAction.new()
	input.action = action
	input.pressed = true
	get_viewport().push_input(input, true)
	input.pressed = false
	get_viewport().push_input(input, true)
	await get_tree().physics_frame


func interact() -> void:
	await press_action(&"interact")


func select_key(key: Key) -> void:
	var input := InputEventKey.new()
	input.keycode = key
	input.pressed = true
	get_viewport().push_input(input, true)
	input.pressed = false
	get_viewport().push_input(input, true)


func enter_shift() -> void:
	get_tree().change_scene_to_file("res://game/world/Shift.tscn")
	await get_tree().scene_changed
	game = get_tree().current_scene
	game.diner.arrival_in = 999.0
	await wait(.27)


func accept_orders() -> Array:
	game.diner.menu = [Job.BURGER, Job.PIZZA, Job.PIZZA, Job.CHICKEN]
	for i in 3:
		game.diner.spawn_guest()
		var guest: Node2D = game.diner.line.snapshot().back()
		guest.position = game.diner.LINE_HEAD - game.diner.LINE_STEP * i
		guest.queue_at(guest.position)
	for i in 3:
		game.chef.position = game.diner.line.front().position + Vector2(-35, 0)
		await interact()
	await interact()
	Session.scanner_cooldown = 0.0
	game.cleaning.message_left = 0.0
	check(Session.orders.size() == 3 and game.diner.next_guest == 4,
		"Three rapid presses accept orders without waiting for arrivals, and the fourth is capped")
	return Session.orders.snapshot()


func cross_door(to_kitchen: bool) -> void:
	game.chef.position = Vector2(674 if to_kitchen else 495, 487)
	Input.action_press("move_down")
	await wait(.8)
	Input.action_release("move_down")
	await wait(.1)
	check(game.in_kitchen == to_kitchen, "Used the service doorway")
	var panel: Control = game.hud.satisfaction_panel
	var stars: Control = game.hud.star_panel
	var stats: Control = game.hud.get_node("HudRoot/StatsHUD")
	var belt: Control = game.hud.tray_belt
	var hint: Control = game.hud.hint_panel
	var portal: Control = (game.kitchen if to_kitchen else game.diner).get_node("PortalGlow")
	if to_kitchen:
		check(belt.bell_button.disabled, "The HUD bell is disabled in the kitchen")
	var window := get_window()
	var original_size := window.size
	var original_time := Session.time_left
	for dimensions in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		window.size = dimensions
		Session.time_left = Session.rush_threshold()
		await get_tree().process_frame
		await get_tree().process_frame
		var bounds := screen_rect(panel, Rect2(Vector2.ZERO, panel.size))
		check(get_viewport().get_visible_rect().encloses(bounds)
			and not bounds.intersects(screen_rect(stars, Rect2(Vector2.ZERO, stars.size)))
			and not bounds.intersects(screen_rect(stats, Rect2(Vector2.ZERO, stats.size))),
			"Satisfaction panel fits in rush at %s" % dimensions)
		var belt_rect := screen_rect(belt, Rect2(Vector2.ZERO, belt.size))
		var portal_rect := screen_rect(portal, Rect2(Vector2.ZERO, portal.size))
		check(is_equal_approx(belt.position.x + belt.size.x, Display.DESIGN_SIZE.x - belt.RIGHT_INSET)
			and get_viewport().get_visible_rect().encloses(belt_rect.grow(2))
			and belt_rect.position.x > portal_rect.end.x
			and not belt_rect.intersects(screen_rect(hint, Rect2(Vector2.ZERO, hint.size))),
			"Tray stays in the bottom-right corner and clears the service entrance at %s" % dimensions)
		if game.touch_controls:
			for pad in game.touch_controls.get_children():
				var pad_panel: Panel = pad.get_child(0)
				check(not belt_rect.intersects(screen_rect(pad_panel, Rect2(Vector2.ZERO, pad_panel.size))),
					"Tray clears the touch controls at %s" % dimensions)
	window.size = original_size
	Session.time_left = original_time
	await get_tree().process_frame


func screen_rect(item: CanvasItem, bounds: Rect2) -> Rect2:
	var transform := item.get_global_transform_with_canvas()
	var start := transform * bounds.position
	return Rect2(start, transform * bounds.end - start).abs()


func click_button(button: Button) -> void:
	var point := button.get_global_transform_with_canvas() * (button.size / 2.0)
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = point
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		get_viewport().push_input(click, true)


func cook(ticket: Dictionary) -> void:
	check(is_same(Session.next_to_cook(), ticket), "Oldest uncooked ticket is next")
	game.chef.position = Vector2(308 if ticket.dish == Job.BURGER else 525, 200)
	await interact()
	var station: Control = game.station
	if not station:
		check(false, "Cooking station opened for ticket #%02d" % ticket.id)
		return
	check(is_same(station.ticket, ticket), "The station opened this customer's ticket")
	var timer: float = game.cleaning.until_drain
	await wait(.1)
	check(is_equal_approx(game.cleaning.until_drain, timer), "Cooking freezes the existing mess timer")
	if ticket.dish == Job.BURGER:
		var moves := BurgerSolver.solve(station.job)
		if not moves.is_empty():
			var pick := BurgerInput.pick_point(station, moves[0].x)
			BurgerInput.button(station, pick, true, false)
			check(station.source >= 0, "Grabbed a burger layer while the cleaning event is active")
			var cancel := InputEventKey.new()
			cancel.physical_keycode = KEY_Q
			cancel.pressed = true
			get_viewport().push_input(cancel, true)
			await wait(.25)
			check(station.source == -1 and Session.scanner_cooldown == 0.0,
				"Q still cancels the burger drag without activating the scanner")
		for move in moves:
			BurgerInput.transfer(station, move.x, move.y)
			await wait(.25)
	else:
		for _pizza in station.job.recipes.size():
			for ingredient in station.job.pizza_toppings:
				station.toggle(ingredient)
			station.bake()
			await wait(station.job.bake_seconds + .12)
	await wait(1.25)
	check(ticket.status == "Ready" and game.station == null and game.in_kitchen,
		"Ticket #%02d plated without leaving the kitchen" % ticket.id)


func approach(ticket: Dictionary) -> void:
	var guest: Node = game.diner.guests[ticket.customer]
	game.chef.position = guest.seat_aisle
	await get_tree().physics_frame


func serve(ticket: Dictionary, index: int, expected_next: int, expected_award := -1, skip := false) -> void:
	await approach(ticket)
	await interact()
	var puzzle: Control = game.station
	if not puzzle:
		check(false, "Tray Trail opened for #%02d" % ticket.id)
		return
	var before := Session.score
	var satisfaction := Session.satisfaction
	var multiplier := 2 if Session.rush_active() else 1
	var tips := Session.speed_tips
	var combo := Session.combo_bonus
	var prior_slots := Session.tray.duplicate(true)
	Session.set_process(false)
	if skip and game.admin_commands:
		click_button(game.find_child("AdminToggle", true, false))
		await wait(.04)
		var shortcut: Button = game.find_child("SkipTrayTrail", true, false)
		check(shortcut.is_visible_in_tree() and not shortcut.disabled and puzzle.puzzle.solved_route().is_empty(),
			"Skip Tray Trail is available while the route is unsolved")
		click_button(shortcut)
	else:
		for cell in TraySolver.solve(puzzle.puzzle):
			puzzle._slide(cell)
			await wait(.22)
		await wait(1.4)
	Session.set_process(true)
	prior_slots[index] = {}
	check(game.station == null and ticket.status == "Served" and Session.tray == prior_slots
		and Session.selected_slot == expected_next and Session.delivery_order == 0,
		"Only slot %d cleared after serving its own customer" % (index + 1))
	var award := Session.score_happy + Session.speed_tips - tips + Session.combo_bonus - combo
	var actual := Session.score - before
	check(actual == roundi(award * multiplier * satisfaction / 100.0)
		and (expected_award < 0 or actual == expected_award)
		and Session.satisfaction == 100 and not Session.deliver(ticket),
		"Ticket #%02d used pre-handoff satisfaction once and refilled the bar" % ticket.id)
	print("Handoff slot %d, ticket #%02d, customer #%02d, award %d, total %d" %
		[index + 1, ticket.id, ticket.customer, Session.score - before, Session.score])


func test_trip() -> void:
	var belt: Control = game.hud.tray_belt
	var original_position := belt.position
	check(belt.captions[1].text.is_empty() and belt.icons[1].texture == null
		and belt.keys.map(func(key): return key.text) == ["1", "2", "3", "4"], "Empty slots show their numbers only")
	var tickets := await accept_orders()
	check(Audio.stream != null and Audio.stream.resource_path.ends_with("order_received.wav"),
		"Accepting a ticket plays the new order cue")
	check(tickets.size() == 3, "Accepted all three customers at the register")
	if tickets.size() != 3:
		return
	game.cleaning.event_in = 0.0
	await get_tree().process_frame
	if game.cleaning.tree != null:
		# Keep the spill active without placing a cleaning target beside the test customers.
		var locations: Array = game.cleaning.LOCATIONS
		game.cleaning.spots = [locations[3], locations[5], locations[9]]
	await cross_door(true)
	check(game.cleaning.tree != null, "Cleaning event stays active while the chef cooks and serves")
	check(belt.position == original_position, "Belt keeps the same anchor in the kitchen")
	for i in tickets.size():
		await cook(tickets[i])
		var slot: Dictionary = Session.tray[i]
		check(slot.get("order") == tickets[i].id and slot.get("customer") == tickets[i].customer
			and slot.get("dish") == tickets[i].dish and slot.get("quality", false),
			"First empty slot keeps ticket, customer, dish and quality")
		check(Session.selected_slot == 0 and Session.hand.get("order") == tickets[0].id,
			"Adding a plate keeps the existing selection")
	check(Session.tray_full() and Session.score == 0, "All three dishes carried together with zero points before delivery")
	game.chef.position = Vector2(525, 200)
	await interact()
	check(game.station == null and game.hud.notice_label.text == "Tray full — deliver a dish first",
		"A full belt gives a clear message at the station")
	var carried := Session.tray.duplicate(true)
	select_key(KEY_1)
	check(Session.hand.is_empty() and Session.tray == carried, "Selecting the scanner preserves all plates")
	await cross_door(false)
	check(Session.tray == carried and Session.selected_slot == Session.SCANNER_SLOT, "Changing rooms preserves the scanner and all plates")
	select_key(KEY_2)
	check(game.hud.tray_belt.captions[2].text == "#02" and game.hud.tray_belt.captions[3].text == "#03",
		"Identical icons show different ticket numbers")

	await approach(tickets[1])
	await interact()
	check(game.station == null and Session.tray_full()
		and game.hud.notice_label.text == "This plate belongs to customer #01.",
		"Wrong customer keeps the plate and shows its owner")
	select_key(KEY_3)
	check(Session.selected_slot == 1 and Session.hand.get("order") == tickets[1].id
		and game.chef.dish_icon.texture == DinerUI.dish_icon(Job.PIZZA),
		"Key 3 updates the pizza in the chef's hands")
	await interact()
	check(game.station != null and Session.delivery_order == tickets[1].id, "Second slot opens its own locked delivery")
	if game.station:
		select_key(KEY_4)
		check(not Session.select_slot(2) and Session.selected_slot == 1, "Cannot switch plates in an open puzzle")
		await press_action(&"ui_cancel")
	check(Session.tray_full() and Session.delivery_order == 0 and Session.hand.get("order") == tickets[1].id
		and Session.score == 0, "Cancel keeps all plates and releases the lock")
	Session.satisfaction = 80
	tickets[1].front_since = Session.clock - 100.0
	await serve(tickets[1], 1, 2, 200)
	check(Audio.customer_voice_player.stream != null
		and Audio.customer_voice_player.stream.resource_path.ends_with("customer_happy.wav"),
		"Successful service plays the happy voice line")
	check(Session.tray[2].get("order") == tickets[2].id and Session.tray[1].is_empty(),
		"Slot 4 remains on key 4 after slot 3 is emptied")
	select_key(KEY_4)
	Session.time_left = Session.rush_threshold() - 1.0
	Session.streak = 0
	Session.satisfaction = 80
	tickets[2].front_since = Session.clock - 100.0
	await serve(tickets[2], 2, 0, 400)
	Session.time_left = Session.rush_threshold() + 20.0
	select_key(KEY_2)
	await serve(tickets[0], 0, -1, -1, true)
	check(game.diner.correct == 3 and Session.orders.is_empty() and not game.chef.plate.visible,
		"One kitchen trip served all three customers in slot order 3, 4, 2")


func test_expiration() -> void:
	await enter_shift()
	var tickets := await accept_orders()
	check(tickets.size() == 3, "Accepted three customers for expiration")
	if tickets.size() != 3:
		return
	var shortcut: Button = game.find_child("DevCompleteDish", true, false)
	if shortcut:
		var widget: Button = game.find_child("AdminToggle", true, false)
		check(widget.text == "A" and not shortcut.is_visible_in_tree(), "Admin commands start collapsed behind A")
		click_button(widget)
		var skip: Button = game.find_child("SkipTrayTrail", true, false)
		check(shortcut.is_visible_in_tree() and shortcut.get_parent().get_child_count() == 4 and skip.disabled,
			"A opens four commands and Skip Tray Trail requires an active delivery")
		for i in 3:
			await wait(.04)
			click_button(shortcut)
	else:
		for ticket in tickets:
			Session._plate_ticket(ticket, true)
	check(Session.tray_full() and Session.score == 0, "Dev plating uses the belt and awards no points")
	var button: Button = game.hud.tray_belt.buttons[2]
	click_button(button)
	check(Session.selected_slot == 1, "The second tray circle is clickable")
	button = game.hud.tray_belt.buttons[1]
	var point := button.get_global_transform_with_canvas() * (button.size / 2.0)
	for pressed in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.position = point
		touch.pressed = pressed
		get_viewport().push_input(touch, true)
		await get_tree().process_frame
	check(Session.selected_slot == 0, "A touch tap selects the first tray circle")
	var scanner_btn: Button = game.hud.tray_belt.buttons[0]
	Session.scanner_cooldown = 0.0
	click_button(scanner_btn)
	check(Session.selected_slot == Session.SCANNER_SLOT and Session.scanner_cooldown == 0.0,
		"Clicking Slot 1 from a plate equips the scanner")
	click_button(scanner_btn)
	check(Session.scanner_cooldown == 5.0 and game.cleaning.message == "No dirt detected",
		"Clicking Slot 1 while already selected triggers a scan")
	Session.scanner_cooldown = 0.0
	game.cleaning.message = ""
	game.cleaning.message_left = 0.0
	var scanner_point := scanner_btn.get_global_transform_with_canvas() * (scanner_btn.size / 2.0)
	for pressed in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.position = scanner_point
		touch.pressed = pressed
		get_viewport().push_input(touch, true)
		await get_tree().process_frame
	check(Session.scanner_cooldown > 4.5 and (game.cleaning.message == "No dirt detected" or game.cleaning.scan_left > 0.0),
		"Tapping Slot 1 while already selected triggers a scan")
	Session.scanner_cooldown = 0.0
	game.cleaning.message = ""
	game.cleaning.message_left = 0.0
	await interact()
	check(Session.scanner_cooldown > 4.5 and (game.cleaning.message == "No dirt detected" or game.cleaning.scan_left > 0.0),
		"Pressing interact while Slot 1 is selected triggers a scan")
	Session.scanner_cooldown = 0.0
	game.cleaning.message_left = 0.0
	select_key(KEY_3)
	var before := Session.tray.duplicate(true)
	Audio.customer_voice_player.stop()
	tickets[1].left = 0.02
	await wait(.16)
	before[1] = {}
	check(Session.satisfaction == 85 and game.hud.satisfaction_label.text == "Satisfaction 85%",
		"An accepted order expires once and lowers the visible bar by 15 points")
	check(Session.tray == before and tickets[1].status == "Expired" and game.diner.expired == 1
		and Session.selected_slot == 2 and Session.hand.get("order") == tickets[2].id,
		"Expiry clears only the matching duplicate dish and selects the next occupied slot")
	check(Audio.customer_voice_player.stream != null
		and Audio.customer_voice_player.stream.resource_path.ends_with("customer_unserved.wav"),
		"Expiration plays the unhappy voice line")
	game.diner.spawn_guest()
	var next_guest: Node2D = game.diner.line.front()
	next_guest.position = game.diner.LINE_HEAD
	next_guest.queue_at(next_guest.position)
	game.chef.position = next_guest.position + Vector2(-35, 0)
	await interact()
	check(Session.orders.size() == 3 and Session.orders.snapshot().back().id == 4
		and Session.tray == before, "Expiration immediately frees an order slot without moving either plate")

	if shortcut:
		var speed: Button = game.find_child("SpeedBoost", true, false)
		var finish: Button = game.find_child("DevFinishLevel", true, false)
		var normal_speed := Engine.time_scale
		click_button(speed)
		check(is_equal_approx(Engine.time_scale, normal_speed * 4.0), "4× Speed quadruples the game time scale")
		click_button(speed)
		check(is_equal_approx(Engine.time_scale, normal_speed), "4× Speed toggles back to normal")
		click_button(speed)
		Session.result_recorded = true # Keep the test from writing the player's save.
		click_button(finish)
		await wait(.04)
		check(game.results_shown and Session.stars_for_points(Session.score) >= 1
			and is_equal_approx(Engine.time_scale, normal_speed), "Finish Level shows results and restores the game speed")


func run() -> void:
	get_tree().current_scene = null
	get_tree().root.size = Vector2i(660, 420)
	Session.tutorial_seen = true
	Session.always_open_tray_trail = true
	Session.deterministic_menus = true
	Session.punch_seen = true
	Session.sound_on = true
	Session.select_day(0)
	await enter_shift()
	await test_trip()
	await test_expiration()
	for happy in [true, false]:
		var captions := {}
		var clips := {}
		for i in 5:
			Audio.customer_voice_player.stop()
			captions[Audio.customer_voice(happy)] = true
			var clip := Audio.customer_voice_player.stream
			if clip and clip.get_length() > 0 and clip.get_length() <= 1.75:
				clips[clip.resource_path] = true
		check(captions.size() == 5 and clips.size() == 5, "Five distinct short voices and captions per reaction")
	print("Tray inventory: %d checks, %d failed" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
