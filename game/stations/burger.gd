extends "res://game/stations/station.gd"

const TEXTURES := ["top_bun", "lettuce", "patty", "base_bun"]
const NAMES := ["Prep A", "Prep B", "Plate C"]

var chosen := -1
var controls: Array[Button] = []
var headers: Array[Panel] = []
var header_labels: Array[Label] = []
var empty_labels: Array[Label] = []
var pictures: Array[Control] = []
var moving := false


func build() -> void:
	rule_hint.text = "Move the top layer onto an empty platform or a larger layer."

	# Recipe Strip
	var recipe_strip := _box_panel(board, Rect2(0, 0, 1312, 112), C_PANEL_ALT, C_INK, 4)
	_text(recipe_strip, "Plate C recipe", Rect2(24, 18, 260, 36), FONT_SEMIBOLD, 26, C_INK)
	_text(recipe_strip, "Bottom to top", Rect2(24, 58, 260, 28), FONT_REGULAR, 18, C_MUTED)

	var chip_x := 312.0
	for layer in job.goal:
		var chip := _box_panel(recipe_strip, Rect2(chip_x, 26, 224, 60), C_PANEL, C_INK, 4)
		_sprite(chip, UI.food(TEXTURES[layer]), Rect2(14, 10, 56, 40))
		_text(chip, Job.LAYERS[layer], Rect2(80, 0, 134, 60), FONT_REGULAR, 20, C_INK)
		chip_x += 242.0

	# Three Platform Columns (Prep A, Prep B, Plate C)
	for i in 3:
		var col_x := i * 448.0
		var col := _box_panel(board, Rect2(col_x, 136, 416, 460), C_PANEL_ALT, C_INK, 4)

		var hdr := _box_panel(col, Rect2(20, 20, 376, 60), C_SECONDARY if i == 2 else C_DISABLED, C_INK, 4)
		var hdr_lbl := _text(hdr, NAMES[i], Rect2(0, 0, 376, 60), FONT_SEMIBOLD, 26, C_INK)
		hdr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		headers.append(hdr)
		header_labels.append(hdr_lbl)

		var stage := _box_panel(col, Rect2(20, 96, 376, 252), C_BG_DARK, C_INK, 4)
		var base_line := ColorRect.new()
		base_line.position = Vector2(24, 218)
		base_line.size = Vector2(328, 6)
		base_line.color = C_MUTED
		base_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(base_line)

		var empty_lbl := _text(stage, "Empty", Rect2(0, 88, 376, 40), FONT_REGULAR, 22, C_MUTED)
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_labels.append(empty_lbl)

		# Whole platform stage is clickable
		var area := Button.new()
		area.flat = true
		area.focus_mode = Control.FOCUS_NONE
		area.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		area.position = Vector2(col_x + 20, 136 + 96)
		area.size = Vector2(376, 252)
		area.pressed.connect(choose.bind(i))
		board.add_child(area)

		var btn := _action_button(board, "SELECT", Rect2(col_x + 20, 136 + 368, 376, 72), &"SecondaryButton", choose.bind(i))
		controls.append(btn)

	for i in 3:
		controls[i].focus_neighbor_left = controls[i].get_path_to(controls[(i + 2) % 3])
		controls[i].focus_neighbor_right = controls[i].get_path_to(controls[(i + 1) % 3])

	redraw_stacks()
	controls[0].grab_focus()
	feedback.text = "Build the recipe on Plate C."


func layer_rect(platform: int, level: int, layer: int) -> Rect2:
	var width := 160.0 + layer * 48.0
	var stage_x := platform * 448.0 + 20.0
	var stage_top := 136.0 + 96.0
	return Rect2(stage_x + (376.0 - width) * 0.5, stage_top + 158.0 - level * 42.0, width, 64.0)


func redraw_stacks() -> void:
	for picture in pictures:
		picture.queue_free()
	pictures.clear()

	for i in 3:
		var layers: Array = job.stacks[i].layers()
		empty_labels[i].visible = layers.is_empty()
		for level in layers.size():
			var layer: int = layers[level]
			var picture := _sprite(board, UI.food(TEXTURES[layer]), layer_rect(i, level, layer))
			picture.stretch_mode = TextureRect.STRETCH_SCALE
			if chosen == i and level == layers.size() - 1:
				picture.position.y -= 14.0
				picture.modulate = Color(1.18, 1.18, 0.94)
			pictures.append(picture)

		# Header and button visual states
		var hdr_sb := headers[i].get_theme_stylebox("panel").duplicate() as StyleBoxFlat
		if chosen == i:
			hdr_sb.bg_color = C_INK
			header_labels[i].add_theme_color_override("font_color", C_INVERSE)
			controls[i].text = "SELECTED"
			controls[i].theme_type_variation = &"SecondaryButton"
			controls[i].disabled = false
		elif chosen >= 0:
			hdr_sb.bg_color = C_SECONDARY if i == 2 else C_DISABLED
			header_labels[i].add_theme_color_override("font_color", C_INK)
			if job.can_move(chosen, i):
				controls[i].text = "MOVE HERE"
				controls[i].theme_type_variation = &"PrimaryButton"
				controls[i].disabled = false
			else:
				controls[i].text = "BLOCKED"
				controls[i].theme_type_variation = &"SecondaryButton"
				controls[i].disabled = true
		else:
			hdr_sb.bg_color = C_SECONDARY if i == 2 else C_DISABLED
			header_labels[i].add_theme_color_override("font_color", C_INK)
			controls[i].text = "SELECT" if not layers.is_empty() else "EMPTY"
			controls[i].theme_type_variation = &"PrimaryButton" if i == 2 and not layers.is_empty() else &"SecondaryButton"
			controls[i].disabled = false
		headers[i].add_theme_stylebox_override("panel", hdr_sb)


func choose(index: int) -> void:
	if moving or job.finished:
		return
	if chosen < 0:
		if job.stacks[index].is_empty():
			say("That platform is empty.", "error")
			return
		chosen = index
		var ingredient: int = job.stacks[index].top()
		feedback.text = "Choose a destination for the " + Job.LAYERS[ingredient].to_lower() + "."
		Audio.cue("layer_pop", 0.82 if ingredient == 2 else 1.06)
	elif chosen == index:
		chosen = -1
		say("Selection cleared.")
	elif job.can_move(chosen, index):
		var source := chosen
		var layer: int = job.stacks[source].top()
		var start := layer_rect(source, job.stacks[source].layers().size() - 1, layer)
		var end := layer_rect(index, job.stacks[index].layers().size(), layer)
		job.transfer(source, index)
		chosen = -1
		redraw_stacks()
		var offset: int = job.stacks[index].layers().size() - 1
		for p in index:
			offset += job.stacks[p].layers().size()
		var target: Control = pictures[offset]
		target.position = start.position
		moving = true
		var tween := create_tween()
		tween.tween_property(target, "position", Vector2((start.position.x + end.position.x) * 0.5, minf(start.position.y, end.position.y) - 56.0), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(target, "position", end.position, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_callback(func():
			moving = false
			Audio.cue("layer_land", 0.85 if layer == 2 else 1.08))
		if job.finished:
			var flash := controls[2].create_tween()
			flash.tween_property(controls[2], "modulate", C_SECONDARY, 0.15)
			flash.tween_property(controls[2], "modulate", Color.WHITE, 0.35)
		else:
			feedback.text = "Top ingredient moved."
		return
	else:
		say("That ingredient is too large for this stack.", "error")
	redraw_stacks()


func _input(event: InputEvent) -> void:
	super._input(event)
	if event.is_action_pressed("pop_layer") and chosen >= 0:
		chosen = -1
		say("Selection cleared.")
		redraw_stacks()
		get_viewport().set_input_as_handled()
