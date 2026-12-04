extends SceneTree

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kitchen := preload("res://kitchen.tscn").instantiate()
	root.add_child(kitchen)
	var panel = kitchen.get_node("PuzzleLayer/BurgerPuzzle")
	var chef: CharacterBody2D = kitchen.get_node("Chef")
	var sprite: AnimatedSprite2D = chef.get_node("AnimatedSprite2D")
	_check(not panel.visible, "Panel starts closed")
	if not ClassDB.class_exists("BurgerPuzzleState"):
		_check(false, "C++ extension loaded")
		quit(1)
		return

	_check(sprite.animation == &"down" and sprite.frame == 1, "Chef starts facing down")
	var keys := {"up": KEY_W, "left": KEY_A, "right": KEY_D, "down": KEY_S}
	var rows := {"up": 0, "left": 314, "right": 627, "down": 941}
	var spawn := chef.position
	for direction in ["left", "right", "up", "down"]:
		chef.position = Vector2(200.0, spawn.y)
		_check(sprite.sprite_frames.get_frame_count(direction) == 4, "Four frames for " + direction)
		_check(sprite.sprite_frames.get_animation_speed(direction) == 6.0, "Six FPS for " + direction)
		_check(sprite.sprite_frames.get_animation_loop(direction), "Loop for " + direction)
		for column in range(4):
			var frame := sprite.sprite_frames.get_frame_texture(direction, column) as AtlasTexture
			_check(frame.atlas.resource_path == "res://assets/chef/chef_walk_empty.png"
				and frame.region.position == Vector2([0, 314, 627, 941][column], rows[direction]),
				"Empty-handed atlas row and column for " + direction)
		_key(keys[direction], true)
		for frame in range(4):
			await physics_frame
		_check(sprite.animation == direction and sprite.is_playing(), "Chef walks " + direction)
		_key(keys[direction], false)
		for frame in range(2):
			await physics_frame
		_check(sprite.animation == direction and sprite.frame == 1 and not sprite.is_playing(),
			"Chef stands facing " + direction)

	chef.position = spawn
	Input.action_press("move_up")
	for frame in range(30):
		await physics_frame
	_check(panel.visible, "Walking into the counter opens the panel")
	_check(sprite.animation == &"up" and sprite.frame == 1 and not sprite.is_playing(),
		"Chef stands facing the counter while the puzzle is open")
	_check(panel.action_portrait.is_visible_in_tree()
		and panel.action_portrait.texture == panel.assembly_pose, "Assembly pose is shown")
	var stopped_at := chef.position
	for frame in range(10):
		await physics_frame
	_check(chef.position == stopped_at, "Chef stops while the panel is open")
	Input.action_release("move_up")

	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	root.push_input(escape, true)
	_check(not panel.visible, "Escape closes the panel")
	for frame in range(5):
		await physics_frame
	_check(not panel.visible, "Staying inside the area does not reopen the panel")

	Input.action_press("move_down")
	for frame in range(15):
		await physics_frame
	Input.action_release("move_down")
	_check(chef.position.y > stopped_at.y, "The chef can move again")
	Input.action_press("move_up")
	for frame in range(30):
		await physics_frame
	Input.action_release("move_up")
	_check(panel.visible, "Leaving and re-entering reopens the panel")

	_click(panel.reset_button)
	await process_frame
	var lettuce: PackedStringArray = panel.state.get_stack(0)
	var lettuce_sprite := _ingredient_sprite(panel, 0)
	var buried_bun := _ingredient_sprite(panel, 0, 1)
	_check(lettuce_sprite.is_playing() and not buried_bun.is_playing(),
		"Only the top ingredient animates")
	_check(lettuce_sprite.sprite_frames.get_animation_speed(&"Lettuce") == 3.0,
		"Ingredient pulse runs at three FPS")
	var empty_target: Vector2 = panel.containers[4].get_global_rect().position + Vector2(8, 8)
	var lettuce_origin: Vector2 = _layer_center(panel, 0)
	await create_timer(0.4).timeout
	_check(lettuce_sprite.frame != 0 and buried_bun.frame == 0
		and _layer_center(panel, 0).is_equal_approx(lettuce_origin),
		"Pulse advances without moving the hit area or buried art")
	_mouse_button(lettuce_origin, true)
	_check(panel.preview != null, "The top ingredient lifts into a preview")
	var drag_sprite: AnimatedSprite2D = panel.preview.get_child(0)
	_check(not drag_sprite.is_playing() and drag_sprite.frame == lettuce_sprite.frame,
		"Drag preview freezes the current pulse frame")
	_mouse_motion(empty_target)
	_check(panel.hovered == 4, "The empty destination highlights under the cursor")
	_check(panel.state.get_stack(0) == lettuce and panel.state.get_stack(4).is_empty()
		and panel.state.get_move_count() == 0, "Hover leaves the C++ state untouched")
	_mouse_button(empty_target, false)
	await _wait_for_drop()
	_check(panel.state.get_stack(0) == PackedStringArray(["Bottom bun"])
		and panel.state.get_stack(4) == PackedStringArray(["Lettuce"]), "Lettuce moves to container 5")
	_check(panel.moves.text == "Moves: 1", "Successful drag counts once")
	_check(_ingredient_sprite(panel, 0).is_playing() and _ingredient_sprite(panel, 4).is_playing(),
		"New top ingredients pulse after a move")

	_click(panel.reset_button)
	await process_frame
	var source: PackedStringArray = panel.state.get_stack(2)
	var destination: PackedStringArray = panel.state.get_stack(1)
	var patty_origin: Vector2 = _layer_center(panel, 2)
	var blocked_target: Vector2 = panel.containers[1].get_global_rect().get_center()
	_drag(patty_origin, blocked_target)
	_check(panel.status.text == "Nothing can go on top of a top bun.", "Blocked move feedback")
	_check(panel.drop_tween != null, "Rejected drag starts a return animation")
	await _wait_for_drop()
	_check(panel.state.get_stack(2) == source, "Rejected move preserves the source")
	_check(panel.state.get_stack(1) == destination, "Rejected move preserves the destination")
	_check(panel.moves.text == "Moves: 0", "Rejected move does not count")
	_check(_layer_center(panel, 2).is_equal_approx(patty_origin), "Patty returns to its source")
	var buried_layer: Control = panel.layers[0].get_child(1)
	_drag(buried_layer.get_global_rect().get_center(), empty_target)
	_check(panel.preview == null and panel.state.get_move_count() == 0, "Buried layer cannot be dragged")
	for cancel_position in [patty_origin, Vector2(5, 5)]:
		_drag(patty_origin, cancel_position)
		await _wait_for_drop()
		_check(panel.state.get_stack(2) == source and panel.state.get_move_count() == 0,
			"Dropping in the source or outside cancels")

	_click(panel.reset_button)
	await process_frame
	for step in [[2, 4], [1, 5], [3, 1], [2, 1], [5, 1], [4, 1]]:
		_drag(_layer_center(panel, step[0] - 1), panel.containers[step[1] - 1].get_global_rect().get_center())
		await _wait_for_drop()
	_check(panel.status.text == "Burger complete!", "Six moves complete the burger")
	_check(panel.moves.text == "Moves: 6", "Six successful moves are displayed")
	var completed := _ingredient_sprite(panel, 0)
	_check(panel.layers[0].get_child_count() == 1 and completed.animation == &"Completed burger"
		and completed.is_playing(), "The winning container displays the animated completed burger")
	var burger_frame := completed.sprite_frames.get_frame_texture(&"Completed burger", 3) as AtlasTexture
	_check(burger_frame.region.size.y > 240, "The completed burger frame includes its full height")
	_check(panel.return_button.visible, "Return button appears after winning")
	_check(panel.action_portrait.is_visible_in_tree()
		and panel.action_portrait.texture == panel.serving_pose, "Serving pose is shown")
	await process_frame
	_click(panel.return_button)
	_check(not panel.visible, "Return button closes the panel")
	_key(KEY_S, true)
	for frame in range(2):
		await physics_frame
	_key(KEY_S, false)
	var walking_frame := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame) as AtlasTexture
	_check(sprite.animation == &"down" and sprite.is_playing()
		and walking_frame.atlas.resource_path == "res://assets/chef/chef_walk_empty.png"
		and not panel.action_portrait.is_visible_in_tree(), "First walk after serving is empty-handed")
	if failures == 0:
		print("Kitchen smoke test passed.")
	quit(0 if failures == 0 else 1)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _click(button: Button) -> void:
	for pressed in [true, false]:
		_mouse_button(button.get_global_rect().get_center(), pressed)


func _layer_center(panel: Control, index: int) -> Vector2:
	return panel.layers[index].get_child(0).get_global_rect().get_center()


func _ingredient_sprite(panel: Control, container: int, layer := 0) -> AnimatedSprite2D:
	return panel.layers[container].get_child(layer).get_child(0)


func _drag(from: Vector2, to: Vector2) -> void:
	_mouse_button(from, true)
	_mouse_motion(to)
	_mouse_button(to, false)


func _mouse_button(position: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = position
	event.pressed = pressed
	root.push_input(event, true)


func _mouse_motion(position: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = position
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(event, true)


func _wait_for_drop() -> void:
	await create_timer(0.25).timeout
	await process_frame


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)
