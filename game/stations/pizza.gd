extends "res://game/stations/station.gd"

signal bake_started

var was_baking := false

var lane: Panel
var belt_items: Array[Control] = []
var ingredients: Array[Button] = []
var recipe_title: Label
var recipe_detail: Label
var bake_button: Button
var oven_fill: ColorRect
var oven_label: Label
var slots: Array[Vector2] = []
var held_bins := {}
var preview := PackedInt32Array()
var preview_left := 0.0
var sliding := false
var retry_message: Tween

const OVEN_TRACK_INNER_W := 320.0
const WRONG_TOPPING := "Wrong topping — retry this pizza."


func build() -> void:
	was_baking = job.oven_left > 0.0
	job.reset_bin_timer()
	rule_hint.text = "Match the front pizza's toppings, then send it into the oven."

	# Top Conveyor Belt (FIFO)
	var belt_panel := _box_panel(board, Rect2(0, 0, 1312, 232), C_PANEL_ALT, C_INK, 4)
	_text(belt_panel, "PIZZA BELT • FRONT DOUGH FIRST", Rect2(24, 14, 520, 32), FONT_BOLD, 20, C_INK)
	lane = _box_panel(belt_panel, Rect2(24, 52, 1264, 160), C_BG_DARK, C_INK, 4)
	lane.clip_contents = true

	# Bottom Left: Target Recipe + Topping Push Tray
	var left_panel := _box_panel(board, Rect2(0, 256, 868, 340), C_PANEL_ALT, C_INK, 4)
	recipe_title = _text(left_panel, "TARGET PIZZA ORDER", Rect2(24, 16, 820, 36), FONT_BOLD, 24, C_INK)
	recipe_detail = _text(left_panel, "", Rect2(24, 56, 820, 44), FONT_SEMIBOLD, 20, C_MUTED)
	recipe_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_text(left_panel, "TOPPING TRAY", Rect2(24, 114, 300, 28), FONT_BOLD, 18, C_INK)
	for i in Job.TOPPINGS.size():
		var ingredient: String = Job.TOPPINGS[i]
		var bx := 24.0 + (i % 3) * 280.0
		var by := 152.0 + int(i / 3) * 86.0
		var btn := _action_button(left_panel, ingredient, Rect2(bx, by, 260, 68), &"SecondaryButton", toggle.bind(ingredient))
		btn.icon = UI.food("tomato" if ingredient == "Tomato sauce" else ingredient.to_lower())
		btn.add_theme_constant_override("icon_max_width", 42)
		btn.button_down.connect(func(): held_bins[ingredient] = true)
		btn.button_up.connect(func(): held_bins.erase(ingredient))
		slots.append(Vector2(bx, by))
		ingredients.append(btn)
	for slot in job.bin_order.size():
		ingredients[job.bin_order[slot]].position = slots[slot]

	# Bottom Right: Oven Panel
	var oven_panel := _box_panel(board, Rect2(892, 256, 420, 340), C_PANEL_ALT, C_INK, 4)
	_text(oven_panel, "OVEN", Rect2(24, 16, 372, 36), FONT_BOLD, 26, C_INK)
	_text(oven_panel, "Bake front dough after topping.", Rect2(24, 56, 372, 32), FONT_REGULAR, 18, C_MUTED)

	var oven_track := _box_panel(oven_panel, Rect2(24, 108, 372, 32), C_RAIL, C_INK, 4)
	oven_fill = ColorRect.new()
	oven_fill.position = Vector2(8, 8)
	oven_fill.size = Vector2(0, 16)
	oven_fill.color = C_SECONDARY
	oven_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	oven_track.add_child(oven_fill)

	oven_label = _text(oven_panel, "", Rect2(24, 152, 372, 48), UI.NUMERAL_FONT, 20, C_INK)
	oven_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	bake_button = _action_button(oven_panel, "BAKE FRONT", Rect2(24, 232, 372, 80), &"PrimaryButton", bake)

	rebuild_belt(false)
	ingredients[0].grab_focus()
	feedback.text = "Match the front ticket to send it into the oven."


func rebuild_belt(advance: bool) -> void:
	for item in belt_items:
		item.queue_free()
	belt_items.clear()

	var doughs := job.belt.snapshot()
	for i in doughs.size():
		var pizza: Dictionary = doughs[i]
		var group := Control.new()
		group.mouse_filter = Control.MOUSE_FILTER_IGNORE
		group.position = Vector2(i * 416.0 + 16.0, 8.0)
		group.size = Vector2(400.0, 144.0)
		lane.add_child(group)
		belt_items.append(group)

		var tag := _text(group, ("FRONT  •  " if i == 0 else "") + pizza.recipe,
			Rect2(0, 4, 400, 28), FONT_BOLD if i == 0 else FONT_REGULAR, 18, C_SECONDARY if i == 0 else C_MUTED)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

		_sprite(group, UI.food("dough"), Rect2(110, 34, 180, 102))
		for ingredient in Job.TOPPINGS:
			if ingredient in pizza.added:
				_sprite(group, UI.food("tomato" if ingredient == "Tomato sauce" else ingredient.to_lower()), Rect2(110, 34, 180, 102))

		if advance:
			group.position.x += 416.0
			group.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(group, "position:x", float(i * 416.0 + 16.0), 0.24)

	if not job.belt.is_empty():
		var front: Dictionary = job.belt.front()
		recipe_title.text = "Segment %d/%d · %s" % [front.segment + 1, job.recipes.size(), Job.topping_summary(job.pizza_toppings)]
		recipe_detail.text = ""
		for i in ingredients.size():
			var count: int = front.added.count(Job.TOPPINGS[i])
			var active_top := count > 0
			ingredients[i].text = Job.TOPPINGS[i] + (" ×%d" % count if active_top else "")
			ingredients[i].theme_type_variation = &"PrimaryButton" if active_top else &"SecondaryButton"
	else:
		recipe_title.text = "IN THE OVEN"
		recipe_detail.text = "The last pizza is baking."
		for i in ingredients.size():
			ingredients[i].text = Job.TOPPINGS[i]
			ingredients[i].theme_type_variation = &"SecondaryButton"


func toggle(ingredient: String) -> void:
	if sliding:
		return
	match job.toggle_topping(ingredient):
		"updated":
			rebuild_belt(false)
			say("Toppings updated.", "topping_tap")
		"reset":
			rebuild_belt(false)
			say(WRONG_TOPPING, "error")
			if retry_message:
				retry_message.kill()
			retry_message = create_tween()
			retry_message.tween_interval(1.5)
			retry_message.tween_callback(func():
				if feedback.text == WRONG_TOPPING:
					feedback.text = "Match the front recipe.")


func bake() -> void:
	if job.bake_front():
		was_baking = true
		bake_started.emit()
		rebuild_belt(true)
		if job.belt.is_empty() and not preview.is_empty():
			_clear_bin_preview()
			job.reset_bin_timer()
		feedback.text = "Recipe matched. Baking " + job.baking + "."
	else:
		say("Check the recipe. Add missing toppings or remove extras.", "error")


func _update_bins(delta: float) -> void:
	if sliding:
		return
	if preview.is_empty():
		preview = job.advance_bins(delta, not held_bins.is_empty())
		if preview.is_empty():
			return
		preview_left = 0.5
		for slot in preview:
			ingredients[job.bin_order[slot]].self_modulate = C_SECONDARY
		return
	preview_left -= delta
	if preview_left > 0.0 or not held_bins.is_empty():
		return
	var moving_slots := preview
	_clear_bin_preview()
	if not job.commit_bin_swap():
		return
	sliding = true
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for slot in moving_slots:
		var bin := ingredients[job.bin_order[slot]]
		bin.z_index = 1
		var lift := -30.0 if slot == moving_slots[0] else 30.0
		var middle := (bin.position + slots[slot]) * 0.5 + Vector2(0, lift)
		tween.tween_property(bin, "position", middle, 0.17)
		tween.tween_property(bin, "position", slots[slot], 0.17).set_delay(0.17)
	tween.finished.connect(func():
		sliding = false
		for slot in moving_slots:
			var bin := ingredients[job.bin_order[slot]]
			bin.z_index = 0
		for bin in ingredients:
			bin.disabled = job.belt.is_empty())


func _clear_bin_preview() -> void:
	for slot in preview:
		ingredients[job.bin_order[slot]].self_modulate = Color.WHITE
	preview = PackedInt32Array()


func refresh(delta: float) -> void:
	_update_bins(delta)
	var baking_now := job.oven_left > 0.0
	if was_baking and not baking_now and not job.finished:
		Audio.cue("station_ready")
	was_baking = baking_now
	bake_button.disabled = job.oven_left > 0 or job.belt.is_empty()
	for button in ingredients:
		button.disabled = sliding or job.belt.is_empty()
	var progress := (job.bake_seconds - job.oven_left) / maxf(0.001, job.bake_seconds) if job.oven_left > 0 else 0.0
	oven_fill.size.x = roundf(356.0 * clampf(progress, 0.0, 1.0))
	oven_label.text = "%d/%d baked  •  " % [job.baked, job.recipes.size()] + ("Oven ready" if job.oven_left <= 0 else "%s baking (%.1fs)" % [job.baking, job.oven_left])


func _input(event: InputEvent) -> void:
	super._input(event)
	if event.is_action_pressed("serve_plate") and not bake_button.disabled:
		bake()
		get_viewport().set_input_as_handled()
