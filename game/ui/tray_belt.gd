extends Control

signal scan_requested

const UI = preload("res://game/ui/style.gd")
const SLOT_SIZE := Vector2(94, 94)
const GAP := 11.0
const WIDTH := (SLOT_SIZE.x + GAP) * Session.INVENTORY_SIZE - GAP

var buttons: Array[Button] = []
var keys: Array[Label] = []
var icons: Array[TextureRect] = []
var caption_badges: Array[Panel] = []
var captions: Array[Label] = []
var touch_id := -1
var touch_slot := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -WIDTH / 2.0
	offset_right = WIDTH / 2.0
	offset_top = -142.0
	offset_bottom = offset_top + SLOT_SIZE.y
	for i in Session.INVENTORY_SIZE:
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(_press_slot.bind(i - 1))
		UI.place(button, self, Rect2(Vector2(i * (SLOT_SIZE.x + GAP), 0), SLOT_SIZE))
		buttons.append(button)
		var key := UI.apply_numeral_font(UI.label(button, str(i + 1), Rect2(0, 7, SLOT_SIZE.x, 21), 21, Color.WHITE))
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		keys.append(key)
		icons.append(UI.texture(button, null, Rect2(21, 27, 52, 37)))
		var badge := UI.panel(button, Rect2(20, 65, SLOT_SIZE.x - 40.0, 21), UI.INK, UI.INK)
		badge.hide()
		caption_badges.append(badge)
		var caption := UI.apply_numeral_font(UI.label(button, "", Rect2(0, 65, SLOT_SIZE.x, 21), 18, Color.WHITE))
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		captions.append(caption)
	var scanner_icon := UI.label(buttons[0], "▣", Rect2(0, 26, SLOT_SIZE.x, 38), 32, Color("#b5f5e8"))
	scanner_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scanner_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
			_press_slot(touch_slot - 1)
		_clear_touch()
		get_viewport().set_input_as_handled()


func _press_slot(slot: int) -> void:
	var already_selected := Session.selected_slot == slot
	if Session.select_slot(slot) and slot == Session.SCANNER_SLOT and already_selected:
		scan_requested.emit()


func _clear_touch() -> void:
	touch_id = -1
	touch_slot = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_clear_touch()


func sync() -> void:
	for i in buttons.size():
		var scanner := i == 0
		var plate: Dictionary = {} if scanner else Session.tray[i - 1]
		var filled := not plate.is_empty()
		var selected := i - 1 == Session.selected_slot
		keys[i].position.y = 7.0 if filled or scanner else 36.0
		icons[i].texture = UI.dish_icon(plate.dish) if filled else null
		captions[i].text = "#%02d" % plate.order if filled else ""
		caption_badges[i].visible = filled
		var edge := UI.AMBER if selected else Color("#969696")
		var border := 6 if selected else 5
		if filled:
			var slot_idx := UI.plate_slot_index(plate)
			var accent := UI.order_accent(slot_idx)
			var badge_style := UI.box(accent, UI.INK, 2)
			badge_style.set_corner_radius_all(4)
			badge_style.anti_aliasing = false
			caption_badges[i].add_theme_stylebox_override("panel", badge_style)
			captions[i].add_theme_color_override("font_color", UI.order_accent_text(slot_idx))
			edge = Color("#fff8eb") if selected else accent
		else:
			captions[i].add_theme_color_override("font_color", Color.WHITE)
		buttons[i].accessibility_name = ("Slot %d, %s ticket %02d" % [i + 1, plate.dish, plate.order]
			if filled else "Slot %d, empty" % (i + 1))
		if scanner:
			buttons[i].accessibility_name = "Slot 1, scanner"
		for state in ["normal", "hover", "pressed"]:
			var fill := Color(0.06, 0.05, 0.04, 0.80 if state == "normal" else 0.92) if (selected and filled) else Color(0, 0, 0, 0.65 if state == "normal" else 0.85)
			var style := UI.box(fill, edge, border)
			style.set_corner_radius_all(47)
			style.anti_aliasing = false
			buttons[i].add_theme_stylebox_override(state, style)


func _process(_delta: float) -> void:
	captions[0].text = "%ds" % ceili(Session.scanner_cooldown) if Session.scanner_cooldown > 0 else "Q"
