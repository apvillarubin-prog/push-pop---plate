extends Node

const Job = preload("res://game/model/cooking_job.gd")

var game
var checks := 0
var failures := 0
var elapsed := 0.0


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


func tower_moves(count: int, source: int, spare: int, target: int) -> Array[Vector2i]:
	if count == 0:
		return []
	var moves: Array[Vector2i] = []
	moves.append_array(tower_moves(count - 1, source, target, spare))
	moves.append(Vector2i(source, target))
	moves.append_array(tower_moves(count - 1, spare, source, target))
	return moves


func solve_tray_trail(ticket_id: int) -> void:
	var tray = game.station
	check(is_instance_valid(tray), "Tray Trail opens for ticket #%02d" % ticket_id)
	if not is_instance_valid(tray):
		return
	var layout := ticket_id - 1
	for cell in [Vector2i(1, 2), Vector2i(2, 2), Vector2i(2, 3)]:
		var x: int = 3 - cell.x if layout & 1 else cell.x
		var y: int = 3 - cell.y if layout & 2 else cell.y
		tray._slide(Vector2i(x, y))
		await frames(12)
	await frames(82)


func run() -> void:
	var tree := get_tree()
	tree.current_scene = null

	# Reset persisted state for deterministic run
	Session.unlocked_day = 1
	Session.level_stars = [0, 0, 0, 0, 0, 0]
	Session.total_petot = 0
	Session.tutorial_seen = false
	Session.select_day(0)

	# 1. Boot flow: Splash -> Loading -> Main Menu
	tree.change_scene_to_file("res://game/ui/SplashScreen.tscn")
	await tree.scene_changed
	await frames(8)
	check(tree.current_scene.scene_file_path == "res://game/ui/SplashScreen.tscn", "SplashScreen loads")
	tree.current_scene._advance()
	await tree.scene_changed
	check(tree.current_scene.scene_file_path == "res://game/ui/LoadingScreen.tscn", "Splash transitions to LoadingScreen")
	await tree.scene_changed
	var title = tree.current_scene
	check(title != null and title.scene_file_path == "res://game/ui/Title.tscn", "LoadingScreen transitions to Title")
	check(title.buttons.size() == 4, "Main Menu has 4 buttons")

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
	for food in [Job.BURGER, Job.CHICKEN, Job.PIZZA]:
		await press_action("interact")
		check(Session.orders.snapshot().back().dish == food, "Cashier takes %s order into FIFO queue" % food)
		await frames(60)
	check(Session.orders.size() == 3 and game.hud.cards.size() == 3, "Three live FIFO order tickets on HUD")

	# 6. Diner -> Kitchen transition
	game.chef.position = Vector2(674, 488)
	await hold_action("move_down", 30)
	await frames(30)
	check(game.in_kitchen, "Chef enters Kitchen through glowing doorway")

	# 7. Burger Station (C++ LIFO stack)
	game.chef.position = Vector2(308, 200)
	await frames(4)
	await press_action("interact")
	await frames(6)
	check(is_instance_valid(game.station), "Burger station opens at grill")
	var puzzle = game.station.job
	var moves := tower_moves(puzzle.goal.size(), 0, 1, 2)
	for move in moves:
		game.station.controls[move.x].pressed.emit()
		game.station.controls[move.y].pressed.emit()
		await frames(17)
	await frames(76)
	check(Session.hand.get("dish") == "Burger" and Session.hand.get("quality", false), "Solved Burger tower goes to hand")

	# Kitchen -> Diner & deliver Burger
	game.chef.position = Vector2(495, 480)
	await hold_action("move_down", 30)
	await frames(30)
	check(not game.in_kitchen, "Chef returns to Diner")
	var front_order := Session.current()
	var guest1 = game.diner.guests[front_order.customer]
	game.chef.position = guest1.wait_point + Vector2(-40, 0)
	await frames(4)
	await press_action("interact")
	await solve_tray_trail(front_order.id)
	check(game.diner.correct == 1 and Session.score >= 250 and Session.petot >= 5, "Serving Burger increments correct, score, and Petot")
	check(Session.current().dish == "Fried Chicken", "FIFO queue advances to Fried Chicken")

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
	for i in 3:
		fryer.coat_button.pressed.emit()
		fryer.load_button.pressed.emit()
		await frames(8)
	await frames(245)
	for i in 3:
		fryer.lift_button.pressed.emit()
	await frames(82)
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
	await solve_tray_trail(front_order.id)
	check(game.diner.correct == 2 and Session.combo_bonus >= 25, "Consecutive happy serve awards Combo Bonus")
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
	for _p in oven.job.recipes.size():
		var front_pizza: Dictionary = oven.job.belt.front()
		for topping in Job.PIZZAS[front_pizza.recipe]:
			oven.toggle(topping)
		oven.bake()
		await frames(160)
	await frames(80)
	check(Session.hand.get("dish") == "Pizza" and Session.hand.get("quality", false), "Baked Pizza plated")

	# 10. Results & Day 2 unlock
	game.diner.correct = 6
	game.diner.poor = 0
	game.diner.expired = 0
	game.hud.show_results(game.diner, func(): pass)
	await frames(8)
	check(Session.unlocked_day == 2 and Session.level_stars[0] == 3, "Shift complete unlocks Day 2 and records 3 stars")

	# Clean up test save file
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Session.SAVE_PATH))

	print("Shift integration: %d checks, %d failed" % [checks, failures])
	set_process(false)
	Audio.stop()
	tree.quit(1 if failures > 0 else 0)
