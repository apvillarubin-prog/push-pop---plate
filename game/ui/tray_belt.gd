extends Control

signal scan_requested
signal bell_requested
signal interact_requested

const UI = preload("res://game/ui/style.gd")
const FONT_BOLD = preload("res://assets/fonts/PixelifySans-Bold.ttf")

const SCANNER_SIZE := Vector2(110, 112)
const SLOT_SIZE := Vector2(72, 75)
const GAP := 6.0
const INVENTORY_ORIGIN := Vector2(28, 198)
const TRAY_X := INVENTORY_ORIGIN.x + SCANNER_SIZE.x + 10.0
const TRAY_INSET := 8.0
const TRAY_WIDTH := TRAY_INSET * 2 + SLOT_SIZE.x * Session.TRAY_SIZE + GAP * (Session.TRAY_SIZE - 1)
const WIDTH := TRAY_X + TRAY_WIDTH + INVENTORY_ORIGIN.x
const HEIGHT := 334.0
const RIGHT_INSET := 8.0
const METER_WIDTH := SCANNER_SIZE.x - 26.0
const RIM := Color("#694a38")
const WOOD := Color("#392a24")
const EMPTY := Color("#2e2420")
const MINT := Color("#a9e4bf")

var buttons: Array[Button] = []
var keys: Array[Label] = []
var icons: Array[TextureRect] = []
var captions: Array[Label] = []
var can_select: Callable
var bell_button: Button

var _keycaps: Array[Panel] = []
var _ticket_chips: Array[Panel] = []
var _empty_wells: Array[Panel] = []
var _selected_dish: Label
var _plate_count: Label
var _scanner_meter: ColorRect
var _bell_action: Label
var _bell_status: Label
var _bell_bonus: Label
var _use_button: Button
var _touch_mode := false
var _in_kitchen := false
var _touch_targets: Array[Button] = []
var _touch_id := -1
var _touch_button: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_right = -RIGHT_INSET
	offset_left = offset_right - WIDTH
	offset_bottom = -Display.EXTRA_HEIGHT * Display.ART_SCALE - 6.0
	offset_top = offset_bottom - HEIGHT
	_build_counter()
	_build_scanner()
	_build_tray()
	_touch_targets.assign([bell_button, _use_button] + buttons)
	Session.inventory_changed.connect(sync)
	visibility_changed.connect(_clear_touch)
	sync()


func _build_counter() -> void:
	var back := UI.panel(self, Rect2(0, 0, WIDTH, HEIGHT), UI.DARK, UI.INK)
	var frame := _frame(UI.DARK, UI.INK, 4, 4)
	frame.set_corner_radius_all(0)
	back.add_theme_stylebox_override("panel", frame)
	UI.panel(back, Rect2(7, 7, WIDTH - 14, HEIGHT - 14), Color.TRANSPARENT, UI.TEAL)
	UI.panel(back, Rect2(12, 12, WIDTH - 24, 53), Color("#36534b"), Color("#36534b"))
	var title := _label(back, "SERVICE COUNTER", Rect2(28, 12, 266, 53), 25, UI.CREAM)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	UI.panel(back, Rect2(28, 185, WIDTH - 56, 3), UI.TEAL, UI.TEAL)

	var bell_bounds := Rect2(28, 78, WIDTH - 56, 94)
	bell_button = UI.button(self, "", bell_bounds, bell_requested.emit)
	bell_button.name = "CashierBell"
	bell_button.focus_mode = Control.FOCUS_NONE
	bell_button.accessibility_name = "Ring cashier bell"
	bell_button.add_theme_stylebox_override("normal", _frame(Color("#f3d89a"), UI.INK, 3))
	bell_button.add_theme_stylebox_override("hover", _frame(UI.CREAM, UI.AMBER, 3))
	bell_button.add_theme_stylebox_override("pressed", _frame(UI.AMBER, UI.INK, 3))
	bell_button.add_theme_stylebox_override("disabled", _frame(Color("#3c4c44"), UI.INK, 3))
	var icon_well := UI.panel(bell_button, Rect2(11, 10, 76, 74), WOOD, UI.INK)
	var bell_icon := Node2D.new()
	bell_icon.position = Vector2(38, 46)
	bell_icon.scale = Vector2(3, 3)
	bell_icon.draw.connect(UI.draw_service_bell.bind(bell_icon))
	icon_well.add_child(bell_icon)
	_bell_action = _label(bell_button, "RING BELL", Rect2(101, 12, 154, 34), 25, UI.INK)
	_bell_action.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_bell_status = _label(bell_button, "", Rect2(101, 46, 250, 30), 20, UI.INK)
	_bell_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var reward := UI.panel(bell_button, Rect2(bell_bounds.size.x - 95, 14, 82, 26), RIM, UI.INK)
	_bell_bonus = _label(reward, "", Rect2(0, 0, 82, 26), 16, UI.CREAM)
	set_bell_status("Bell unavailable")

	_use_button = UI.button(self, "USE", Rect2(WIDTH - 111, 16, 91, 45), interact_requested.emit)
	_use_button.focus_mode = Control.FOCUS_NONE
	_use_button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_use_button.accessibility_name = "Interact"
	_use_button.add_theme_font_size_override("font_size", 23)
	_use_button.hide()

func set_bell_bonus(points: int) -> void:
	_bell_bonus.text = "+%d PTS" % points


func set_bell_status(block_reason: String) -> void:
	var ready := block_reason.is_empty()
	var status := "Call the next guest" if ready else block_reason
	if _bell_status.text == status:
		return
	bell_button.disabled = not ready
	var ink := UI.INK if ready else UI.CREAM
	_bell_action.add_theme_color_override("font_color", ink)
	_bell_status.add_theme_color_override("font_color", ink)
	_bell_status.text = status


func _build_scanner() -> void:
	var button := _add_slot(Rect2(INVENTORY_ORIGIN, SCANNER_SIZE), 0)
	button.accessibility_name = "Slot 1, spill scanner"
	_label(button, "SCANNER", Rect2(30, 5, 75, 24), 16, UI.CREAM)
	icons.append(UI.texture(button, _scanner_icon(), Rect2(31, 28, 48, 47)))
	captions.append(_label(button, "", Rect2(4, 75, SCANNER_SIZE.x - 8, 22), 17, MINT))
	var track := UI.panel(button, Rect2(11, 97, METER_WIDTH + 4, 8), UI.DARK, UI.INK)
	_scanner_meter = ColorRect.new()
	_scanner_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_scanner_meter, track, Rect2(2, 2, METER_WIDTH, 4))


func _build_tray() -> void:
	var tray := UI.panel(self, Rect2(TRAY_X, INVENTORY_ORIGIN.y, TRAY_WIDTH, SCANNER_SIZE.y), WOOD, UI.INK)
	tray.add_theme_stylebox_override("panel", _frame(WOOD, UI.INK, 3, 5))
	UI.panel(tray, Rect2(4, 4, TRAY_WIDTH - 8, 26), RIM, RIM)
	_label(tray, "TRAY", Rect2(8, 4, 45, 26), 17, UI.CREAM)
	_selected_dish = _label(tray, "", Rect2(55, 4, TRAY_WIDTH - 104, 26), 17, UI.CREAM)
	_plate_count = UI.apply_numeral_font(_label(tray, "", Rect2(TRAY_WIDTH - 46, 4, 38, 26), 17, UI.CREAM))
	_plate_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	for i in Session.TRAY_SIZE:
		var x := TRAY_X + TRAY_INSET + i * (SLOT_SIZE.x + GAP)
		var button := _add_slot(Rect2(Vector2(x, INVENTORY_ORIGIN.y + 30), SLOT_SIZE), i + 1)
		var well := UI.panel(button, Rect2(15, 29, 42, 23), EMPTY, Color("#5d473d"))
		UI.panel(well, Rect2(6, 6, 30, 11), EMPTY, Color("#493830"))
		_empty_wells.append(well)
		icons.append(UI.texture(button, null, Rect2(20, 6, 48, 45)))
		var chip := UI.panel(button, Rect2(11, 51, 50, 20), UI.PAPER, UI.INK)
		_ticket_chips.append(chip)
		captions.append(UI.apply_numeral_font(_label(chip, "", Rect2(0, 0, 50, 20), 17, UI.INK)))


func _add_slot(bounds: Rect2, index: int) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(_press_slot.bind(index))
	UI.place(button, self, bounds)
	buttons.append(button)
	var keycap := UI.panel(button, Rect2(5, 7, 22, 20), RIM, UI.INK)
	_keycaps.append(keycap)
	keys.append(UI.apply_numeral_font(_label(keycap, str(index + 1), Rect2(0, 0, 22, 20), 16, UI.CREAM)))
	return button


func _label(parent: Control, value: String, bounds: Rect2, font_size: int, color: Color) -> Label:
	var label := UI.label(parent, value, bounds, font_size, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", FONT_BOLD)
	return label


func _frame(fill: Color, edge: Color, width: int, shadow: int = 0) -> StyleBoxFlat:
	var style := UI.box(fill, edge, width)
	style.anti_aliasing = false
	style.shadow_color = Color("#211713bb")
	style.shadow_size = shadow
	style.shadow_offset = Vector2(0, 3)
	return style


func _style_slot(index: int, fill: Color, edge: Color, selected: bool) -> void:
	var rim := UI.AMBER if selected else edge
	var button := buttons[index]
	button.add_theme_stylebox_override("normal", _frame(fill, rim, 3))
	button.add_theme_stylebox_override("hover", _frame(fill.lightened(0.11), UI.AMBER, 3))
	button.add_theme_stylebox_override("pressed", _frame(fill.darkened(0.14), UI.AMBER, 3))
	_keycaps[index].add_theme_stylebox_override("panel", _frame(UI.AMBER if selected else WOOD, UI.INK, 2))
	keys[index].add_theme_color_override("font_color", UI.INK if selected else UI.CREAM)


func _input(event: InputEvent) -> void:
	if not event is InputEventScreenTouch or not is_visible_in_tree():
		return
	var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
	if event.pressed and _touch_id == -1 and _selection_allowed():
		for button in _touch_targets:
			if button.visible and not button.disabled and button.get_rect().has_point(point):
				_touch_id = event.index
				_touch_button = button
				if button.action_mode == BaseButton.ACTION_MODE_BUTTON_PRESS:
					button.pressed.emit()
				get_viewport().set_input_as_handled()
				return
	elif not event.pressed and _touch_id == event.index:
		var button := _touch_button
		_clear_touch()
		get_viewport().set_input_as_handled()
		if not event.canceled and button.visible and not button.disabled and _selection_allowed() \
				and button.action_mode == BaseButton.ACTION_MODE_BUTTON_RELEASE and button.get_rect().has_point(point):
			button.pressed.emit()


func _selection_allowed() -> bool:
	return not can_select.is_valid() or can_select.call()


func _press_slot(index: int) -> void:
	if not _selection_allowed():
		return
	var slot := index + Session.SCANNER_SLOT
	var already_selected := Session.selected_slot == slot
	if Session.select_slot(slot) and slot == Session.SCANNER_SLOT and already_selected:
		scan_requested.emit()


func _clear_touch() -> void:
	_touch_id = -1
	_touch_button = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_clear_touch()


func set_touch_mode(enabled: bool) -> void:
	_touch_mode = enabled
	_use_button.visible = enabled
	_update_scanner()


func set_kitchen(enabled: bool) -> void:
	_in_kitchen = enabled
	_update_scanner()


func sync() -> void:
	var scanner_selected := Session.selected_slot == Session.SCANNER_SLOT
	_style_slot(0, UI.TEAL if scanner_selected else UI.DARK, UI.TEAL, scanner_selected)
	_plate_count.text = "%d/%d" % [Session.carried_plate_count(), Session.TRAY_SIZE]
	_selected_dish.text = String(Session.hand.get("dish", "")).to_upper()
	for i in Session.TRAY_SIZE:
		var index := i + 1
		var plate: Dictionary = Session.tray[i]
		var filled := not plate.is_empty()
		var selected := i == Session.selected_slot
		_empty_wells[i].visible = not filled
		icons[index].texture = UI.dish_icon(plate.dish) if filled else null
		captions[index].text = "#%02d" % plate.order if filled else ""
		_ticket_chips[i].visible = filled
		var fill := EMPTY
		var edge := RIM
		if filled:
			var accent := UI.order_accent(UI.plate_slot_index(plate))
			_ticket_chips[i].add_theme_stylebox_override("panel", _frame(accent.lerp(UI.CREAM, 0.35), UI.INK, 2))
			fill = UI.PAPER if selected else Color("#484037")
			edge = accent.darkened(0.22)
		elif selected:
			fill = WOOD
		_style_slot(index, fill, edge, selected)
		buttons[index].accessibility_name = ("Slot %d, %s ticket %02d" % [index + 1, plate.dish, plate.order]
			if filled else "Slot %d, empty" % (index + 1))
	_update_scanner()


func _process(_delta: float) -> void:
	_update_scanner()


func _update_scanner() -> void:
	var remaining := Session.scanner_cooldown
	var caption := "EQUIP"
	if _in_kitchen:
		caption = "DINER ONLY"
	elif remaining > 0.0:
		caption = "%ds" % ceili(remaining)
	elif Session.selected_slot == Session.SCANNER_SLOT:
		caption = "TAP TO SCAN" if _touch_mode else "CLICK TO SCAN"
	captions[0].text = caption
	var charge := clampf(1.0 - remaining / Session.SCANNER_RECHARGE_SECONDS, 0.0, 1.0)
	_scanner_meter.size.x = 0.0 if _in_kitchen else roundf(charge * METER_WIDTH)
	_scanner_meter.color = UI.AMBER if remaining > 0.0 else MINT
	icons[0].modulate = Color("#96ad9f") if _in_kitchen else Color.WHITE


func _scanner_icon() -> ImageTexture:
	var pixels := [
		"......ii....",
		"......ig....",
		"..iiiiiii...",
		".ittttttti..",
		".itdddditi..",
		".itdmdmiti..",
		".itdmmmiti..",
		".itdddditi..",
		".ittttttti..",
		".ithhtgtti..",
		".ittttttti..",
		"..iiiiiii...",
	]
	var colors := {
		"i": UI.INK, "t": Color("#579584"), "d": UI.DARK,
		"m": MINT, "h": UI.CREAM, "g": UI.AMBER,
	}
	var image := Image.create_empty(12, pixels.size(), false, Image.FORMAT_RGBA8)
	for y in pixels.size():
		for x in pixels[y].length():
			if colors.has(pixels[y][x]):
				image.set_pixel(x, y, colors[pixels[y][x]])
	return ImageTexture.create_from_image(image)
