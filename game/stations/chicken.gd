extends "res://game/stations/station.gd"

signal golden_piece_lifted(piece: int)

const PIXEL_FX = preload("res://game/world/pixel_fx.gd")

var images: Array[TextureRect] = []
var oil: Array[Node2D] = []
var states: Array[Label] = []
const BAR_WIDTH := 780.0
const METER_SECONDS := 10.0

var cursor: Panel
var raw_zone: Panel
var golden_zone: Panel
var burnt_zone: Panel
var doneness: Label
var discard_button: Button
var coat_button: Button
var load_button: Button
var lift_button: Button
var count_label: Label
var ripple := 0.0
var front_handle: ColorRect


func build() -> void:
	rule_hint.text = "Lift in gold. Discard bad pieces and load a replacement."

	# Summary strip
	var summary := _box_panel(board, Rect2(0, 0, 1312, 88), C_PANEL_ALT, C_INK, 4)
	_text(summary, "FRYER BASKETS • OLDEST FIRST", Rect2(24, 0, 520, 88), FONT_BOLD, 24, C_INK)
	count_label = _text(summary, "", Rect2(460, 0, 828, 88), UI.NUMERAL_FONT, 22, C_MUTED)
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	# Basket slots
	var count := job.batch_count
	var gap := 24.0
	var slot_w := (1312.0 - gap * (count - 1)) / float(count)

	for i in count:
		var sx := i * (slot_w + gap)
		var slot := _box_panel(board, Rect2(sx, 112, slot_w, 280), C_PANEL_ALT, C_INK, 4)

		var hdr := _box_panel(slot, Rect2(16, 16, slot_w - 32, 52), C_SECONDARY if i == 0 else C_DISABLED, C_INK, 4)
		var hdr_lbl := _text(hdr, "FRONT" if i == 0 else "POSITION %d" % (i + 1), Rect2(0, 0, slot_w - 32, 52), FONT_BOLD, 20, C_INK)
		hdr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

		var stage := _box_panel(slot, Rect2(16, 80, slot_w - 32, 148), C_BG_DARK, C_INK, 4)
		var img := _sprite(stage, UI.food("raw"), Rect2((slot_w - 32 - 120) * 0.5, 22, 120, 104))
		images.append(img)
		if i == 0:
			front_handle = ColorRect.new()
			front_handle.position = img.position + Vector2(45, 17)
			front_handle.size = Vector2(30, 5)
			front_handle.mouse_filter = Control.MOUSE_FILTER_IGNORE
			stage.add_child(front_handle)
		var bubbles := PIXEL_FX.attach(stage, img.position + Vector2(60, 92), "oil", 2.3, true)
		bubbles.hide()
		bubbles.set_process(false)
		oil.append(bubbles)

		var st := _text(slot, "Empty", Rect2(16, 236, slot_w - 32, 36), UI.NUMERAL_FONT, 22, C_INK)
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		states.append(st)

	var meter := _box_panel(board, Rect2(0, 408, 1312, 78), C_PANEL, C_INK)
	var track := _box_panel(meter, Rect2(24, 24, BAR_WIDTH + 8, 34), C_INK, C_INK)
	raw_zone = _box_panel(track, Rect2(4, 4, BAR_WIDTH, 26), Color.WHITE, Color.WHITE, 0)
	golden_zone = _box_panel(track, Rect2(4, 4, 0, 26), C_SECONDARY, C_SECONDARY, 0)
	burnt_zone = _box_panel(track, Rect2(4, 4, 0, 26), Color.BLACK, Color.BLACK, 0)
	cursor = _box_panel(track, Rect2(0, -5, 9, 44), Color("e94941"), Color("fef0d0"), 2)
	cursor.hide()
	doneness = _text(meter, "FRONT BASKET EMPTY", Rect2(845, 0, 440, 78), FONT_BOLD, 24, C_INK)

	coat_button = _action_button(board, "COAT", Rect2(0, 502, 310, 74), &"SecondaryButton", _coat)
	load_button = _action_button(board, "LOAD BASKET", Rect2(334, 502, 310, 74), &"SecondaryButton", _load)
	lift_button = _action_button(board, "LIFT FRONT", Rect2(668, 502, 310, 74), &"PrimaryButton", _lift)
	discard_button = _action_button(board, "DISCARD & RETRY", Rect2(1002, 502, 310, 74), &"SecondaryButton", _discard)

	coat_button.grab_focus()
	feedback.text = "Coat, load at the back, then lift the oldest basket."


func _coat() -> void:
	if job.coat():
		say("Chicken coated. Load a basket when ready.")


func _load() -> void:
	if job.load_basket(Session.clock):
		say("Basket %d joined the back." % job.loaded, "basket_clink")


func _lift() -> void:
	var piece: int = job.current_piece
	var result := job.lift(Session.clock)
	if result != "":
		PIXEL_FX.attach(images[0].get_parent(), images[0].position + Vector2(60, 58), "steam", 2.8)
		if result == "Golden":
			golden_piece_lifted.emit(piece)
			say("Golden piece saved.", "basket_lift")
		else:
			say("%s — discard this piece to retry." % result.to_upper(), "error")
		refresh(0.0)


func _discard() -> void:
	if job.discard_piece(Session.clock):
		say("Piece discarded. Coat and load a replacement.")
		refresh(0.0)


func _meter_span() -> float:
	return METER_SECONDS


func refresh(delta: float) -> void:
	ripple += delta * 8.0
	var golden_x := BAR_WIDTH * job.fry_seconds / _meter_span()
	var burnt_x := BAR_WIDTH * (job.fry_seconds + job.gold_window) / _meter_span()
	raw_zone.size.x = golden_x
	golden_zone.position.x = 4.0 + golden_x
	golden_zone.size.x = burnt_x - golden_x
	burnt_zone.position.x = 4.0 + burnt_x
	burnt_zone.size.x = BAR_WIDTH - burnt_x
	var baskets := job.baskets.snapshot()
	front_handle.visible = not baskets.is_empty()
	if job.take_golden_cue(Session.clock):
		Audio.cue("golden_sizzle")

	for i in images.size():
		images[i].visible = i < baskets.size()
		oil[i].visible = i < baskets.size() and not job.finished
		oil[i].set_process(oil[i].visible)
		if i >= baskets.size():
			states[i].text = "Empty"
			states[i].add_theme_color_override("font_color", C_MUTED)
			continue
		var basket: Dictionary = baskets[i]
		var age: float = Session.clock - basket.since if basket.since >= 0.0 else 0.0
		var state := job.cooking_state(basket, Session.clock)
		var key: String = {"Queued": "raw", "Undercooked": "raw", "Golden": "golden", "Burnt": "burnt"}[state]
		images[i].texture = UI.food(key)
		images[i].position.y = 22.0 + roundf(sin(ripple + i) * 3.0)
		var lift_ready := i == 0 and state == "Golden"
		states[i].text = "%s  •  %.1fs" % ["LIFT" if lift_ready else state, age] if state != "Queued" else "Queued"
		if i == 0:
			front_handle.position.y = images[i].position.y + 17.0
			front_handle.color = C_SECONDARY if lift_ready else C_ACCENT
		states[i].add_theme_color_override("font_color", C_DANGER if state == "Burnt" else (C_ACCENT if state == "Golden" else C_INK))
		if i == 0:
			cursor.position.x = clampf(age / _meter_span(), 0.0, 1.0) * BAR_WIDTH - 0.5
			doneness.text = "GOLDEN — LIFT" if lift_ready else state.to_upper()

	cursor.visible = not baskets.is_empty()
	if baskets.is_empty():
		doneness.text = "FRONT BASKET EMPTY"
	coat_button.disabled = not job.can_coat()
	load_button.disabled = job.coated == 0
	lift_button.disabled = job.baskets.is_empty() or not job.rejected_piece.is_empty()
	discard_button.disabled = not job.can_discard_piece(Session.clock)
	var piece: int = job.batch_count if job.finished else job.current_piece + 1
	count_label.text = "%d coated  ·  Piece %d/%d  ·  %d golden" % [job.coated, piece, job.batch_count, job.golden_pieces]



func _input(event: InputEvent) -> void:
	super._input(event)
	if event.is_action_pressed("serve_plate") and not lift_button.disabled:
		_lift()
		get_viewport().set_input_as_handled()
