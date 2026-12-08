extends Control

signal dismissed

const UI = preload("res://game/ui/style.gd")
const Notes = preload("res://game/ui/patch_notes.gd")
const PANEL_SIZE := Vector2(816, 516)

var close_button: Button
var scroll: ScrollContainer
var shade: ColorRect
var panel: Panel
var motion: Tween
var closing := false
var resting_y: float

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	shade = ColorRect.new()
	shade.color = Color("#101b19aa")
	UI.place(shade, self, Rect2(Vector2.ZERO, size))
	var panel_bounds := Rect2((size - PANEL_SIZE) * 0.5, PANEL_SIZE)
	panel = UI.panel(self, panel_bounds, UI.DARK, UI.AMBER)
	var board_style := UI.box(UI.DARK, UI.AMBER)
	board_style.shadow_color = Color("#0e1615b3")
	board_style.shadow_size = 9
	board_style.shadow_offset = Vector2(0, 5)
	panel.add_theme_stylebox_override("panel", board_style)
	resting_y = panel.position.y
	_build_header()
	_build_body()
	close_button.grab_focus()
	shade.modulate.a = 0.0
	panel.modulate.a = 0.0
	panel.position.y += 8.0
	motion = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	motion.tween_property(shade, "modulate:a", 1.0, 0.18)
	motion.tween_property(panel, "modulate:a", 1.0, 0.2)
	motion.tween_property(panel, "position:y", resting_y, 0.2)

func _build_header() -> void:
	UI.label(panel, "Welcome to Push, Pop & Plate", Rect2(24, 14, 560, 45), 28)
	var version := UI.panel(panel, Rect2(572, 23, 164, 30), UI.PAPER, UI.PAPER)
	var version_label := UI.label(version, "PATCH NOTES  %s" % Notes.VERSION,
		Rect2(0, 0, 164, 30), 14, UI.INK)
	version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_button = UI.button(panel, "×", Rect2(750, 15, 46, 46), _dismiss)
	close_button.accessibility_name = "Close patch notes"
	close_button.tooltip_text = "Close (Esc)"
	close_button.add_theme_font_size_override("font_size", 27)
	UI.panel(panel, Rect2(24, 69, 768, 2), UI.TEAL, UI.TEAL)

func _build_body() -> void:
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	UI.place(scroll, panel, Rect2(24, 82, PANEL_SIZE.x - 48, PANEL_SIZE.y - 100))
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	scroll.add_child(content)

	var note := _inset(content, UI.PAPER, UI.AMBER, 12, 8)
	_copy(note, Notes.NOTICE_TITLE, 19, UI.INK)
	_copy(note, Notes.NOTICE, 16, UI.INK)
	_copy(content, "What’s new  •  Three playable minigames", 19, UI.AMBER)
	var stations := HBoxContainer.new()
	stations.add_theme_constant_override("separation", 8)
	content.add_child(stations)
	for entry in Notes.MINIGAMES:
		var card := _inset(stations, Color("#334743"), UI.TEAL, 12, 9)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)
		var art := Control.new()
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.custom_minimum_size = Vector2(48, 44)
		row.add_child(art)
		UI.panel(art, Rect2(0, 0, 48, 44), UI.DARK, UI.TEAL)
		UI.texture(art, UI.food(entry.icon), Rect2(4, 3, 40, 38))
		_copy(row, entry.title, 19, UI.CREAM)
		_copy(card, entry.steps, 16, UI.CREAM)
		var spacer := Control.new()
		spacer.custom_minimum_size.y = 5
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_child(spacer)
		_copy(card, entry.adt, 14, UI.MUTED)

func _inset(parent: Control, fill: Color, border: Color, x: int, y: int) -> VBoxContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UI.box(fill, border))
	parent.add_child(card)
	var inset := MarginContainer.new()
	inset.add_theme_constant_override("margin_left", x)
	inset.add_theme_constant_override("margin_right", x)
	inset.add_theme_constant_override("margin_top", y)
	inset.add_theme_constant_override("margin_bottom", y)
	card.add_child(inset)
	# Keep the inner layout in a single container so its children contribute to card height.
	var contents := VBoxContainer.new()
	contents.add_theme_constant_override("separation", 2)
	inset.add_child(contents)
	return contents

func _copy(parent: Control, value: String, font_size: int, color: Color) -> void:
	var label := Label.new()
	label.text = value
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_dismiss()
	elif not closing and event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN:
				var step := 32 if event.keycode in [KEY_UP, KEY_DOWN] else int(scroll.size.y) - 32
				scroll.scroll_vertical += -step if event.keycode in [KEY_UP, KEY_PAGEUP] else step
				get_viewport().set_input_as_handled()

func _dismiss() -> void:
	if closing:
		return
	closing = true
	close_button.disabled = true
	Audio.cue("tap")
	motion.kill()
	motion = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	motion.tween_property(shade, "modulate:a", 0.0, 0.14)
	motion.tween_property(panel, "modulate:a", 0.0, 0.14)
	motion.tween_property(panel, "position:y", resting_y + 6.0, 0.14)
	await motion.finished
	dismissed.emit()
	queue_free()
