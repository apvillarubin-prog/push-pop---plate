extends "res://game/stations/station.gd"

const PIXEL_FX = preload("res://game/world/pixel_fx.gd")

var images: Array[TextureRect] = []
var oil: Array[Node2D] = []
var states: Array[Label] = []
var bar_fills: Array[ColorRect] = []
var track_widths: Array[float] = []
var coat_button: Button
var load_button: Button
var lift_button: Button
var count_label: Label
var ripple := 0.0


func build() -> void:
	ambience = Audio.station_ambience(self, "fryer_loop")
	rule_hint.text = "Lift each basket between %.1fs and %.1fs for golden chicken." % [job.fry_seconds, job.fry_seconds + job.gold_window]

	# Summary strip
	var summary := _box_panel(board, Rect2(0, 0, 1312, 88), C_PANEL_ALT, C_INK, 4)
	_text(summary, "FRYER QUEUE (FIFO)", Rect2(24, 0, 420, 88), FONT_BOLD, 24, C_INK)
	count_label = _text(summary, "", Rect2(460, 0, 828, 88), FONT_SEMIBOLD, 22, C_MUTED)
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	# Basket slots
	var count := job.batch_count
	var gap := 24.0
	var slot_w := (1312.0 - gap * (count - 1)) / float(count)
	var max_time := job.fry_seconds + job.gold_window

	for i in count:
		var sx := i * (slot_w + gap)
		var slot := _box_panel(board, Rect2(sx, 112, slot_w, 344), C_PANEL_ALT, C_INK, 4)

		var hdr := _box_panel(slot, Rect2(16, 16, slot_w - 32, 52), C_SECONDARY if i == 0 else C_DISABLED, C_INK, 4)
		var hdr_lbl := _text(hdr, "FRONT" if i == 0 else "POSITION %d" % (i + 1), Rect2(0, 0, slot_w - 32, 52), FONT_BOLD, 20, C_INK)
		hdr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

		var stage := _box_panel(slot, Rect2(16, 80, slot_w - 32, 148), C_BG_DARK, C_INK, 4)
		var img := _sprite(stage, UI.food("raw"), Rect2((slot_w - 32 - 120) * 0.5, 22, 120, 104))
		images.append(img)
		var bubbles := PIXEL_FX.attach(stage, img.position + Vector2(60, 92), "oil", 2.3, true)
		bubbles.hide()
		bubbles.set_process(false)
		oil.append(bubbles)

		var st := _text(slot, "Empty", Rect2(16, 236, slot_w - 32, 36), FONT_SEMIBOLD, 22, C_INK)
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		states.append(st)

		# Track + Fill + Gold target zone marker
		var track_w := slot_w - 32.0
		var track := _box_panel(slot, Rect2(16, 280, track_w, 28), C_RAIL, C_INK, 4)
		var inner_w := track_w - 16.0
		track_widths.append(inner_w)

		var fill := ColorRect.new()
		fill.position = Vector2(8, 8)
		fill.size = Vector2(0, 12)
		fill.color = C_ACCENT
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track.add_child(fill)
		bar_fills.append(fill)

		var gold_start := inner_w * (job.fry_seconds / max_time)
		var gold_mark := ColorRect.new()
		gold_mark.position = Vector2(16 + 8 + gold_start, 314)
		gold_mark.size = Vector2(inner_w - gold_start, 10)
		gold_mark.color = C_SECONDARY
		gold_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(gold_mark)

	# Action buttons
	coat_button = _action_button(board, "1  •  COAT", Rect2(0, 488, 416, 84), &"SecondaryButton", _coat)
	load_button = _action_button(board, "2  •  LOAD BASKET", Rect2(448, 488, 416, 84), &"SecondaryButton", _load)
	lift_button = _action_button(board, "3  •  LIFT FRONT", Rect2(896, 488, 416, 84), &"PrimaryButton", _lift)

	coat_button.focus_neighbor_left = coat_button.get_path_to(lift_button)
	coat_button.focus_neighbor_right = coat_button.get_path_to(load_button)
	load_button.focus_neighbor_left = load_button.get_path_to(coat_button)
	load_button.focus_neighbor_right = load_button.get_path_to(lift_button)
	lift_button.focus_neighbor_left = lift_button.get_path_to(load_button)
	lift_button.focus_neighbor_right = lift_button.get_path_to(coat_button)

	coat_button.grab_focus()
	feedback.text = "Coat, load at the back, then lift the oldest basket."


func _coat() -> void:
	if job.coat():
		say("Chicken coated. Load a basket when ready.")


func _load() -> void:
	if job.load_basket(Session.clock):
		say("Basket %d joined the back." % job.loaded, "basket_clink")


func _lift() -> void:
	var result := job.lift(Session.clock)
	if result != "":
		PIXEL_FX.attach(images[0].get_parent(), images[0].position + Vector2(60, 58), "steam", 2.8)
		say("Basket %d lifted  •  %s" % [job.lifted, result], "basket_lift" if result == "Golden" else "error")


func refresh(delta: float) -> void:
	ripple += delta * 8.0
	var baskets := job.baskets.snapshot()
	_set_ambience(not baskets.is_empty() and not job.finished)
	var max_time := job.fry_seconds + job.gold_window

	for i in images.size():
		images[i].visible = i < baskets.size()
		oil[i].visible = i < baskets.size() and not job.finished
		oil[i].set_process(oil[i].visible)
		if i >= baskets.size():
			states[i].text = "Empty"
			states[i].add_theme_color_override("font_color", C_MUTED)
			bar_fills[i].size.x = 0.0
			continue
		var basket: Dictionary = baskets[i]
		var age: float = Session.clock - basket.since
		var state := job.cooking_state(basket, Session.clock)
		var key: String = {"Undercooked": "raw", "Golden": "golden", "Burnt": "burnt"}[state]
		images[i].texture = UI.food(key)
		images[i].position.y = 22.0 + roundf(sin(ripple + i) * 3.0)
		states[i].text = "%s  •  %.1fs" % [state, age]
		states[i].add_theme_color_override("font_color", C_DANGER if state == "Burnt" else (C_ACCENT if state == "Golden" else C_INK))
		var ratio := clampf(age / max_time, 0.0, 1.0)
		bar_fills[i].size.x = roundf(track_widths[i] * ratio)
		bar_fills[i].color = C_DANGER if state == "Burnt" else (C_SECONDARY if state == "Golden" else C_ACCENT)

	coat_button.disabled = job.coated + job.loaded >= job.batch_count
	load_button.disabled = job.coated == 0
	lift_button.disabled = job.baskets.is_empty()
	count_label.text = "%d COATED  •  %d/%d LIFTED" % [job.coated, job.lifted, job.batch_count]


func _input(event: InputEvent) -> void:
	super._input(event)
	if event.is_action_pressed("serve_plate") and not lift_button.disabled:
		_lift()
		get_viewport().set_input_as_handled()
