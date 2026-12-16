extends Node

const SHIFT = preload("res://game/world/Shift.tscn")
const JOB = preload("res://game/model/cooking_job.gd")
const SOLVER = preload("res://tests/burger_solver.gd")
var failures := 0


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _ready() -> void:
	run.call_deferred()


func run() -> void:
	test_tree([-1, 0, 0], [1, 2, 0])
	test_tree([-1, 0, 0, 1, 1, 2], [3, 4, 1, 5, 2, 0])
	test_recipes()
	await test_shift()
	await test_stations()
	print("Cleaning and recipe tests: %d failures" % failures)
	get_tree().quit(0 if failures == 0 else 1)


func test_tree(parents: Array, cleanup: Array) -> void:
	var tree := NativeCleaningTree.new()
	for parent in parents:
		check(tree.add_spot(parent), "Each parent precedes its children")
	check(not tree.clean(0), "The root starts blocked")
	if parents.size() == 6:
		check(tree.depth(3) == tree.depth(5) and not tree.clean(1),
			"Same-depth leaves share their depth and block their own parents")
	for id in cleanup:
		check(tree.clean(id) and not tree.is_dirty(id) and not tree.clean(id),
			"Clean node %d once in branch order" % id)
		check(tree.complete() == (id == 0), "Only the root finishes the tree")


func test_recipes() -> void:
	var burgers := {}
	var lengths := {}
	var targets := {}
	for day in 6:
		for seed_value in 20:
			var burger := JOB.new(JOB.BURGER, 2, 1.0, day, seed_value)
			burgers[str(burger.goal)] = true
			for move in SOLVER.solve(burger):
				check(burger.transfer(move.x, move.y), "Native stack accepts a solver move")
			check(burger.finished, "Generated burger is solvable")
			var pizza := JOB.new(JOB.PIZZA, 2, 1.0, day, seed_value)
			var signatures := {}
			lengths[pizza.recipes.size()] = true
			for recipe in pizza.recipes:
				check(recipe.size() >= 2 and recipe.size() <= (3 if day < 2 else 4),
					"Each segment requests a multi-ingredient recipe")
				signatures[JOB.topping_summary(recipe)] = true
			check(signatures.size() == pizza.recipes.size(), "Pizza segments have distinct saved targets")
			for topping in pizza.pizza_toppings:
				pizza.toggle_topping(topping)
				if pizza.belt.front().added.size() < pizza.pizza_toppings.size():
					check(not pizza.bake_front(), "Cannot bake with a missing portion")
			check(pizza.bake_front(), "Accepts the full pizza recipe")
			var chicken := JOB.new(JOB.CHICKEN, 2, 1.0, day, seed_value)
			targets[chicken.fry_seconds] = true
			chicken.coat()
			chicken.load_basket(0.0)
			check(chicken.fry_seconds + chicken.gold_window < 10.0
				and chicken.lift(chicken.fry_seconds + 0.1) == "Golden",
				"Generated gold window fits the meter and is playable")
	check(burgers.has(str([5, 1, 0])) and burgers.has(str([5, 4, 4, 0])),
		"Generated lettuce-only and double-patty burgers")
	check(lengths.size() == 2 and lengths.has(2) and lengths.has(3) and targets.has(1.7) and targets.has(7.3),
		"Generated both pizza lengths and both ends of the chicken meter")


func test_shift() -> void:
	Session.tutorial_seen = true
	Session.punch_seen = true
	var shift = SHIFT.instantiate()
	add_child(shift)
	shift.set_process(false)
	shift.diner.arrival_in = INF
	await get_tree().physics_frame
	check(shift.cleaning.z_index < shift.chef.z_index, "Spills and scan graphics draw below the chef")
	check(shift.chef.test_move(Transform2D(0.0, Vector2(295, 265)), Vector2(0, -80)),
		"The second booth from the left blocks the chef at its front edge")
	for i in shift.diner.table_lips.size():
		var lip: Sprite2D = shift.diner.table_lips[i]
		var front := shift.diner.get_node("Solids").get_node(String(shift.diner.TABLE_LIPS[i].solid)) as CollisionShape2D
		var front_y := front.position.y + (front.shape as RectangleShape2D).size.y / 2.0
		check(lip.z_index == shift.chef.z_index and is_equal_approx(lip.position.y, front_y),
			"Table edges depth-sort at their booth's front edge")
	await test_dirt_routes(shift)
	shift.diner.spawn_guest()
	var waiting_guest: Node2D = shift.diner.line.front()
	for frame in 240:
		if waiting_guest.position.distance_to(shift.diner.LINE_HEAD) < 4.0:
			break
		await get_tree().physics_frame
	waiting_guest.line_patience = 0.001
	for frame in 240:
		if shift.diner.line.is_empty():
			break
		await get_tree().physics_frame
	check(shift.diner.line.is_empty() and Session.satisfaction == 100,
		"A guest leaving the register does not affect satisfaction")
	shift.cleaning.tick(90.0)
	check(shift.cleaning.tree == null, "Cleaning waits for the first order")
	shift._unhandled_input(key(KEY_Q))
	check(shift.cleaning.message == "No dirt detected", "Scanner reports an empty diner")
	shift.cleaning.tick(5.0)
	shift.diner.spawn_guest()
	shift.diner.line.front().position = shift.diner.LINE_HEAD
	shift.chef.position = shift.diner.LINE_HEAD
	shift._interact()
	check(Session.orders.size() == 1, "Can take the first order at the register")
	shift.cleaning.event_in = 0.01
	get_tree().paused = true
	shift._process(1.0)
	get_tree().paused = false
	check(shift.cleaning.tree == null, "Pause prevents the pending event from starting")
	shift.cleaning.tick(0.02)
	check(shift.cleaning.spots.size() == 3, "First easy event has three spots")
	shift.diner.spawn_guest()
	shift.diner.line.front().position = shift.diner.LINE_HEAD
	shift._interact()
	check(Session.orders.size() == 2, "The register still accepts orders during a cleaning event")
	shift._unhandled_input(key(KEY_1))
	shift._unhandled_input(key(KEY_Q))
	check(is_equal_approx(shift.cleaning.scan_left, 3.0), "Q activates scanner for three seconds")
	shift.cleaning.tick(3.0)
	shift._unhandled_input(key(KEY_Q))
	check(shift.cleaning.scan_left == 0.0 and is_equal_approx(Session.scanner_cooldown, 2.0),
		"Highlights fade before the scanner is ready again")
	shift.cleaning.tick(2.0)
	shift._unhandled_input(key(KEY_Q))
	check(shift.cleaning.scan_left == 3.0 and Session.scanner_cooldown == 5.0,
		"Scanner can activate again after five seconds")
	shift.cleaning.tick(7.9)
	check(Session.satisfaction == 100, "No dirt penalty before the first full interval after grace")
	shift.cleaning.tick(0.11)
	check(Session.satisfaction == 99, "One percentage point drained for the whole mess")
	var remaining: float = shift.cleaning.until_drain
	get_tree().paused = true
	shift._process(20.0)
	get_tree().paused = false
	check(shift.cleaning.until_drain == remaining, "Pause freezes the current mess timer")
	Session.satisfaction = 100
	var start_score := Session.score
	shift.chef.position = shift.cleaning.spots[0][1]
	shift._interact()
	check(shift.cleaning.tree.is_dirty(0) and Session.score == start_score,
		"Blocked cleaning leaves the root and score intact")
	for index in [1, 2, 0]:
		shift.chef.position = shift.cleaning.spots[index][1]
		shift._interact()
	check(shift.cleaning.tree == null and Session.score == start_score + 150,
		"Three clean spots award 150 points at full satisfaction")
	shift.cleaning.tick(15.0)
	check(Session.satisfaction == 100 and Session.score == start_score + 150,
		"The completed mess stops draining and cannot award twice")
	shift.cleaning.event_in = 0.0
	shift.cleaning.tick(0.0)
	Session.satisfaction = 80
	Session.time_left = Session.rush_threshold() - 1.0
	var rush_start := Session.score
	for index in [1, 2, 0]:
		shift.chef.position = shift.cleaning.spots[index][1]
		shift._interact()
	check(Session.score == rush_start + 240 and Session.satisfaction == 80,
		"Rush scales cleanup points without refilling satisfaction")
	Session.select_day(5)
	seed(1720)
	var counts := {}
	var placements := {}
	for attempt in 32:
		shift.cleaning._start_event()
		counts[shift.cleaning.spots.size()] = true
		placements[str(shift.cleaning.spots)] = true
	check(counts.size() == 4 and counts.has(3) and counts.has(4) and counts.has(5) and counts.has(6)
		and placements.size() > 4, "Day 6 generates three to six spills at varied locations")
	Session.select_day(0)
	shift.queue_free()
	await get_tree().process_frame


func test_dirt_routes(shift) -> void:
	var spawn: Vector2 = shift.chef.position
	shift.chef.position = shift.diner.get_node("Entrance").position
	check(not shift.cleaning.location_reachable([Vector2(99, 332), Vector2(99, 332)]),
		"A stand point inside a booth is rejected")
	for location in shift.cleaning.LOCATIONS:
		var route: PackedVector2Array = shift.cleaning.route_to(location)
		check(shift.cleaning.location_reachable(location), "Full chef shape fits route to %s" % location[1])
		for index in range(1, route.size()):
			await walk_to(shift.chef, route[index])
		shift.cleaning.tree = NativeCleaningTree.new()
		shift.cleaning.tree.add_spot(-1)
		shift.cleaning.spots = [location]
		shift.cleaning.message_left = 0.0
		check(shift.cleaning.hint_at(shift.chef.position, false) == "E   Clean spill"
			and shift.cleaning.interact(shift.chef.position), "Walked to and cleaned %s" % location[0])
		for index in range(route.size() - 2, -1, -1):
			await walk_to(shift.chef, route[index])
	shift.chef.position = spawn


func walk_to(chef: CharacterBody2D, goal: Vector2) -> void:
	var actions := [&"move_left", &"move_right", &"move_up", &"move_down"]
	for frame in 240:
		if chef.position.distance_to(goal) < 4.0:
			break
		var direction := chef.position.direction_to(goal)
		var strengths := [-direction.x, direction.x, -direction.y, direction.y]
		for index in actions.size():
			if strengths[index] > 0.0:
				Input.action_press(actions[index], strengths[index])
			else:
				Input.action_release(actions[index])
		await get_tree().physics_frame
	for action in actions:
		Input.action_release(action)
	check(chef.position.distance_to(goal) < 4.0, "Chef can walk to %s from %s" % [goal, chef.position])


func test_stations() -> void:
	for dish in [JOB.PIZZA, JOB.CHICKEN]:
		var counts := [2, 3]
		for count in counts:
			var shift = SHIFT.instantiate()
			add_child(shift)
			shift.diner.arrival_in = INF
			var ticket := Session.take_order(1, dish)
			var seed_value := 0
			var job := JOB.new(dish, count, 0.3, 0, seed_value)
			while dish == JOB.PIZZA and job.recipes.size() != count:
				seed_value += 1
				job = JOB.new(dish, count, 0.3, 0, seed_value)
			if dish == JOB.CHICKEN:
				var zones: Array = job.fry_targets
				zones.sort()
				check(zones.size() == count and zones[0] != zones[-1]
					and (count != 3 or zones == [1.7, 4.0, 7.3]), "Chicken uses distinct saved zones")
			ticket.job = job
			ticket.recipe = job.recipe_summary()
			var later := Session.take_order(2, dish)
			var later_targets: Array = later.job.recipes if dish == JOB.PIZZA else later.job.fry_targets
			shift.in_kitchen = true
			shift.diner.hide()
			shift.kitchen.show()
			shift.chef.reparent(shift.kitchen, false)
			shift.chef.position = Vector2(525 if dish == JOB.PIZZA else 752, 200)
			shift._interact()
			for index in count:
				var station: Control = shift.station
				if dish == JOB.PIZZA:
					check(station.recipe_title.text == "Segment %d/%d · %s" % [index + 1, count, JOB.topping_summary(job.pizza_toppings)],
						"Pizza station displays segment progress")
					var target: Array = job.pizza_toppings
					if index == 1:
						station.dismiss()
						shift._interact()
						station = shift.station
						check(job.pizza_toppings == target and station.job == job, "Pizza resumes its saved segment")
					for topping in target:
						station.toggle(topping)
					station.bake()
					await get_tree().create_timer(0.4).timeout
					check(job.baked == index + 1, "Current pizza segment baked")
				else:
					station.coat_button.pressed.emit()
					station.load_button.pressed.emit()
					station.refresh(0.0)
					var target: float = job.fry_targets[index]
					var expected_x: float = 4.0 + station.BAR_WIDTH * target / station.METER_SECONDS
					check(station.count_label.text.contains("Piece %d/%d" % [index + 1, count])
						and is_equal_approx(station.golden_zone.position.x, expected_x),
						"Displayed zone and piece match the saved timing target")
					if index == 1:
						station.dismiss()
						shift._interact()
						station = shift.station
						check(station.job == job and is_equal_approx(job.fry_seconds, target),
							"Chicken resumes its saved piece")
					var basket: Dictionary = job.baskets.front()
					while job.cooking_state(basket, Session.clock) == "Undercooked":
						await get_tree().process_frame
					station.lift_button.pressed.emit()
					check(job.golden_pieces == index + 1, "Current chicken piece finished golden")
				check(job.finished == (index + 1 == count), "Job finishes on exactly the final step")
			await get_tree().process_frame
			await get_tree().process_frame
			check(later.job.baked == 0 and later.job.golden_pieces == 0
				and (later.job.recipes if dish == JOB.PIZZA else later.job.fry_targets) == later_targets,
				"Cooking one ticket preserves the other ticket's saved targets and progress")
			check(ticket.status == "Ready", "%s order with %d steps plated" % [dish, count])
			if dish == JOB.CHICKEN:
				check(shift.kitchen_lighting.basket_lifts.size() == count,
					"Exactly one world basket lift is queued per finished chicken piece")
			if shift.station:
				shift.station.dismiss()
			shift._interact()
			check(shift.station != null and shift.station.ticket == later
				and (shift.station.job.recipes if dish == JOB.PIZZA else shift.station.job.fry_targets) == later_targets,
				"Opening the next queued ticket restores its own saved targets")
			shift.queue_free()
			await get_tree().process_frame


func key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	return event
