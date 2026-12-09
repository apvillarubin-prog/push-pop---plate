extends RefCounted


static func pick_point(station: Control, tray: int, level := -1) -> Vector2:
	var layers: Array = station.job.stacks[tray].layers()
	if level < 0:
		level = layers.size() - 1
	var area: Rect2 = station.layer_rect(tray, level, layers[level])
	for row in [0.5, 0.3, 0.7, 0.15, 0.85]:
		for column in [0.5, 0.3, 0.7, 0.15, 0.85]:
			var point := area.position + area.size * Vector2(column, row)
			if station._ingredient_at(tray, point) == level:
				return point
	return area.get_center()


static func button(station: Control, point: Vector2, pressed: bool, touch: bool, canceled := false) -> void:
	var position: Vector2 = station.board.get_global_transform_with_canvas() * point
	var event: InputEvent
	if touch:
		var tap := InputEventScreenTouch.new()
		tap.index = 2
		tap.pressed = pressed
		tap.canceled = canceled
		tap.position = position
		event = tap
	else:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		click.pressed = pressed
		click.position = position
		event = click
	station.get_viewport().push_input(event, true)


static func move(station: Control, point: Vector2, touch: bool) -> void:
	var position: Vector2 = station.board.get_global_transform_with_canvas() * point
	var event: InputEvent
	if touch:
		var drag := InputEventScreenDrag.new()
		drag.index = 2
		drag.position = position
		event = drag
	else:
		var motion := InputEventMouseMotion.new()
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		motion.position = position
		event = motion
	station.get_viewport().push_input(event, true)


static func transfer(station: Control, from: int, to: int, touch := false) -> void:
	var start := pick_point(station, from)
	var drop: Vector2 = station._tray_rect(to).get_center()
	button(station, start, true, touch)
	move(station, drop, touch)
	button(station, drop, false, touch)
