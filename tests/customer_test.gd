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
	print("Customer test failures: ", failures)
	get_tree().quit(int(failures > 0))
