extends Control

const UI = preload("res://game/ui/style.gd")
const SLOT_SIZE := Vector2(94, 94)
const GAP := 11.0
const WIDTH := (SLOT_SIZE.x + GAP) * Session.TRAY_SIZE - GAP

var buttons: Array[Button] = []
var keys: Array[Label] = []
var icons: Array[TextureRect] = []
var captions: Array[Label] = []
var touch_id := -1
var touch_slot := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(WIDTH, SLOT_SIZE.y)
	position = Vector2((Display.DESIGN_SIZE.x - WIDTH) / 2.0, 938.0)
	for i in Session.TRAY_SIZE:
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(Session.select_slot.bind(i))
		UI.place(button, self, Rect2(Vector2(i * (SLOT_SIZE.x + GAP), 0), SLOT_SIZE))
		buttons.append(button)
		var key := UI.label(button, str(i + 1), Rect2(0, 7, SLOT_SIZE.x, 21), 21, UI.DARK)
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		keys.append(key)
		icons.append(UI.texture(button, null, Rect2(21, 27, 52, 37)))
		var caption := UI.label(button, "", Rect2(0, 65, SLOT_SIZE.x, 21), 19, UI.INK)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		captions.append(caption)
	Session.inventory_changed.connect(sync)
	visibility_changed.connect(_clear_touch)
	sync()


func _input(event: InputEvent) -> void:
	if not event is InputEventScreenTouch or not is_visible_in_tree():
		return
	var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
	if event.pressed and touch_id == -1:
		for i in buttons.size():
			var center := buttons[i].position + SLOT_SIZE / 2.0
			if center.distance_to(point) <= SLOT_SIZE.x / 2.0:
				touch_id = event.index
				touch_slot = i
				get_viewport().set_input_as_handled()
				return
	elif not event.pressed and touch_id == event.index:
		var center := buttons[touch_slot].position + SLOT_SIZE / 2.0
		if not event.canceled and center.distance_to(point) <= SLOT_SIZE.x / 2.0:
			Session.select_slot(touch_slot)
		_clear_touch()
		get_viewport().set_input_as_handled()


func _clear_touch() -> void:
	touch_id = -1
	touch_slot = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_clear_touch()


func sync() -> void:
	for i in buttons.size():
		var plate: Dictionary = Session.tray[i]
		var filled := not plate.is_empty()
		keys[i].position.y = 7.0 if filled else 36.0
		icons[i].texture = UI.dish_icon(plate.dish) if filled else null
		captions[i].text = "#%02d" % plate.order if filled else ""
		buttons[i].accessibility_name = ("Slot %d, %s ticket %02d" % [i + 1, plate.dish, plate.order]
			if filled else "Slot %d, empty" % (i + 1))
		var edge := UI.AMBER if i == Session.selected_slot else UI.TEAL
		for state in ["normal", "hover", "pressed"]:
			var fill := UI.CREAM if filled or state == "hover" else UI.PAPER
			if state == "pressed":
				fill = UI.MUTED
			fill.a = 0.84
			var style := UI.box(fill, edge, 5)
			style.set_corner_radius_all(47)
			style.anti_aliasing = false
			buttons[i].add_theme_stylebox_override(state, style)
