extends Node

const Job = preload("res://game/model/cooking_job.gd")
const BurgerSolver = preload("res://tests/burger_solver.gd")
const BurgerInput = preload("res://tests/burger_input.gd")
const TraySolver = preload("res://tests/tray_solver.gd")

var game
var checks := 0
var failures := 0
var elapsed := 0.0
var warning_pairs := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	run.call_deferred()


func check(value: bool, description: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(description)


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed > 240.0:
		push_error("Test timed out")
		get_tree().quit(2)


func frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func press_action(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(2)
	var ev_up := InputEventAction.new()
	ev_up.action = action
	ev_up.pressed = false
	Input.parse_input_event(ev_up)
	await frames(2)


func hold_action(action: String, ticks: int) -> void:
	Input.action_press(action)
	await frames(ticks)
	Input.action_release(action)
	await frames(2)


func check_appliance_sizes(station: Control) -> void:
	var window := get_window()
	var original := window.size
	for resolution in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		window.size = resolution
		await frames(3)
		var board: Control = station.board
		var transform := board.get_global_transform_with_canvas()
		var start := transform * Vector2.ZERO
		var end := transform * board.size
		check(window.get_visible_rect().encloses(Rect2(start, end - start))
			and game.kitchen_lighting.get_canvas() != board.get_canvas(),
			"Kitchen board fits at %s and world effects remain behind it" % resolution)
	window.size = original


func check_station_progression() -> void:
	var tray_counts := [5, 5, 4, 4, 3, 3]
	var windows := [1.8, 1.6, 1.5, 1.4, 1.3, 1.2]
	for level in 6:
		var previous := []
		for tray in tray_counts[level]:
			var burger := Job.new(Job.BURGER, 3, 2.5, level, 123 + tray)
			var layout := BurgerSolver.layout(burger)
			var ingredients := []
			for stack in layout:
				ingredients.append_array(stack)
			ingredients.sort()
			var recipe := Array(burger.goal)
			recipe.sort()
			var distance := BurgerSolver.solve(burger).size()
			check(layout.size() == tray_counts[level] and layout != previous
				and recipe.all(func(layer): return recipe.count(layer) <= ingredients.count(layer))
				and ingredients.size() <= 6 and distance > 0,
				"Level %d has a fresh solvable burger with every requested layer" % (level + 1))
			previous = layout
			for move in BurgerSolver.solve(burger, tray):
				check(burger.transfer(move.x, move.y), "Native burger accepts legal solver move")
			check(burger.finished and burger.winning_tray == tray, "Burger can finish on tray %d" % (tray + 1))

		var fryer := Job.new(Job.CHICKEN, 2, 2.5, level, 19)
		var since := 20.0
		fryer.coat()
		fryer.load_basket(since)
		fryer.coat()
		fryer.load_basket(since + 0.5)
		var front: Dictionary = fryer.baskets.front()
		var ready_at: float = since + fryer.fry_seconds
		var burn_at: float = ready_at + windows[level]
		check(fryer.cooking_state(front, ready_at - .001) == "Undercooked"
			and fryer.cooking_state(front, ready_at) == "Golden"
			and fryer.cooking_state(front, burn_at - .001) == "Golden"
			and fryer.cooking_state(front, burn_at) == "Burnt"
			and fryer.cooking_state(front, burn_at + .001) == "Burnt", "Exact fryer thresholds for Level %d" % (level + 1))
		check(fryer.take_golden_cue(ready_at) and not fryer.take_golden_cue(ready_at)
			and fryer.lift(ready_at + .6) == "Golden" and fryer.baskets.front().number == 2
			and not fryer.take_golden_cue(ready_at + .6), "FIFO lift starts the next waiting basket")
		var second_burn_at: float = ready_at + .6 + fryer.fry_seconds + fryer.gold_window + .1
		check(fryer.discard_piece(second_burn_at) and fryer.golden_pieces == 1 and fryer.coat(),
			"Discarding a burnt front piece preserves golden pieces and makes room for a replacement")
		fryer.load_basket(second_burn_at)
		check(fryer.lift(second_burn_at + .01) == "Undercooked" and not fryer.finished
			and fryer.discard_piece(second_burn_at + .01) and fryer.coat(), "Undercooked piece can be discarded and retried")
		fryer.load_basket(second_burn_at + 1.0)
		check(fryer.lift(second_burn_at + 1.0 + fryer.fry_seconds + .01) == "Golden" and fryer.finished
			and fryer.quality and fryer.golden_pieces == 2, "Replacement finishes a good plate")

		var pizza := Job.new(Job.PIZZA, 3, 2.5, level, 12)
		var pizza_seed := 12
		while pizza.recipes.size() < 2:
			pizza_seed += 1
			pizza = Job.new(Job.PIZZA, 3, 2.5, level, pizza_seed)
		for ingredient in pizza.pizza_toppings:
			pizza.toggle_topping(ingredient)
		pizza.bake_front()
		pizza.tick(0.5)
		var queued := pizza.belt.snapshot()
		var current: Dictionary = queued[0]
		pizza.toggle_topping(pizza.pizza_toppings[0])
		var wrong: String = Job.TOPPINGS.filter(func(item): return item not in pizza.pizza_toppings)[0]
		var outcome := pizza.toggle_topping(wrong)
		check(pizza.belt.snapshot() == queued and pizza.oven_left == 2.0 and pizza.baked == 0
			and (outcome == "updated" and current.added.size() == 2 if level < 2
				else outcome == "reset" and current.added.is_empty()), "Pizza mistake respects Level %d and isolates front toppings" % (level + 1))
		var before := pizza.bin_order
		var minimum := 3.0 if level == 4 else 2.5
		check(pizza.advance_bins(minimum - .01, false).is_empty()
			and pizza.advance_bins(2.02, true).is_empty(), "No bin swap before the interval or during a press")
		var pair := pizza.advance_bins(0, false)
		if level < 4:
			check(pair.is_empty(), "Fixed ingredient bins")
		else:
			check(pair.size() == 2 and pair[0] != pair[1] and pizza.commit_bin_swap()
				and pizza.bin_order[pair[0]] == before[pair[1]]
				and pizza.bin_order[pair[1]] == before[pair[0]], "Deferred swap moves two bin identities")


func solve_tray_trail(ticket_id: int) -> void:
	var tray = game.station
	check(is_instance_valid(tray), "Tray Trail opens for ticket #%02d" % ticket_id)
	if not is_instance_valid(tray):
		return
	for cell in TraySolver.solve(tray.puzzle):
		tray._slide(cell)
		await frames(12)
	await frames(82)


func check_native_models() -> void:
	var stack := IngredientStack.new()
	stack.push(3)
	stack.push(1)
	check(stack.top() == 1 and stack.pop() == 1 and stack.pop() == 3 and stack.pop() == -1,
		"Native burger stack is LIFO, including empty pop")
	var queue := KitchenQueue.new()
	queue.enqueue("burger")
	queue.enqueue("chicken")
	queue.enqueue("pizza")
	queue.withdraw("chicken")
	check(queue.dequeue() == "burger" and queue.dequeue() == "pizza",
		"Native FIFO queue retains order after removing an expired entry")
	var path := NativeTrayTrail.new()
	check(path.setup(0) and path.solved_route().is_empty(), "Native route rejects the broken starting chain")
	check(path.connected_cells().has(Vector2(0, 0)), "Connected cells start from the chef tile")
	check(not path.slide(Vector2i(0, 0)) and not path.slide(Vector2i(3, 3)), "Chef and customer are fixed tiles")
	check(not path.slide(path.empty_cell() + Vector2i(1, 1)), "Native board rejects a diagonal slide")
	var solution := TraySolver.solve(path)
	check(solution.size() == 2 and path.slide(solution[0]) and path.solved_route().is_empty(),
		"Partial route cannot deliver")
	path.slide(solution[1])
	for level in [0, 2, 4]:
		for preset in 4:
			check(path.setup(preset, level), "Native preset starts unsolved")
			var moves := TraySolver.solve(path)
			var expected: int = [[2, 3, 2, 3], [3, 4, 5, 4], [4, 5, 6, 6]][level / 2][preset]
			check(moves.size() == expected, "Preset meets its exact shortest slide count")
			for cell in moves:
				check(path.slide(cell), "Native puzzle accepts shortest solution slide")
			var solved := path.solved_route()
			check(solved.size() >= 2 and solved.size() <= 15 and path.connected_cells() == solved,
				"Native next pointers accept solved preset and match connected_cells")
	var route_ids: Array[int] = []
	for cell in path.solved_route():
		for tile in path.tiles():
			if tile.cell == Vector2i(cell):
				check(not route_ids.has(tile.id), "Solved route is cycle-free")
				route_ids.append(tile.id)
				break
	check(route_ids.size() >= 2 and route_ids.front() == 0 and route_ids.back() == 8,
		"Native traversal links chef (0) to customer (8) without cycles")


func check_star_thresholds() -> void:
	for day in Session.LEVELS.size():
		Session.select_day(day)
		for i in 3:
			var quota: int = Session.current_level().quotas[i]
			check(Session.stars_for_points(quota - 1) == i and Session.stars_for_points(quota) == i + 1,
				"Day %d star %d exact score boundary" % [day + 1, i + 1])


func check_early_finish_bonus() -> void:
	Session.select_day(0)
	Session.new_shift()
	check(Session.time_bonus == 0, "new_shift resets time_bonus to 0")

	# 0-serve / expired-all run earns no bonus and no free star
	Session.time_left = 200.0
	check(Session.award_early_finish_bonus(false) == 0 and Session.time_bonus == 0
		and Session.score == 0 and Session.stars_for_points(Session.score) == 0,
		"Expired-all / 0-serve run earns no early finish bonus")

	# Timed-out or zero time_left earns no bonus
	Session.timed_out = true
	Session.time_left = 100.0
	check(Session.award_early_finish_bonus(true) == 0 and Session.time_bonus == 0 and Session.score == 0,
		"Timed-out shift earns no early finish bonus")
	Session.timed_out = false
	Session.time_left = 0.0
	check(Session.award_early_finish_bonus(true) == 0 and Session.time_bonus == 0 and Session.score == 0,
		"Zero time_left earns no early finish bonus")

	# Clean early finish scales by time_left and satisfaction and emits stats_changed
	Session.new_shift()
	var stats_emitted := [0]
	var on_stats := func(): stats_emitted[0] += 1
	Session.stats_changed.connect(on_stats)
	Session.time_left = 100.0
	Session.satisfaction = 50
	var bonus := Session.award_early_finish_bonus(true)
	Session.stats_changed.disconnect(on_stats)
	check(bonus == 150 and Session.time_bonus == 150 and Session.score == 150 and stats_emitted[0] == 1,
		"Early finish bonus scales by time_left and satisfaction and emits stats_changed")
	check(Session.award_early_finish_bonus(true) == 0 and Session.score == 150,
		"Early finish bonus is not awarded twice in one shift")
	Session.new_shift()
	check(Session.time_bonus == 0 and Session.score == 0, "new_shift clears time_bonus and score")


func check_dynamic_menus() -> void:
	var diner_scene := preload("res://game/world/Diner.tscn")
	Session.select_day(1) # Day 2: Pizza Bistro
	var expected: Array = Session.current_level().menu.duplicate()
	var expected_sorted: Array = expected.duplicate()
	expected_sorted.sort()
	Session.deterministic_menus = true
	var fixed := diner_scene.instantiate()
	add_child(fixed)
	fixed.set_process(false)
	check(fixed.menu == expected, "deterministic_menus = true keeps exact level menu order")
	fixed.free()

	Session.deterministic_menus = false
	var unique_orders := {}
	for attempt in 16:
		var inst := diner_scene.instantiate()
		add_child(inst)
		inst.set_process(false)
		var sorted: Array = inst.menu.duplicate()
		sorted.sort()
		check(sorted == expected_sorted, "Dynamic Pizza Bistro menu preserves exact dish counts")
		unique_orders[str(inst.menu)] = true
		inst.free()
	check(unique_orders.size() > 1, "Dynamic menus shuffle into varied sequences across shifts")
	Session.deterministic_menus = true
	Session.select_day(0)


func click_tile(tray: Control, cell: Vector2i) -> void:
	var point: Vector2 = tray.board.get_global_transform_with_canvas() * (Vector2(cell) * 128 + Vector2(64, 64))
	click_at(point)


func click_at(point: Vector2) -> void:
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = point
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		get_viewport().push_input(click, true)


func tap_at(point: Vector2) -> void:
	for pressed in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.position = point
		touch.pressed = pressed
		get_viewport().push_input(touch, true)


func run() -> void:
	var tree := get_tree()
	tree.current_scene = null

	# Reset persisted state for deterministic run
	Session.unlocked_day = 1
	Session.level_stars = [0, 0, 0, 0, 0, 0]
	Session.total_petot = 0
	Session.tutorial_seen = false
	Session.first_delivery_done = false
	Session.seen_tips = {}
	Session.always_open_tray_trail = true
	Session.deterministic_menus = true
	Session.punch_seen = true
	check_native_models()
	check_station_progression()
	check_star_thresholds()
	check_early_finish_bonus()
	check_dynamic_menus()
	Session.select_day(0)
	Session.final_seconds_beat.connect(func(_phase): warning_pairs += 1)

	# 1. The opening preloads the menu. One press skips, a fresh press confirms.
	var previous_screen_shake := Session.screen_shake
	Session.screen_shake = false
	tree.change_scene_to_file("res://game/ui/SplashScreen.tscn")
	await tree.scene_changed
	await frames(8)
	check(tree.current_scene.scene_file_path == "res://game/ui/SplashScreen.tscn", "SplashScreen loads")
	var splash = tree.current_scene
	check(splash.state == splash.State.INTRO, "Opening plays with screen shake disabled")
	Session.screen_shake = previous_screen_shake
	var skip := InputEventJoypadButton.new()
	skip.button_index = JOY_BUTTON_A
	skip.pressed = true
	Input.parse_input_event(skip)
	await frames(2)
	check(splash.state == splash.State.IDLE, "Gamepad skips the opening")
	skip = skip.duplicate()
	skip.pressed = false
	Input.parse_input_event(skip)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	Input.parse_input_event(click)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	Input.parse_input_event(release)
	await frames(18)
	check(splash.state == splash.State.IDLE, "Duplicate press after skip is ignored")
	Input.parse_input_event(click)
	Input.parse_input_event(release)
	await frames(2)
	check(splash.state == splash.State.INPUT_CONFIRMED, "Fresh mouse press starts the confirmation")
	Input.parse_input_event(click)
	Input.parse_input_event(release)
	await tree.scene_changed
	await frames(32)
	var title = tree.current_scene
	check(title != null and title.scene_file_path == "res://game/ui/Title.tscn", "Opening reveals Title once")
	check(title.buttons.size() == 6 and title.buttons.slice(1, 3) == [title.wardrobe_button, title.pot_button], "Collection screens follow Play")

	# 2. Menu navigation: Settings -> Main Menu, Credits -> Main Menu, Level Select -> Day 1
	title.settings_button.pressed.emit()
	await tree.scene_changed
	await frames(14)
	check(tree.current_scene.scene_file_path == "res://game/ui/SettingsScreen.tscn", "SETTINGS opens SettingsScreen")
	await press_action("ui_cancel")
	await tree.scene_changed
	await frames(14)
	check(tree.current_scene.scene_file_path == "res://game/ui/Title.tscn", "Settings Esc returns to Main Menu")

	tree.current_scene.credits_button.pressed.emit()
	await tree.scene_changed
	await frames(14)
	check(tree.current_scene.scene_file_path == "res://game/ui/CreditsScreen.tscn", "CREDITS opens CreditsScreen")
	await press_action("ui_cancel")
	await tree.scene_changed
	await frames(14)
	check(tree.current_scene.scene_file_path == "res://game/ui/Title.tscn", "Credits Esc returns to Main Menu")

	tree.current_scene.play_button.pressed.emit()
	await tree.scene_changed
	await frames(14)
	var ls = tree.current_scene
	check(ls.scene_file_path == "res://game/ui/LevelSelect.tscn", "PLAY opens LevelSelect")
	check(not ls.day_buttons[0].disabled and ls.day_buttons[1].disabled, "Day 1 unlocked and Day 2 locked initially")
	ls.day_buttons[0].pressed.emit()
	await tree.scene_changed
	game = tree.current_scene
	game.diner.arrival_in = 999.0
	await frames(26) # Wait for intro fade + TutorialOverlay

	# 3. Tutorial auto-opens on Day 1 and resumes cleanly
	var tut = game.hud.tutorial_overlay
	check(tut.STEPS.size() == 1, "Day 1 TutorialOverlay is a streamlined single card")
	check(tut.visible and tree.paused, "TutorialOverlay opens on first Day 1 shift")
	tut.skip_button.pressed.emit()
	await frames(4)
	check(not tut.visible and not tree.paused and Session.tutorial_seen, "Tutorial dismissal resumes shift")

	# 4. Pause flow
	await press_action("pause")
	await frames(6)
	check(tree.paused and game.hud.is_paused(), "Esc pauses shift and opens PauseMenu")
	await press_action("pause")
	await frames(4)
	check(not tree.paused and not game.hud.is_paused(), "Esc resumes shift from PauseMenu")

	# 5. Diner: spawn 3 customers, take all 3 FIFO orders behind cashier counter
	game.diner.spawn_guest("Burger")
	await frames(75)
	game.diner.spawn_guest("Fried Chicken")
	await frames(75)
	game.diner.spawn_guest("Pizza")
	await frames(120)
	check(game.diner.line.size() == 3, "Three customers queued in Diner")
	check(is_equal_approx(game.diner.LINE_HEAD.x, game.diner.get_node("Solids/RegisterBody").position.x),
		"The head of the customer line is centered on the register")
	for food in [Job.BURGER, Job.CHICKEN, Job.PIZZA]:
		game.chef.position = game.diner.line.front().position + Vector2(-35, 0)
		await press_action("interact")
		check(Session.orders.snapshot().back().dish == food, "Cashier takes %s order into FIFO queue" % food)
	check(Session.orders.size() == 3 and game.hud.cards.size() == 3, "Three live FIFO order tickets on HUD")
	var hud_theme: Theme = preload("res://game/ui/diner_hud_theme.tres")
	check(hud_theme.get_font("font", "HudNumberLabel") == DinerUI.NUMERAL_FONT
		and hud_theme.get_font("font", "TicketMetaLabel") == DinerUI.NUMERAL_FONT
		and hud_theme.get_font("font", "PromptLabel").resource_path.ends_with("PixelifySans-Bold.ttf"),
		"HUD numbers and ticket meta use crisp tabular numerals while prompts keep PixelifySans")
	var expected_accents := [Color("#3d8f85"), Color("#e09f3e"), Color("#d95d39")]
	for i in 3:
		var t: Dictionary = Session.orders.snapshot()[i]
		var card: PanelContainer = game.hud.cards[i]
		var chip_style: StyleBoxFlat = card.get_node("%TicketChip").get_theme_stylebox("panel")
		var guest_node: Node = game.diner.guests[t.customer]
		check(chip_style.bg_color == expected_accents[i] and DinerUI.order_accent(guest_node.slot) == expected_accents[i],
			"Ticket #%02d chip and seated customer #%02d share deterministic 3-color badge" % [t.id, t.customer])
		check(card.get_meta("ticket_id") == t.id and (i == 0
			or card.position.y >= game.hud.cards[i - 1].position.y + game.hud.cards[i - 1].size.y),
			"Ticket #%02d appears in its vertical FIFO slot" % t.id)
		var portrait := card.get_node("%CustomerIcon") as TextureRect
		var idle: AtlasTexture = guest_node.sprite.sprite_frames.get_frame_texture(&"idle", 0)
		check(portrait.texture.get_height() < idle.get_height()
			and portrait.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST,
			"Ticket #%02d shows a nearest-filtered head crop" % t.id)

	# 6. Diner -> Kitchen transition
	game.chef.position = Vector2(674, 488)
	await hold_action("move_down", 30)
	await frames(30)
	check(game.in_kitchen, "Chef enters Kitchen through glowing doorway")
	var appliances = game.kitchen_lighting
	check(appliances.pan_motion > 0.0 and not appliances.grill_busy and appliances.active_well == -1
		and not appliances.oven_baking and appliances.appliance_audio.all(func(player): return not player.playing),
		"Idle kitchen animates the door draft with the appliance loops quiet")

	# 7. Burger Station (C++ LIFO stack)
	game.chef.position = Vector2(308, 200)
	await frames(4)
	await press_action("interact")
	await frames(6)
	check(is_instance_valid(game.station), "Burger station opens at grill")
	check(Session.has_seen_tip("station_burger") and game.hud.tip_banner.visible
		and game.hud.tip_label.text == "Stack smaller layers onto wider ones — leave spare ingredients off your finished tray"
		and not game.hud.show_tip_once("station_burger", "duplicate"),
		"First Burger station open shows one-time contextual tip")
	check(appliances.grill_busy and appliances.appliance_audio[0].playing,
		"Grill starts its world sizzle on the burger ticket")
	await check_appliance_sizes(game.station)
	check(game.rush_overlay.show_station_stats and game.rush_overlay.overlay.visible
		and game.rush_overlay.station_stats.visible and not game.rush_overlay.message.visible
		and not game.rush_overlay.warning_tint.visible
		and not game.rush_overlay.station_score.text.contains("2×"),
		"Station status strip stays visible before Halfway Rush without warning tint or 2x")
	check(game.rush_overlay.ticket_bars.filter(func(b): return b.root.visible).size() == 3
		and not game.rush_overlay.critical_badge.visible and not game.rush_overlay.spill_badge.visible,
		"Station strip shows active ticket mini-bars cleanly")
	var third_ticket: Dictionary = Session.orders.snapshot()[2]
	var saved_left: float = third_ticket.left
	third_ticket.left = Session.patience_seconds * 0.2
	game.cleaning.tree = NativeCleaningTree.new()
	await frames(2)
	check(game.rush_overlay.critical_badge.visible and game.rush_overlay.spill_badge.visible
		and not game.rush_overlay.warning_tint.visible,
		"Station strip shows ! CRITICAL and spill indicator without affecting warning_tint")
	var critical_card: PanelContainer = game.hud.cards[2]
	check(critical_card.get_node("%UrgencyLabel").text == "CRITICAL"
		and critical_card.get_node("%PatienceFill").anchor_right <= 0.25,
		"Queue patience bar and label reflect a critical ticket")
	third_ticket.left = saved_left
	game.cleaning.tree = null
	await frames(2)
	check(not game.rush_overlay.critical_badge.visible and not game.rush_overlay.spill_badge.visible,
		"Station strip clears ! CRITICAL and spill indicator when resolved")
	var puzzle = game.station.job
	var moves := BurgerSolver.solve(puzzle, 4)
	for move in moves:
		BurgerInput.transfer(game.station, move.x, move.y)
		await frames(17)
	await frames(76)
	check(Session.hand.get("dish") == "Burger" and Session.hand.get("quality", false), "Solved Burger tower goes to hand")
	var tray_badge: Panel = game.hud.tray_belt._ticket_chips[0]
	var tray_badge_sb: StyleBoxFlat = tray_badge.get_theme_stylebox("panel")
	check(tray_badge.visible and tray_badge_sb.bg_color == expected_accents[0].lerp(DinerUI.CREAM, 0.35),
		"The tray ticket chip uses the matching order accent")

	# Kitchen -> Diner & deliver Burger
	game.chef.position = Vector2(495, 480)
	await hold_action("move_down", 30)
	await frames(30)
	check(not game.in_kitchen, "Chef returns to Diner")
	check(appliances.appliance_audio.all(func(player): return not player.playing),
		"Leaving kitchen stops all world appliance loops")
	var front_order := Session.current()
	var guest1 = game.diner.guests[front_order.customer]
	game.chef.position = guest1.wait_point + Vector2(-40, 0)
	await frames(4)
	await press_action("interact")
	var first_tray: Control = game.station
	check(first_tray != null, "Tray opens before cancel")
	await press_action("ui_cancel")
	check(game.station == null and Session.hand.get("order") == front_order.id, "Cancel keeps the correct plate")
	await press_action("interact")
	check(game.station != null and game.station != first_tray, "E reopens Tray Trail for the same ticket")
	Session.time_left = Session.rush_threshold() + 1.0
	Session.set_process(false)
	await solve_tray_trail(front_order.id)
	check(game.diner.correct == 1 and Session.score >= 250 and Session.petot >= 5, "Serving Burger increments correct, score, and Petot")
	check(Session.score == Session.score_happy + Session.speed_tip_bonus, "Handoff just before halfway scores once at the normal rate")
	Session.time_left = Session.rush_threshold() + 20.0
	Session.set_process(true)
	check(Session.current().dish == "Fried Chicken", "FIFO queue advances to Fried Chicken")
	check(game.hud.cards.size() == 2 and game.hud.cards[0].get_meta("ticket_id") == Session.current().id,
		"Serving the front ticket promotes the following card")

	# 8. Fried Chicken Station (C++ FIFO fryer)
	game.chef.position = Vector2(674, 488)
	await hold_action("move_down", 30)
	await frames(30)
	game.chef.position = Vector2(752, 200)
	await frames(4)
	await press_action("interact")
	await frames(6)
	var fryer = game.station
	check(is_instance_valid(fryer), "Fryer station opens")
	check(Session.has_seen_tip("station_fryer") and game.hud.tip_banner.visible
		and game.hud.tip_label.text == "Coat & Load baskets in order, then Lift Front when the cursor enters GOLD",
		"First Fryer open shows one-time contextual tip")
	var fryer_board := fryer.board as Control
	var fryer_board_items := fryer_board.get_child_count()
	for i in fryer.job.batch_count:
		fryer.coat_button.pressed.emit()
		fryer.load_button.pressed.emit()
		await frames(2)
	for i in fryer.job.batch_count:
		var active: Dictionary = fryer.job.baskets.front()
		check(appliances.active_well == int(active.piece) % 2 and appliances.appliance_audio[2].playing,
			"The front fryer basket uses its own active well and room audio")
		check(appliances.active_basket == int(active.number) and appliances.fryer_start.bus == &"Effects",
			"The fryer onset follows the active basket and uses Effects volume")
		while fryer.job.cooking_state(active, Session.clock) == "Undercooked":
			await frames(1)
		fryer.lift_button.pressed.emit()
		await frames(1)
	await frames(12)
	check(game.station == fryer and game.chef.plate.visible and not game.chef.plate_settle_pending
		and game.chef.plate.get_canvas() != fryer_board.get_canvas()
		and fryer_board.get_child_count() == fryer_board_items,
		"Chicken settles in the world behind the fryer panel")
	await frames(70)
	check(Session.hand.get("dish") == "Fried Chicken" and Session.hand.get("quality", false), "Golden Fried Chicken plated")

	# Deliver Fried Chicken
	game.chef.position = Vector2(495, 480)
	await hold_action("move_down", 30)
	await frames(30)
	front_order = Session.current()
	var guest2 = game.diner.guests[front_order.customer]
	game.chef.position = guest2.wait_point + Vector2(-40, 0)
	await frames(4)
	await press_action("interact")
	var score_before := Session.score
	var petot_before := Session.petot
	Session.time_left = Session.rush_threshold()
	Session._process(0.0)
	Session.set_process(false)
	await solve_tray_trail(front_order.id)
	check(game.diner.correct == 2 and Session.combo_bonus >= 25, "Consecutive happy serve awards Combo Bonus")
	check(Session.score - score_before == 2 * (Session.score_happy + Session.speed_tip_bonus + Session.combo_step_bonus)
		and Session.petot - petot_before == Session.petot_happy + 2 and Audio.music_key == "Hyperfun.mp3",
		"At halfway the full award doubles once, Petot does not, and Hyperfun starts")
	Session.time_left = Session.rush_threshold() + 20.0
	Session.set_process(true)
	check(Session.current().dish == "Pizza", "FIFO queue advances to Pizza")

	# 9. Pizza Station (C++ FIFO belt + oven)
	game.chef.position = Vector2(674, 488)
	await hold_action("move_down", 30)
	await frames(30)
	game.chef.position = Vector2(525, 200)
	await frames(4)
	await press_action("interact")
	await frames(6)
	var oven = game.station
	check(is_instance_valid(oven), "Pizza station opens")
	check(Session.has_seen_tip("station_pizza") and game.hud.tip_banner.visible
		and game.hud.tip_label.text == "Toggle toppings to match the front dough, then Bake while prepping the next",
		"First Pizza open shows one-time contextual tip")
	var pizza_board := oven.board as Control
	var pizza_board_items := pizza_board.get_child_count()
	for _p in oven.job.recipes.size():
		for topping in oven.job.pizza_toppings:
			oven.toggle(topping)
		oven.bake()
		check(appliances.oven_start.playing and appliances.oven_start.bus == &"Effects",
			"The oven door cue starts on Bake through the Effects bus")
		await frames(2)
		check(appliances.oven_baking and appliances.oven_flare > 0.0 and appliances.appliance_audio[1].playing,
			"Each pizza bake flares the world oven and starts its loop")
		check(appliances.appliance_audio[1].volume_db > 5.0, "The oven crackle swells at the start of baking")
		await frames(158)
	check(game.station == oven and game.chef.plate.visible and not game.chef.plate_settle_pending
		and game.chef.plate.get_canvas() != pizza_board.get_canvas()
		and pizza_board.get_child_count() == pizza_board_items,
		"Pizza settles in the world behind the open tab without adding an overlay to the board")
	oven.close_button.pressed.emit()
	await frames(80)
	check(Session.hand.get("dish") == "Pizza" and Session.hand.get("quality", false), "Baked Pizza plated")

	# Cross the final warning during Tray Trail, then retry into a clean shift.
	game.chef.position = Vector2(495, 480)
	await hold_action("move_down", 30)
	await frames(30)
	front_order = Session.current()
	var guest3 = game.diner.guests[front_order.customer]
	game.chef.position = guest3.seat_aisle
	await press_action("interact")
	var final_tray: Control = game.station
	check(final_tray != null, "Pizza opens a third Tray Trail")
	for seconds in [18.0, 11.0]:
		Session.time_left = seconds
		await frames(2)
		check(not game.rush_overlay.warning_tint.visible and warning_pairs == 0, "No warning at %s seconds" % seconds)
	Session.time_left = 10.01
	await frames(3)
	check(game.rush_overlay.warning_tint.visible and warning_pairs == 1, "First pair and full tint start at ten seconds inside Tray Trail")
	await press_action("pause_shift")
	var frozen := Session.time_left
	var frozen_color: Color = game.rush_overlay.warning_tint.color
	await frames(9)
	check(tree.paused and Session.time_left == frozen and game.rush_overlay.warning_tint.color == frozen_color,
		"Pause freezes the countdown and the pulse in Tray Trail")
	await press_action("pause_shift")
	check(not tree.paused and game.station == final_tray, "Resume preserves the open puzzle")
	Session.time_left = 8.01
	await frames(3)
	check(warning_pairs == 2, "One pair per two-second interval")
	if final_tray:
		var prior_empty: Vector2i = final_tray.puzzle.empty_cell()
		click_tile(final_tray, TraySolver.solve(final_tray.puzzle)[0])
		await frames(12)
		check(final_tray.puzzle.empty_cell() != prior_empty, "Puzzle mouse input passes through the full-viewport tint")

	Session.score = Session.current_level().quotas[2]
	Session.time_left = 0.001
	await frames(8)
	check(Session.unlocked_day == 2 and Session.level_stars[0] == 3, "Timeout still unlocks Day 2 and records three stars")
	check(game.station == null and not game.rush_overlay.warning_tint.visible and not Audio.countdown_warning.playing,
		"At zero, the puzzle, tint and sound stop")
	var results = game.hud.hud_root.get_child(-1)
	results.level_select_button.pressed.emit()
	await tree.scene_changed
	game = tree.current_scene
	await frames(10)
	check(Session.running and not Session.rush_started and not game.hud._rush_badge.visible
		and not game.rush_overlay.warning_tint.visible and Audio.music_key == "cozy_diner.wav",
		"Replay clears rush effects and restores normal music")
	Session.time_left = 10.01
	await frames(3)
	check(not game.in_kitchen and game.station == null and warning_pairs == 3
		and game.rush_overlay.warning_tint.visible, "The reset warning triggers in the diner on the next shift")

	Session.time_left = Session.rush_threshold() + 20.0
	await frames(255)
	game.chef.position = game.diner.line.front().position + Vector2(-35, 0)
	await press_action("interact")
	var expiring := Session.current()
	check(not expiring.is_empty(), "Retry accepts a customer for the expiration test")
	if not expiring.is_empty():
		await frames(240)
		Session._plate_ticket(expiring, true)
		game.chef.position = game.diner.guests[expiring.customer].seat_aisle
		await press_action("interact")
		check(game.station != null, "Expiring ticket opens Tray Trail")
		expiring.left = 0.01
		await frames(10)
		check(expiring.status == "Expired" and game.station == null and Session.hand.is_empty()
			and Session.score == 0 and game.chef.controls_enabled, "An expired Tray Trail closes without a handoff")
		check(game.hud.cards.is_empty() and game.hud.empty_queue_card.visible,
			"Expiring the final ticket restores the empty queue card")

	# Smart tray pacing triggers on first delivery, rush, >=2 plates, or active spills, and skips clean single-plate outside rush.
	Session.always_open_tray_trail = false
	Session.first_delivery_done = false
	Session.time_left = Session.rush_threshold() + 20.0
	Session.tray = [{"order": 1}, {}, {}]
	game.cleaning.tree = null
	check(game._should_open_tray_trail(), "Smart pacing opens Tray Trail on first-ever delivery")
	Session.first_delivery_done = true
	check(not game._should_open_tray_trail(), "Smart pacing skips Tray Trail on clean single-plate delivery outside rush")
	Session.tray = [{"order": 1}, {"order": 2}, {}]
	check(game._should_open_tray_trail(), "Smart pacing opens Tray Trail when carrying 2+ plates")
	Session.tray = [{"order": 1}, {}, {}]
	Session.time_left = Session.rush_threshold()
	check(game._should_open_tray_trail(), "Smart pacing opens Tray Trail during Halfway Rush")
	Session.time_left = Session.rush_threshold() + 20.0
	game.cleaning.tree = NativeCleaningTree.new()
	check(game._should_open_tray_trail(), "Smart pacing opens Tray Trail when diner spills are active")
	game.cleaning.tree = null
	Session.tray = [{}, {}, {}]

	# Contextual spill & Day 3/5 Pizza rule tips + seen_tips persistence and reset_progress clearing.
	game.cleaning.spill_spawned.emit()
	check(Session.has_seen_tip("diner_spill") and game.hud.tip_banner.visible
		and game.hud.tip_label.text == "Tap Slot [1] or press [Q] to scan! Clean outer leaf spills before the source",
		"First diner spill spawn shows one-time contextual tip")
	var saved_day := Session.current_day
	Session.current_day = 2
	game._show_station_tip("Pizza")
	check(Session.has_seen_tip("pizza_day3_reset")
		and game.hud.tip_label.text == "New Rule: Wrong toppings reset the current dough!",
		"Day 3 first Pizza open shows wrong-topping reset rule tip")
	Session.current_day = 4
	game._show_station_tip("Pizza")
	check(Session.has_seen_tip("pizza_day5_swap")
		and game.hud.tip_label.text == "New Rule: Highlighted topping bins swap positions!",
		"Day 5 first Pizza open shows swapping-bins rule tip")
	Session.current_day = saved_day
	Session.seen_tips = {}
	Session.load_progress()
	check(Session.has_seen_tip("station_burger") and Session.has_seen_tip("station_fryer")
		and Session.has_seen_tip("station_pizza") and Session.has_seen_tip("diner_spill")
		and Session.has_seen_tip("pizza_day3_reset") and Session.has_seen_tip("pizza_day5_swap"),
		"seen_tips persists in save_data.cfg across load_progress")
	Session.reset_progress()
	check(Session.seen_tips.is_empty(), "reset_progress clears seen_tips")

	# The cashier bell rings through the HUD while the counter prop stays decorative.
	Session.new_shift()
	Session.sound_on = true
	game.diner.arrival_in = 999.0
	game.cleaning.event_in = 999.0
	game.diner.line = KitchenQueue.new()
	for guest in game.diner.guests.values():
		guest.free()
	game.diner.guests.clear()
	game.diner.slots = [-1, -1, -1]
	game.diner.next_guest = 1
	var cashier_pos: Vector2 = game.diner.get_node("Register").position
	var bell: Button = game.hud.tray_belt.bell_button
	var bell_point := bell.get_global_transform_with_canvas() * (bell.size / 2.0)
	check(is_instance_valid(game.diner.service_bell) and game.diner.service_bell.position == game.diner.BELL_POSITION,
		"The decorative bell remains on the counter beside the register")
	game.chef.position = Vector2(300, 360)
	await frames(2)
	check(bell.disabled, "The HUD bell is disabled away from the register")
	game.chef.position = cashier_pos
	await frames(2)
	check(not bell.disabled and game.diner.prompt_at(cashier_pos).is_empty(),
		"The HUD bell becomes available without a world interaction prompt")
	click_at(game.diner.service_bell.get_global_transform_with_canvas() * Vector2.ZERO)
	await press_action("interact")
	check(game.diner.next_guest == 1 and Session.score == 0,
		"Clicking the counter prop or using the normal interact action cannot summon a guest")
	click_at(bell_point)
	await frames(2)
	check(game.diner.line.size() == 1 and game.diner.next_guest == 2 and Session.score == 15
		and Audio.stream != null and Audio.stream.resource_path.ends_with("entry_chime.wav")
		and Audio.pitch_scale > 1.0,
		"Ringing the bell summons the next guest, awards 15 points, and plays the crisp chime")
	check(bell.disabled,
		"Doorway spacing blocks ringing the bell again while a guest is still in the entrance")
	# Move the summoned guest to the head of the line: taking their order must take priority over ringing the bell.
	var summoned: Node2D = game.diner.line.front()
	summoned.position = game.diner.LINE_HEAD
	summoned.queue_at(game.diner.LINE_HEAD)
	await frames(2)
	check(bell.disabled and summoned.order_prompt.visible,
		"A ready front customer disables the HUD bell until their order is taken")
	var score_before_order := Session.score
	if game.touch_controls:
		var use: Button = game.hud.tray_belt._use_button
		tap_at(use.get_global_transform_with_canvas() * (use.size / 2.0))
		await frames(2)
	else:
		await press_action("interact")
	check(Session.orders.size() == 1 and game.diner.next_guest == 2 and Session.score == score_before_order,
		"Interacting with a ready front customer takes their order instead of ringing the bell")
	tap_at(bell_point)
	await frames(2)
	check(game.diner.next_guest == 3 and Session.score == score_before_order + 15,
		"Tapping the HUD bell summons one guest and awards the bell bonus once")
	# Fill the waiting line to MAX_WAITING_GUESTS -> bell disabled.
	var next: Node2D = game.diner.line.front()
	next.position = game.diner.LINE_HEAD
	next.queue_at(game.diner.LINE_HEAD)
	for i in range(1, game.diner.MAX_WAITING_GUESTS):
		game.diner.spawn_guest()
		var qg: Node2D = game.diner.line.snapshot().back()
		qg.position = game.diner.LINE_HEAD - game.diner.LINE_STEP * i
		qg.queue_at(qg.position)
	await frames(2)
	check(game.diner.line.size() == game.diner.MAX_WAITING_GUESTS and bell.disabled,
		"Full waiting line disables the Reception Bell")
	# Exhaust menu -> bell disabled even with an empty line.
	game.diner.line = KitchenQueue.new()
	game.diner.next_guest = game.diner.menu.size() + 1
	await frames(2)
	check(bell.disabled, "Exhausted daily menu disables the HUD bell")

	# Clean up test save file
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Session.SAVE_PATH))

	print("Shift integration: %d checks, %d failed" % [checks, failures])
	set_process(false)
	Audio.stop()
	tree.quit(1 if failures > 0 else 0)
