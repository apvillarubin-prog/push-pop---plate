extends Node

const BurgerInput = preload("res://tests/burger_input.gd")
const BurgerSolver = preload("res://tests/burger_solver.gd")

var checks := 0
var failures := 0


func _ready() -> void:
	run.call_deferred()


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(description)


func open_burger(level: int) -> Control:
	Session.select_day(level)
	get_tree().change_scene_to_file("res://game/world/Shift.tscn")
	await get_tree().scene_changed
	var game := get_tree().current_scene
	game.diner.arrival_in = 999.0
	await wait(.25)
	await game._transition()
	var ticket := Session.take_order(1, "Burger")
	var job: NativeCookingJob = ticket.job
	var all_layers := []
	for stack in job.stacks:
		all_layers.append_array(stack.layers())
		while not stack.is_empty():
			stack.pop()
	all_layers.sort()
	job.stacks[1].push(all_layers.pop_front())
	for i in range(all_layers.size() - 1, -1, -1):
		job.stacks[0].push(all_layers[i])
	game.chef.position = Vector2(308, 200)
	game._interact()
	await wait(.2)
	return game.station


func exercise(level: int, touch: bool) -> void:
	var station := await open_burger(level)
	var label := "Level %d %s" % [level + 1, "touch" if touch else "mouse"]
	check(station != null, "%s opens station" % label)
	if not station:
		return
	check(station.trays.size() == (5 if level == 0 else 3), "%s correct tray count" % label)
	var job: NativeCookingJob = station.job
	var initial := BurgerSolver.layout(job)
	var start := BurgerInput.pick_point(station, 0)
	var illegal: Vector2 = station._tray_rect(1).get_center()
	var empty: Vector2 = station._tray_rect(2).position + Vector2(7, 7)

	var buried := BurgerInput.pick_point(station, 0, 0)
	BurgerInput.button(station, buried, true, touch)
	BurgerInput.button(station, buried, false, touch)
	check(station.held_picture == null and station.pictures[0][0].has_meta("wiggle"),
		"%s buried piece wiggles without pickup" % label)

	BurgerInput.button(station, start, true, touch)
	check(station.source == 0 and station.held_picture != null and station.shadow != null,
		"%s picks up top layer with a shadow" % label)
	if station.held_picture == null:
		return
	var lifted: Vector2 = station.held_picture.position
	BurgerInput.move(station, illegal, touch)
	check(station.hovered == 1 and station.highlights[1].visible
		and station.held_picture.position.is_equal_approx(lifted + illegal - start)
		and BurgerSolver.layout(job) == initial, "%s follows the grab point without changing the stacks" % label)
	BurgerInput.button(station, illegal, false, touch)
	check(BurgerSolver.layout(job) == initial and station.trays[1].has_meta("wiggle"),
		"%s illegal drop shakes its target and preserves every stack" % label)
	await wait(.23)
	check(station.held_picture == null and station.pictures[0].back().visible,
		"%s illegal drop returns to the original stack" % label)

	for destination in [Vector2(-12, 112), start]:
		BurgerInput.button(station, start, true, touch)
		BurgerInput.move(station, destination, touch)
		BurgerInput.button(station, destination, false, touch)
		await wait(.23)
		check(BurgerSolver.layout(job) == initial and station.held_picture == null,
			"%s release outside or on the starting tray returns intact" % label)

	BurgerInput.button(station, start, true, touch)
	BurgerInput.move(station, empty, touch)
	if touch:
		BurgerInput.button(station, empty, false, true, true)
	else:
		var escape := InputEventAction.new()
		escape.action = &"ui_cancel"
		escape.pressed = true
		station.get_viewport().push_input(escape, true)
	await wait(.23)
	check(BurgerSolver.layout(job) == initial and station.held_picture == null,
		"%s canceled drag returns intact" % label)

	BurgerInput.button(station, start, true, touch)
	BurgerInput.move(station, empty, touch)
	get_tree().paused = true
	check(station.source == -1 and BurgerSolver.layout(job) == initial, "%s pause cancels the active drag" % label)
	get_tree().paused = false
	BurgerInput.button(station, empty, false, touch)
	await wait(.23)
	check(station.held_picture == null and BurgerSolver.layout(job) == initial,
		"%s release after pause does not move an ingredient" % label)

	BurgerInput.button(station, start, true, touch)
	BurgerInput.move(station, empty, touch)
	BurgerInput.button(station, empty, false, touch)
	BurgerInput.button(station, empty, false, touch)
	var expected := initial.duplicate(true)
	expected[2].append(expected[0].pop_back())
	check(BurgerSolver.layout(job) == expected, "%s empty tray accepts exactly one drop near its corner" % label)
	await wait(.23)
	check(station.held_picture == null and station.pictures[2].back().visible,
		"%s landing puts back the settled ingredient art" % label)

	var moves := BurgerSolver.solve(job)
	for i in moves.size():
		var step: Vector2i = moves[i]
		BurgerInput.transfer(station, step.x, step.y, touch)
		if i == moves.size() - 1:
			check(job.finished and station.held_picture != null and station.done_timer < 0,
				"%s final move commits before the celebration" % label)
		await wait(.23)
	check(job.finished and station.done_timer > 0 and station.held_picture == null,
		"%s celebration begins after landing" % label)


func run() -> void:
	get_tree().current_scene = null
	get_tree().root.size = Vector2i(660, 420)
	Session.tutorial_seen = true
	for level in [0, 4]:
		for touch in [false, true]:
			await exercise(level, touch)
	print("Burger drag: %d checks, %d failed" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
