class_name DinerUI
extends RefCounted

const INK := Color("#2c2625")
const DARK := Color("#283735")
const TEAL := Color("#416e65")
const CREAM := Color("#fff0ca")
const AMBER := Color("#ffc66a")
const PAPER := Color("#f5dfaf")
const MUTED := Color("#bad2bc")
const NUMERAL_FONT = preload("res://assets/fonts/diner_digits.tres")
const ORDER_ACCENTS := [Color("#3d8f85"), Color("#e09f3e"), Color("#d95d39")]

static func ticket_slot_index(ticket: Dictionary) -> int:
	var booth_slot := int(ticket.get("slot", -1))
	return booth_slot if booth_slot >= 0 else maxi(0, int(ticket.get("id", 1)) - 1)

static func order_accent(slot_or_id: int) -> Color:
	return ORDER_ACCENTS[posmod(slot_or_id, ORDER_ACCENTS.size())]

static func order_accent_text(slot_or_id: int) -> Color:
	return INK if posmod(slot_or_id, ORDER_ACCENTS.size()) == 1 else Color("#fff8eb")

static func plate_slot_index(plate: Dictionary) -> int:
	if plate.has("slot"):
		return int(plate.slot)
	var order_id := int(plate.get("order", 0))
	if order_id > 0:
		for ticket in Session.orders.snapshot():
			if int(ticket.get("id", 0)) == order_id:
				return ticket_slot_index(ticket)
	return maxi(0, order_id - 1)

static func apply_numeral_font(node: Label) -> Label:
	node.add_theme_font_override("font", NUMERAL_FONT)
	return node

static func box(fill: Color, edge: Color, border := 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(border)
	style.set_corner_radius_all(4)
	return style

static func place(node: Control, parent: Control, bounds: Rect2) -> void:
	parent.add_child(node)
	node.position = bounds.position
	node.size = bounds.size

static func panel(parent: Control, bounds: Rect2, fill: Color, edge: Color) -> Panel:
	var node := Panel.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_stylebox_override("panel", box(fill, edge))
	place(node, parent, bounds)
	return node

static func label(parent: Control, value: String, bounds: Rect2, font_size := 16, color := CREAM) -> Label:
	var node := Label.new()
	node.text = value
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	place(node, parent, bounds)
	return node

static func button(parent: Control, value: String, bounds: Rect2, action: Callable) -> Button:
	var node := Button.new()
	node.text = value
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.add_theme_font_size_override("font_size", 15)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var fill: Color = {"normal": TEAL, "hover": Color("#598679"), "pressed": INK, "disabled": Color("#46433b"), "focus": Color.TRANSPARENT}[state]
		node.add_theme_stylebox_override(state, box(fill, AMBER if state in ["hover","focus"] else DARK))
	node.add_theme_color_override("font_color", CREAM)
	node.pressed.connect(action)
	place(node, parent, bounds)
	return node

static func texture(parent: Control, tex: Texture2D, bounds: Rect2) -> TextureRect:
	var node := TextureRect.new()
	node.texture = tex
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(node, parent, bounds)
	return node

static var _icons: Dictionary = {}

static func food(key: String) -> Texture2D:
	if not _icons.has(key):
		_icons[key] = load("res://assets/food/%s.png" % key)
	return _icons[key]

static func dish_icon(dish: String) -> Texture2D:
	return food({"Burger":"burger", "Fried Chicken":"golden", "Pizza":"pizza", "Banana":"banana"}[dish])

static func draw_service_bell(item: CanvasItem) -> void:
	var ink := Color("#292324")
	var highlight := Color("#f3cc6a")
	item.draw_rect(Rect2(-9, 2, 18, 4), Color("#21171359"))
	item.draw_rect(Rect2(-9, -1, 18, 5), ink)
	item.draw_rect(Rect2(-8, 0, 16, 3), Color("#4a3629"))
	item.draw_rect(Rect2(-7, 0, 14, 1), Color("#735643"))
	item.draw_rect(Rect2(-8, -7, 16, 7), ink)
	item.draw_rect(Rect2(-6, -9, 12, 2), ink)
	item.draw_rect(Rect2(-7, -6, 14, 5), Color("#9c6318"))
	item.draw_rect(Rect2(-6, -7, 12, 5), Color("#c98f24"))
	item.draw_rect(Rect2(-5, -8, 10, 2), Color("#c98f24"))
	item.draw_rect(Rect2(-4, -7, 3, 2), highlight)
	item.draw_rect(Rect2(-5, -5, 2, 2), highlight)
	item.draw_rect(Rect2(-3, -12, 6, 4), ink)
	item.draw_rect(Rect2(-2, -11, 4, 2), highlight)

static func appear(control: Control) -> void:
	control.modulate.a = 0
	control.create_tween().tween_property(control, "modulate:a", 1.0, 0.16)

static func press_motion(button: Button) -> void:
	button.button_down.connect(_press_edge.bind(button, true))
	button.button_up.connect(_press_edge.bind(button, false))
	button.visibility_changed.connect(func():
		if not button.is_visible_in_tree():
			button.scale = Vector2.ONE)

static func _press_edge(button: Button, pressed: bool) -> void:
	if button.has_meta("press_motion"):
		var previous: Tween = button.get_meta("press_motion")
		previous.kill()
	button.pivot_offset = button.size / 2.0
	var motion := button.create_tween()
	motion.tween_property(button, "scale", Vector2(0.982, 0.93) if pressed else Vector2.ONE, 0.08)
	button.set_meta("press_motion", motion)
