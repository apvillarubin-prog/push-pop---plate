extends Node

const SHIFT = preload("res://game/world/Shift.tscn")
const TITLE = preload("res://game/ui/Title.tscn")
const CUSTOMER_ART = preload("res://game/world/customer_art.gd")
var game
var checks := 0
var failures := 0


func _ready() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func press_e() -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = true
	get_viewport().push_input(event, true)
	event.pressed = false
	get_viewport().push_input(event, true)


func press_q() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_Q
	event.pressed = true
	get_viewport().push_input(event, true)
	event.pressed = false
	get_viewport().push_input(event, true)


func click(button: Button) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = button.get_global_transform_with_canvas() * (button.size * 0.5)
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		get_viewport().push_input(event, true)


func start_shift(day: int) -> void:
	Session.select_day(day)
	Session.tutorial_seen = true
	game = SHIFT.instantiate()
	add_child(game)


func close_shift() -> void:
	game.queue_free()
	await get_tree().process_frame


func cross_door(to_kitchen: bool) -> void:
	game.chef.position = Vector2(674 if to_kitchen else 495, 487)
	Input.action_press("move_down")
	await wait(.78)
	Input.action_release("move_down")
	await wait(.08)
	check(game.in_kitchen == to_kitchen and not game.transitioning, "Used the service doorway")


func reach_punch() -> Node:
	game.diner.arrival_in = INF
	var punch_number: int = game.diner.menu.size() - 1
	for number in range(1, punch_number):
		game.diner.spawn_guest()
		var guest: Node = game.diner.guests[number]
		check(guest.desired != Session.BANANA and not Session.punch_seen,
			"Regular customer %d arrives before Punch" % number)
		guest.position = game.diner.LINE_HEAD
		guest.speed = 2000
		guest.line_patience = 0.001
		for frame in 240:
			if game.diner.line.is_empty():
				break
			await get_tree().physics_frame
		check(game.diner.line.is_empty(), "Earlier customer leaves the line")
	game.diner.spawn_guest()
	var punch: Node = game.diner.guests.get(punch_number)
	check(punch != null and Session.punch_seen, "Punch appears second to last and marks the save")
	return punch


func test_delivery() -> void:
	start_shift(0)
	check(game.diner.daily_cast.count(CUSTOMER_ART.PUNCH) == 1, "Fresh Level 1 reserves one appearance")
	var regular_menu: Array = game.diner.menu.duplicate()
	regular_menu.erase(Session.BANANA)
	check(regular_menu == Session.current_level().menu, "Regular Level 1 orders remain in order")
	check(game.diner.menu[-2] == Session.BANANA
		and game.diner.daily_cast[game.diner.menu.size() - 2] == CUSTOMER_ART.PUNCH,
		"Punch and the Banana order occupy the second-to-last slot")
	var punch = await reach_punch()
	if punch == null:
		await close_shift()
		return
	game.diner.arrival_in = INF
	await cross_door(true)
	game.chef.position = Vector2(181, 247)
	press_e()
	check(game.banana.visible and Session.hand.is_empty(), "Displayed Banana cannot be picked up before accepting the order")
	await cross_door(false)
	punch.position = game.diner.LINE_HEAD
	game.chef.position = game.diner.LINE_HEAD - Vector2(35, 0)
	press_e()
	var ticket: Dictionary = punch.ticket
	check(ticket.get("dish") == Session.BANANA and ticket.get("job") == null
		and Session.next_to_cook().is_empty(), "Punch uses the order queue without a cooking job")
	if ticket.is_empty():
		await close_shift()
		return
	var card: Control = game.hud.cards[0]
	check(card.get_node("VBox/SummaryRow/DishBox/DishLabel").text == "Banana"
		and card.get_node("VBox/SummaryRow/DishIcon").texture == game.banana.texture,
		"Existing ticket shows the Banana name and icon")
	game.diner.spawn_guest()
	var other = game.diner.guests[game.diner.menu.size()]
	other.speed = 500
	other.position = game.diner.LINE_HEAD
	press_e()
	check(Session.next_to_cook().get("dish") == "Burger", "The Banana leaves regular cooking available")
	punch.speed = 500
	await cross_door(true)
	game.chef.position = Vector2(181, 247)
	press_e()
	press_e()
	check(Session.hand.get("dish") == Session.BANANA and Session.tray.count({}) == 2
		and game.station == null and game.chef.dish_icon.texture == game.banana.texture,
		"Pickup uses a normal tray slot and repeated E cannot duplicate it")
	press_q()
	check(ticket.get("status") == "Waiting" and Session.tray.count({}) == 3,
		"Returning the Banana frees the slot and makes the same order collectible")
	press_e()
	await cross_door(false)
	game.chef.position = other.seat_aisle
	press_e()
	check(Session.hand.get("dish") == Session.BANANA and Session.petot == 0 and not Session.punch_unlocked,
		"Wrong customer leaves the Banana and reward untouched")
	game.chef.position = punch.seat_aisle
	Session.time_left = Session.rush_threshold() - 1.0
	press_e()
	check(ticket.get("status") == "Served" and punch.state == punch.State.EAT and game.station == null,
		"Serving completes directly and begins the usual eating stage")
	check(Session.tray.count({}) == 3 and Session.petot == 26 and Session.total_petot == 26,
		"The first delivery during rush gives exactly 26 Petot")
	check(Session.punch_unlocked and game.hud.notice_label.text.contains("PUNCH!"),
		"The hidden achievement unlocks and shows the HUD notification")
	press_e()
	check(not Session.deliver(ticket) and Session.petot == 26, "The delivery cannot be claimed again")
	await wait(.85)
	check(punch.sprite.animation == &"happy" and punch.state == punch.State.REACT,
		"Punch reaches the aisle and plays his Happy animation")
	await wait(2.8)
	check(not game.diner.guests.has(game.diner.menu.size() - 1), "Punch leaves by the normal departure route")

	Session.punch_seen = false
	Session.punch_unlocked = false
	Session.total_petot = 0
	Session.load_progress()
	check(Session.punch_seen and Session.punch_unlocked and Session.total_petot == 26,
		"Appearance, achievement, and reward are saved before results")
	Session.score = int(Session.current_level().quotas[0])
	Session.record_shift_result()
	check(Session.total_petot == 26 and Session.unlocked_day == 2, "Results bank no extra Banana Petot")
	await close_shift()


func test_absent_after_appearance() -> void:
	for day in Session.LEVELS.size():
		start_shift(day)
		check(not game.diner.daily_cast.has(CUSTOMER_ART.PUNCH)
			and game.diner.menu == Session.current_level().menu and Session.tray.count({}) == 3,
			"Day %d keeps the regular roster and clean tray" % (day + 1))
		await close_shift()


func test_reset_menu() -> void:
	var title := TITLE.instantiate()
	add_child(title)
	await wait(.35)
	check(title.reset_button.position.x > 1500 and title.reset_button.position.y > 900,
		"Reset is at the bottom right of the main menu")
	click(title.reset_button)
	check(title.reset_modal.visible and Session.punch_unlocked, "Reset asks for confirmation before changing progress")
	click(title.reset_cancel)
	check(not title.reset_modal.visible and Session.total_petot == 26, "Cancel preserves progress")
	var music_volume := Session.music_volume
	click(title.reset_button)
	click(title.find_child("ConfirmReset", true, false))
	check(not title.reset_modal.visible and Session.unlocked_day == 1 and Session.current_day == 0
		and Session.level_stars == [0, 0, 0, 0, 0, 0] and Session.total_petot == 0
		and not Session.punch_seen and not Session.punch_unlocked and not Session.tutorial_seen
		and Session.music_volume == music_volume,
		"Confirmed reset clears progression and preserves preferences")
	Session.punch_seen = true
	Session.total_petot = 99
	Session.load_progress()
	check(not Session.punch_seen and Session.total_petot == 0, "Reset is saved")
	title.queue_free()
	await get_tree().process_frame


func test_expiration() -> void:
	start_shift(0)
	await reach_punch()
	game.chef.position = game.diner.line.front().position + Vector2(-35, 0)
	press_e()
	var ticket := Session.current()
	check(Session.punch_seen and ticket.get("dish") == Session.BANANA, "Punch appears again after a full reset")
	await cross_door(true)
	game.chef.position = Vector2(181, 247)
	press_e()
	check(Session.hand.get("dish") == Session.BANANA, "Picked up Banana before expiry")
	ticket.left = 0.01
	await wait(.08)
	press_e()
	check(ticket.status == "Expired" and Session.hand.is_empty() and game.banana.visible
		and Session.petot == 0 and Session.total_petot == 0 and not Session.punch_unlocked,
		"Expiry clears a carried Banana and leaves the display without a reward or duplicate pickup")
	await close_shift()
	Session.punch_seen = false
	Session.load_progress()
	check(Session.punch_seen and not Session.punch_unlocked, "An unsuccessful appearance is still persisted")
	start_shift(0)
	check(game.diner.daily_cast.has(CUSTOMER_ART.PUNCH), "Punch can still spawn on Day 1 when not unlocked")
	await close_shift()


func test_leave_with_banana() -> void:
	check(Session.reset_progress() == OK, "Started another isolated playthrough")
	start_shift(0)
	await reach_punch()
	game.chef.position = game.diner.line.front().position + Vector2(-35, 0)
	press_e()
	await cross_door(true)
	game.chef.position = Vector2(181, 247)
	press_e()
	check(Session.hand.get("dish") == Session.BANANA, "The player can leave the shift while holding the Banana")
	await close_shift()
	start_shift(1)
	check(Session.orders.is_empty() and Session.tray.count({}) == 3 and not game.diner.daily_cast.has(CUSTOMER_ART.PUNCH)
		and Session.total_petot == 0 and not Session.punch_unlocked,
		"Changing levels discards the carried Banana and does not grant any reward")
	await close_shift()


func run() -> void:
	Session.save_path = "user://punch_test_%d.cfg" % OS.get_process_id()
	Session.sound_on = false
	Session.deterministic_menus = true
	check(Session.reset_progress() == OK, "Created isolated test save")
	await test_delivery()
	await test_absent_after_appearance()
	await test_reset_menu()
	await test_expiration()
	await test_leave_with_banana()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Session.save_path))
	print("Punch: %d checks, %d failed" % [checks, failures])
	get_tree().quit(int(failures > 0))
