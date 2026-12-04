extends Control

const INGREDIENT_COLORS := {
	"Bottom bun": Color("#edaf6c"),
	"Patty": Color("#aa715d"),
	"Cheese": Color("#ffd060"),
	"Lettuce": Color("#a9d578"),
	"Top bun": Color("#ffc68a"),
}

@export var assembly_pose: Texture2D
@export var serving_pose: Texture2D

var state: Object
var drag_source := -1
var hovered := -1
var grabbed_layer: Label
var preview: Label
var grab_offset := Vector2.ZERO
var drop_tween: Tween
var containers: Array[Button] = []
var layers: Array[VBoxContainer] = []
var status: Label
var moves: Label
var reset_button: Button
var return_button: Button
var action_portrait: TextureRect


func _ready() -> void:
	if ClassDB.class_exists("BurgerPuzzleState"):
		state = ClassDB.instantiate("BurgerPuzzleState")

	var dim := ColorRect.new()
	dim.color = Color(0.035, 0.065, 0.075, 0.76)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	var panel_style := _style(Color("#192e30"), Color("#557772"), 16)
	panel_style.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 9)
	panel.add_child(content)
	var header := HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", 10)
	content.add_child(header)
	action_portrait = TextureRect.new()
	action_portrait.custom_minimum_size = Vector2(54, 54)
	action_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	action_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	action_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(action_portrait)
	_label(header, "Burger stacking", 29, Color("#fff0cd"))

	var recipe := "Bottom bun → Patty → Cheese → Lettuce → Top bun"
	if state:
		recipe = " → ".join(state.get_recipe())
	_label(content, "Recipe (bottom to top)", 14, Color("#b7d8cb"))
	_label(content, recipe, 19, Color("#fff0cd"))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	content.add_child(row)
	for index in range(5):
		_add_container(row, index)

	status = _label(content, "", 17, Color("#fff0cd"))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	content.add_child(actions)
	moves = _label(actions, "", 17, Color("#b7d8cb"))
	moves.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(actions, "Esc to close", 15, Color("#b7d8cb"))
	reset_button = Button.new()
	reset_button.text = "Reset"
	reset_button.pressed.connect(_reset)
	actions.add_child(reset_button)
	return_button = Button.new()
	return_button.text = "Return to kitchen"
	return_button.pressed.connect(hide)
	actions.add_child(return_button)
	visibility_changed.connect(_on_visibility_changed)
	_refresh()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		hide()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and drag_source >= 0 and drop_tween == null:
		_move_preview(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if preview:
			if not event.pressed and drop_tween == null:
				_drop(event.position)
			get_viewport().set_input_as_handled()
		elif event.pressed and _grab(event.position):
			get_viewport().set_input_as_handled()


func _add_container(row: HBoxContainer, index: int) -> void:
	var column := VBoxContainer.new()
	row.add_child(column)
	_label(column, "Container %d" % (index + 1), 15, Color("#e1ece5"))

	var button := Button.new()
	button.custom_minimum_size = Vector2(116, 171)
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.focus_mode = Control.FOCUS_NONE
	column.add_child(button)
	containers.append(button)

	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.alignment = BoxContainer.ALIGNMENT_END
	stack.add_theme_constant_override("separation", 3)
	button.add_child(stack)
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.offset_left = 7
	stack.offset_top = 7
	stack.offset_right = -7
	stack.offset_bottom = -7
	layers.append(stack)


func _grab(cursor: Vector2) -> bool:
	if state == null or state.is_won():
		return false
	var index := _container_at(cursor)
	if index < 0 or state.get_stack(index).is_empty():
		return false
	var top := layers[index].get_child(0) as Label
	if not top.get_global_rect().has_point(cursor):
		return false

	drag_source = index
	grabbed_layer = top
	grab_offset = top.global_position - cursor
	preview = _ingredient_label(self, top.text)
	preview.z_index = 1
	preview.size = top.size
	top.self_modulate.a = 0.0
	reset_button.disabled = true
	status.text = "Drop the ingredient into another container."
	_move_preview(cursor)
	return true


func _move_preview(cursor: Vector2) -> void:
	preview.global_position = cursor + grab_offset + Vector2(0, -8)
	var target := _container_at(cursor)
	if target != hovered:
		hovered = target
		_update_highlight()


func _container_at(cursor: Vector2) -> int:
	for index in range(containers.size()):
		if containers[index].get_global_rect().has_point(cursor):
			return index
	return -1


func _drop(cursor: Vector2) -> void:
	_move_preview(cursor)
	var destination := hovered
	var feedback := ""
	var endpoint := grabbed_layer.global_position
	if destination >= 0 and destination != drag_source:
		feedback = state.move(drag_source, destination)
		if feedback.is_empty():
			var stack := layers[destination]
			endpoint = stack.global_position
			if state.get_stack(destination).size() == 1:
				endpoint.y += stack.size.y - preview.size.y
			else:
				var previous_top := stack.get_child(0) as Label
				endpoint.y = previous_top.global_position.y - preview.size.y \
					- stack.get_theme_constant("separation")
		else:
			status.text = feedback

	hovered = -1
	_update_highlight()
	drop_tween = create_tween()
	drop_tween.tween_property(preview, "global_position", endpoint, 0.2) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	drop_tween.finished.connect(_finish_drag.bind(feedback))


func _finish_drag(feedback := "") -> void:
	if drop_tween:
		drop_tween.kill()
		drop_tween = null
	if preview:
		preview.hide()
		preview.queue_free()
		preview = null
	grabbed_layer = null
	drag_source = -1
	hovered = -1
	_refresh(feedback)


func _on_visibility_changed() -> void:
	if not visible and preview:
		_finish_drag()


func _reset() -> void:
	state.reset()
	_refresh()


func _refresh(feedback := "") -> void:
	var won: bool = state != null and state.is_won()
	action_portrait.texture = serving_pose if won else assembly_pose
	action_portrait.visible = state != null
	for index in range(containers.size()):
		var button := containers[index]
		button.disabled = state == null or won

		var stack := layers[index]
		for child in stack.get_children():
			stack.remove_child(child)
			child.queue_free()
		var ingredients := PackedStringArray()
		if state:
			ingredients = state.get_stack(index)
		if ingredients.is_empty():
			_label(stack, "Empty", 14, Color("#b7d8cb"))
		for layer_index in range(ingredients.size() - 1, -1, -1):
			_ingredient_label(stack, ingredients[layer_index])

	_update_highlight()
	moves.text = "Moves: %d" % state.get_move_count() if state else "Moves: 0"
	reset_button.disabled = state == null
	return_button.visible = won
	if state == null:
		status.text = "Burger puzzle extension is unavailable. See the Windows build steps."
	elif won:
		status.text = "Burger complete!"
	elif not feedback.is_empty():
		status.text = feedback
	else:
		status.text = "Drag a top ingredient into another container."


func _update_highlight() -> void:
	for index in range(containers.size()):
		var highlighted := hovered == index
		var fill := Color("#394d3b") if highlighted else Color("#223c3d")
		var border := Color("#ffd060") if highlighted else Color("#557772")
		var style := _style(fill, border, 9)
		containers[index].add_theme_stylebox_override("normal", style)
		containers[index].add_theme_stylebox_override("disabled", style)


func _ingredient_label(parent: Control, ingredient: String) -> Label:
	var layer := _label(parent, ingredient, 15, Color("#1c2421"))
	layer.custom_minimum_size.y = 27
	layer.add_theme_stylebox_override(
		"normal", _style(INGREDIENT_COLORS[ingredient], Color("#1c2421"), 6)
	)
	return layer


func _label(parent: Control, content: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = content
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _style(fill: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	return style
