extends Node

const TraySolver = preload("res://tests/tray_solver.gd")
const Job = preload("res://game/model/cooking_job.gd")
const BurgerSolver = preload("res://tests/burger_solver.gd")
const BurgerInput = preload("res://tests/burger_input.gd")
var game: Node
var failures := 0
var first_star := -1.0
var remaining_at_one := -1.0
var mistakes: Array[String] = []
var cycles: Array[float] = []
var order_times: Array[String] = []
var pizza_swaps := 0
var recovery := false
var level_six_steady := false
var cooking_time := 0.0
var tray_time := 0.0
var extra_slides := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	run.call_deferred()

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout

func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error(label)

func input_e() -> void:
	var key := InputEventAction.new()
	key.action = "interact"
	key.pressed = true
	Input.parse_input_event(key)
	await get_tree().process_frame
	await get_tree().physics_frame
	var released := InputEventAction.new()
	released.action = key.action
	Input.parse_input_event(released)
	await get_tree().process_frame

func walk_axis(axis: int, target: float) -> void:
	var chef: CharacterBody2D = game.chef
	var start := chef.position[axis]
	if absf(start - target) <= 3.5:
		return
	var positive := target > start
	var action: StringName = [&"move_right", &"move_down"][axis] if positive else [&"move_left", &"move_up"][axis]
	Input.action_press(action)
	var frames := 0
	while (target - chef.position[axis]) * (1 if positive else -1) > 3.5 and frames < 240:
		await get_tree().physics_frame
		frames += 1
	Input.action_release(action)
	if frames == 240:
		check(false, "walk blocked at %s going towards %s on axis %s" % [chef.position, target, axis])

func cross(to_kitchen: bool) -> void:
	Input.action_press("move_down")
	var frames := 0
	while game.in_kitchen != to_kitchen and frames < 140:
		await get_tree().physics_frame
		frames += 1
	await wait(.24)
	check(game.in_kitchen == to_kitchen, "walked through service door")
	if to_kitchen:
		await wait(.34)
		check(game.in_kitchen, "holding forward does not bounce")
	Input.action_release("move_down")
	await get_tree().process_frame

func cook(dish: String, practice: bool) -> void:
	var station_x: float = {"Burger": 308.0, "Fried Chicken": 752.0, "Pizza": 525.0}[dish]
	await walk_axis(1, 208.0)
	await walk_axis(0, station_x)
	await input_e()
	var station: Node = game.station
	check(station != null, "station opens for " + dish)
	if not station:
		return
	var cooking_started := Session.clock
	if dish == "Burger":
		if practice:
			var starting_path := BurgerSolver.solve(station.job)
			for from in station.job.stacks.size():
				var moved := false
				for to in station.job.stacks.size():
					if Vector2i(from, to) != starting_path[0] and station.job.can_move(from, to):
						BurgerInput.transfer(station, from, to)
						await wait(.28)
						BurgerInput.transfer(station, to, from)
						await wait(.28)
						mistakes.append("burger detour")
						moved = true
						break
				if moved:
					break
			await wait(3.0)
		for move in BurgerSolver.solve(station.job):
			BurgerInput.transfer(station, move.x, move.y)
			await wait(.28)
	elif dish == "Fried Chicken":
		if practice:
			station._coat()
			station._load()
			await wait(station.job.fry_seconds + station.job.gold_window + .2 if Session.current_day % 2 else 1.0)
			if Session.current_day % 2 == 0:
				station._lift()
			check(station.job.can_discard_piece(Session.clock), "bad piece can be discarded")
			station._discard()
			mistakes.append("chicken discard")
		for i in station.job.batch_count:
			station._coat()
			station._load()
			await wait(.14)
		for i in station.job.batch_count:
			var basket: Dictionary = station.job.baskets.front()
			await wait(maxf(.01, basket.since + station.job.fry_seconds - Session.clock + .06))
			station._lift()
			await wait(.10)
	else:
		var initial_order: PackedInt32Array = station.job.bin_order
		if practice:
			var pizza: Dictionary = station.job.belt.front()
			for ingredient in Job.TOPPINGS:
				if ingredient not in station.job.pizza_toppings:
					station.toggle(ingredient)
					if Session.current_day < 2:
						station.toggle(ingredient)
					break
			check(pizza.added.is_empty(), "pizza correction can recover")
			mistakes.append("pizza correction")
			await wait(2.0)
		for i in station.job.recipes.size():
			for topping in station.job.pizza_toppings:
				while station.sliding:
					await wait(.08)
				station.toggle(topping)
				await wait(.24)
			station.bake()
			await wait(2.63)
		if initial_order != station.job.bin_order:
			pizza_swaps += 1
	cooking_time += Session.clock - cooking_started
	await wait(1.28)
	check(Session.hand.get("dish") == dish and Session.hand.get("quality", false) and game.chef.plate.visible,
		"station plated good " + dish)
	await walk_axis(0, 495)
	await cross(false)

func deliver(ticket: Dictionary, extra: bool, started: float) -> void:
	var guest: Node = game.diner.guests[ticket.customer]
	await walk_axis(0, 708)
	await walk_axis(1, 253)
	await walk_axis(0, guest.wait_point.x)
	check(guest.seated and guest.ticket.id == ticket.id, "front ticket belongs to seated guest")
	await input_e()
	var tray: Node = game.station
	check(tray != null and tray.get("puzzle") != null, "correct table opens the delivery puzzle")
	if not tray or not tray.has_method("_slide"): return
	var tray_started := Session.clock
	var solution := TraySolver.solve(tray.puzzle)
	if level_six_steady and game.diner.correct == 0:
		check(solution.size() == 4, "Level 6 opens with the four-slide preset")
	for _detour in (2 if level_six_steady else 1) if extra else 0:
		var hole: Vector2i = tray.puzzle.empty_cell()
		for tile in tray.puzzle.tiles():
			var cell: Vector2i = tile.cell
			if tile.id not in [0, 8] and cell != solution[0] and cell.distance_squared_to(hole) == 1:
				tray._slide(cell)
				await wait(.23)
				tray._slide(hole)
				await wait(.23)
				extra_slides += 2
				if not mistakes.has("tray detour"):
					mistakes.append("tray detour")
				break
	for cell in solution:
		tray._slide(cell)
		await wait(.22)
	var timeout := Session.clock + 2.0
	while not Session.hand.is_empty() and Session.running and Session.clock < timeout:
		await get_tree().physics_frame
	check(Session.hand.is_empty() and not game.chef.plate.visible, "tray handoff clears carried plate")
	tray_time += Session.clock - tray_started
	var elapsed := Session.clock - started
	cycles.append(elapsed)
	order_times.append("%s %.1f" % [ticket.dish, elapsed])
	if Session.running:
		await walk_axis(0, 708)
		await walk_axis(1, 493)
		await walk_axis(0, 560)

func reset_level(level: int) -> void:
	var tree := get_tree()
	tree.change_scene_to_file("res://game/ui/LevelSelect.tscn")
	await tree.scene_changed
	var menu: Node = tree.current_scene
	menu.day_buttons[level].pressed.emit()
	await tree.scene_changed
	game = tree.current_scene
	if game.admin_commands:
		game.admin_commands.queue_free()
		game.admin_commands = null
	first_star = -1
	remaining_at_one = -1
	cycles.clear()
	order_times.clear()
	mistakes.clear()
	pizza_swaps = 0
	cooking_time = 0.0
	tray_time = 0.0
	extra_slides = 0
	await wait(.42)


func grade() -> void:
	if first_star < 0 and Session.stars_for_points(Session.score) >= 1:
		first_star = Session.clock
		remaining_at_one = Session.time_left


func run() -> void:
	get_tree().current_scene = null
	Session.screen_shake = false
	Session.always_open_tray_trail = true
	Session.deterministic_menus = true
	Session.sound_on = false
	Session.punch_seen = true
	Session.punch_unlocked = true
	Audio.set_music_volume(0.0)
	Session.unlocked_day = 6
	Session.stats_changed.connect(grade)
	level_six_steady = "--level-six-steady" in OS.get_cmdline_user_args()
	for level in ([5] if level_six_steady else range(6)):
		for mode in ([true] if level_six_steady else [false, true]):
			recovery = mode
			seed(1907 + level)
			Session.tutorial_seen = level != 0
			await reset_level(level)
			if level == 0:
				for page in game.hud.tutorial_overlay.STEPS.size():
					await wait(4.0)
					game.hud.tutorial_overlay.next_button.pressed.emit()
			var practiced := []
			while Session.running:
				if recovery:
					await wait(2.5)
				var waited := 0.0
				while Session.running and not game.diner.update_order_prompt(game.chef.position, not game.in_kitchen) and waited < 45.0:
					await wait(.5)
					waited += .5
				if not Session.running:
					break
				if waited >= 45.0:
					check(false, "waited for a customer too long")
					break
				var started := Session.clock
				await input_e()
				var ticket := Session.current()
				if ticket.is_empty():
					check(false, "order was not accepted")
					break
				await walk_axis(0, 674)
				await cross(true)
				var practice: bool = recovery and ticket.dish not in practiced
				if level_six_steady:
					practice = practice and ticket.dish == Job.PIZZA
				await cook(ticket.dish, practice)
				practiced.append(ticket.dish)
				if not Session.running:
					break
				await deliver(ticket, recovery and not "tray detour" in mistakes, started)
			await wait(1.9)
			var avg: float = 0.0
			for cycle in cycles:
				avg += cycle / cycles.size()
			print("SIM L%d %s score=%d good=%d expired=%d stars=%d remain=%.1f avg_cycle=%.1fs swapped_orders=%d mistakes=%s" %
				[level + 1, "recovery" if recovery else "clean", Session.score, game.diner.correct, game.diner.expired,
				Session.stars_for_points(Session.score), remaining_at_one, avg, pizza_swaps, mistakes])
			print("Order times: ", ", ".join(order_times))
			check(first_star >= 0.0 and remaining_at_one > Session.rush_threshold(), "one star before rush")
			check(game.diner.correct == game.diner.menu.size() and game.diner.expired == 0,
				"every customer was served")
			if level_six_steady:
				print("Level 6 steady: cutoff=%d cooking=%.1fs Tray Trail=%.1fs extra_slides=%d clock_left=%.1fs" %
					[Session.current_level().quotas[1], cooking_time, tray_time, extra_slides, Session.time_left])
				check(Session.stars_for_points(Session.score) >= 2 and mistakes.size() == 2 and extra_slides == 4,
					"steady Level 6 reaches two stars with one cooking mistake and four extra slides")
			else:
				check(Session.stars_for_points(Session.score) >= (2 if recovery else 3),
					"clean shifts reach three stars and recovery shifts reach at least two")
				if recovery:
					check(mistakes.size() == 4, "all four mistakes tested")
			if level >= 4:
				check(pizza_swaps > 0, "pizza swaps occurred on this level")
	print("Balance simulation failures: ", failures)
	get_tree().quit(1 if failures else 0)
