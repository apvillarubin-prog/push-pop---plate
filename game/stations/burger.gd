extends "res://game/stations/station.gd"

const TEXTURES := ["top_bun", "lettuce", "cheese", "tomato", "patty", "base_bun"]
const TRAY_GAP := 16.0
const TRAY_TOP := 136.0
const TRAY_HEIGHT := 392.0
const LIFT := Vector2(0, -12)
const MOUSE_POINTER := -1

var trays: Array[Panel] = []
var highlights: Array[Panel] = []
var empty_labels: Array[Label] = []
var pictures: Array[Array] = []
var ingredient_images: Dictionary = {}
var tray_width := 0.0

var source := -1
var pointer_id := MOUSE_POINTER
var hovered := -1
var carried_layer := -1
var start_rect := Rect2()
var grab_offset := Vector2.ZERO
var held_picture: TextureRect
var shadow: TextureRect


func build() -> void:
	rule_hint.text = "Drag the top ingredient onto another tray."

	var recipe_strip := _box_panel(board, Rect2(0, 0, 1312, 112), C_PANEL_ALT, C_INK, 4)
	_text(recipe_strip, "Target recipe", Rect2(24, 18, 260, 36), FONT_SEMIBOLD, 26, C_INK)
	_text(recipe_strip, "Bottom to top", Rect2(24, 58, 260, 28), FONT_REGULAR, 18, C_MUTED)

	var chip_x := 256.0
	var chip_width := minf(224.0, 1040.0 / job.goal.size() - 10.0)
	for layer in job.goal:
		var chip := _box_panel(recipe_strip, Rect2(chip_x, 26, chip_width, 60), C_PANEL, C_INK, 4)
		_sprite(chip, UI.food(TEXTURES[layer]), Rect2(8, 10, 43, 40))
		_text(chip, Job.LAYERS[layer], Rect2(56, 0, chip_width - 56, 60), FONT_REGULAR, 20, C_INK)
		chip_x += chip_width + 10.0

	var tray_count := job.stacks.size()
	tray_width = (board.size.x - (tray_count - 1) * TRAY_GAP) / tray_count
	for i in tray_count:
		var column := _box_panel(board, _tray_rect(i), C_PANEL_ALT, C_INK, 4)
		trays.append(column)
		pictures.append([])

		var header := _box_panel(column, Rect2(20, 20, tray_width - 40.0, 60), C_DISABLED, C_INK, 4)
		var label := _text(header, "TRAY %s" % char(65 + i), Rect2(0, 0, tray_width - 40.0, 60),
			FONT_SEMIBOLD, 26, C_INK)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

		var stage := _box_panel(column, Rect2(20, 96, tray_width - 40.0, 252), C_BG_DARK, C_INK, 4)
		var base_line := ColorRect.new()
		base_line.position = Vector2(24, 218)
		base_line.size = Vector2(tray_width - 88.0, 6)
		base_line.color = C_MUTED
		base_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(base_line)

		var empty := _text(stage, "Empty", Rect2(0, 88, tray_width - 40.0, 40), FONT_REGULAR, 22, C_MUTED)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_labels.append(empty)

		var outline := _box_panel(column, Rect2(Vector2.ZERO, column.size), Color.TRANSPARENT, C_SECONDARY, 6)
		outline.z_index = 1
		outline.hide()
		highlights.append(outline)
		_redraw_tray(i)

	feedback.text = "Build the burger on any tray. Leave spare ingredients off the recipe."


func _tray_rect(index: int) -> Rect2:
	return Rect2(index * (tray_width + TRAY_GAP), TRAY_TOP, tray_width, TRAY_HEIGHT)


func layer_rect(tray: int, level: int, layer: int) -> Rect2:
	var width := minf(304.0, tray_width - 52.0) * (0.52 + layer * 0.096)
	var column := _tray_rect(tray).position
	return Rect2(column + Vector2((tray_width - width) * 0.5, 254.0 - level * 30.0), Vector2(width, 64))


func _ingredient_picture(parent: Control, layer: int, bounds: Rect2) -> TextureRect:
	var picture := _sprite(parent, UI.food(TEXTURES[layer]), bounds)
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	return picture


func _redraw_tray(index: int) -> void:
	for picture in pictures[index]:
		picture.hide()
		picture.queue_free()
	pictures[index].clear()

	var layers: Array = job.stacks[index].layers()
	empty_labels[index].visible = layers.is_empty()
	for level in layers.size():
		var layer: int = layers[level]
		var bounds := layer_rect(index, level, layer)
		bounds.position -= _tray_rect(index).position
		pictures[index].append(_ingredient_picture(trays[index], layer, bounds))


func _tray_at(point: Vector2) -> int:
	for i in trays.size():
		if _tray_rect(i).has_point(point):
			return i
	return -1


func _ingredient_at(index: int, point: Vector2) -> int:
	var layers: Array = job.stacks[index].layers()
	for level in range(layers.size() - 1, -1, -1):
		var layer: int = layers[level]
		var bounds := layer_rect(index, level, layer)
		if not bounds.has_point(point):
			continue
		if not ingredient_images.has(layer):
			var image := UI.food(TEXTURES[layer]).get_image()
			if image and image.is_compressed():
				image.decompress()
			ingredient_images[layer] = image
		var image: Image = ingredient_images[layer]
		if not image or image.is_empty():
			return level
		var pixel := Vector2i((point - bounds.position) / bounds.size * Vector2(image.get_size()))
		if image.get_pixelv(pixel).a > 0.2:
			return level
	return -1


func _pick_up(point: Vector2, id: int) -> bool:
	if held_picture or job.finished:
		return false
	var tray := _tray_at(point)
	if tray == -1:
		return false
	var level := _ingredient_at(tray, point)
	if level == -1:
		return false
	var picture: TextureRect = pictures[tray][level]
	if level != pictures[tray].size() - 1:
		var layer: int = job.stacks[tray].layers()[level]
		var rest_x := layer_rect(tray, level, layer).position.x - _tray_rect(tray).position.x
		_wiggle(picture, rest_x, 4.0)
		return true

	source = tray
	pointer_id = id
	carried_layer = job.stacks[tray].top()
	start_rect = layer_rect(tray, level, carried_layer)
	grab_offset = start_rect.position - point
	picture.hide()
	shadow = _ingredient_picture(board, carried_layer, start_rect)
	shadow.modulate = Color(0.10, 0.07, 0.05, 0.32)
	shadow.z_index = 10
	held_picture = _ingredient_picture(board, carried_layer, start_rect)
	held_picture.z_index = 11
	_move_drag(point)
	Audio.cue("layer_pop", 0.82 if carried_layer == 4 else 1.06)
	return true


func _move_drag(point: Vector2) -> void:
	held_picture.position = point + grab_offset + LIFT
	shadow.position = held_picture.position + Vector2(7, 18)
	var next := _tray_at(point)
	if next == hovered:
		return
	_clear_highlight()
	hovered = next
	if hovered != -1:
		highlights[hovered].show()


func _clear_highlight() -> void:
	if hovered != -1:
		highlights[hovered].hide()
	hovered = -1


func _wiggle(item: Control, rest_x: float, distance: float) -> void:
	var prior: Tween = item.get_meta("wiggle", null) if item.has_meta("wiggle") else null
	if prior:
		prior.kill()
	var tween := item.create_tween()
	item.set_meta("wiggle", tween)
	for offset in [-distance, distance, 0.0]:
		tween.tween_property(item, "position:x", rest_x + offset, 0.045)


func _release(point: Vector2, canceled: bool) -> void:
	var from := source
	source = -1
	_clear_highlight()
	shadow.queue_free()
	shadow = null
	var to := _tray_at(point) if not canceled else -1
	if to < 0 or to == from:
		_return_layer(from, false)
		return
	if not Session.running or Session.time_left <= 0 or not is_same(Session.next_to_cook(), ticket) or ticket.left <= 0:
		_return_layer(from, false)
		return

	var destination := layer_rect(to, job.stacks[to].layers().size(), carried_layer)
	if not job.transfer(from, to):
		_wiggle(trays[to], _tray_rect(to).position.x, 8.0)
		feedback.text = "Drop onto a larger ingredient or an empty tray."
		_return_layer(from, true)
		return

	_redraw_tray(from)
	_redraw_tray(to)
	pictures[to].back().hide()
	var tween := create_tween().set_parallel()
	tween.tween_property(held_picture, "size", destination.size, 0.17)
	tween.tween_property(held_picture, "position", destination.position, 0.17) 		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.finished.connect(func():
		_finish_motion(to)
		Audio.cue("layer_land", 0.85 if carried_layer == 4 else 1.08)
		if not job.finished:
			feedback.text = "Top ingredient moved.")


func _return_layer(tray: int, invalid: bool) -> void:
	if invalid:
		var trail := _ingredient_picture(board, carried_layer, Rect2(held_picture.position, held_picture.size))
		trail.modulate = Color(0.90, 0.72, 0.54, 0.35)
		trail.z_index = 10
		var fade := trail.create_tween()
		fade.tween_property(trail, "modulate:a", 0.0, 0.15)
		fade.tween_callback(trail.queue_free)
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(held_picture, "position", start_rect.position, 0.19)
	tween.finished.connect(_finish_motion.bind(tray))


func _finish_motion(tray: int) -> void:
	pictures[tray].back().show()
	held_picture.queue_free()
	held_picture = null


func _completion_ready() -> bool:
	return super._completion_ready() and not held_picture


func _completion_effect() -> void:
	super._completion_effect()
	var tray := trays[job.winning_tray]
	var flash := tray.create_tween()
	flash.tween_property(tray, "modulate", C_SECONDARY, 0.13)
	flash.tween_property(tray, "modulate", Color.WHITE, 0.28)


func _input(event: InputEvent) -> void:
	if not active:
		return
	if source >= 0 and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pop_layer")):
		_release(Vector2.ZERO, true)
		get_viewport().set_input_as_handled()
		return
	super._input(event)
	if not active or not board or not Session.running:
		return
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return

	var handled := false
	var local := board.get_global_transform_with_canvas().affine_inverse()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		handled = _pointer_button(local * event.position, MOUSE_POINTER, event.pressed)
	elif event is InputEventScreenTouch:
		handled = _pointer_button(local * event.position, event.index, event.pressed, event.canceled)
	elif event is InputEventMouseMotion and source >= 0 and pointer_id == MOUSE_POINTER:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_move_drag(local * event.position)
		else:
			_release(Vector2.ZERO, true)
		handled = true
	elif event is InputEventScreenDrag and source >= 0 and pointer_id == event.index:
		_move_drag(local * event.position)
		handled = true
	if handled:
		get_viewport().set_input_as_handled()


func _pointer_button(point: Vector2, id: int, pressed: bool, canceled := false) -> bool:
	if pressed and not canceled:
		return _pick_up(point, id)
	if source >= 0 and pointer_id == id:
		_release(point, canceled)
		return true
	return false


func _notification(what: int) -> void:
	super._notification(what)
	if source >= 0 and what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_PAUSED]:
		_release(Vector2.ZERO, true)
