extends Control

const TITLE_SCENE := "res://game/ui/Title.tscn"
const SHIFT_SCENE := "res://game/world/Shift.tscn"
const FADE_DURATION := 0.18
const FONT_REGULAR = preload("res://assets/fonts/PixelifySans-Regular.ttf")
const FONT_BOLD = preload("res://assets/fonts/PixelifySans-Bold.ttf")
const ICON_STAR_FILLED = preload("res://assets/sprites/ui/icon_star_filled.svg")
const ICON_STAR_EMPTY = preload("res://assets/sprites/ui/icon_star_empty.svg")

@onready var back_button: Button = $BackButton
@onready var petot_value: Label = $PetotPill/HBox/Value
@onready var grid: GridContainer = $Grid
@onready var fade_overlay: ColorRect = $FadeOverlay

var day_buttons: Array[Button] = []
var endless_button: Button
var transitioning := false


func _ready() -> void:
	Session.running = false
	position = Display.FRAME.position
	scale = Vector2.ONE / Display.ART_SCALE

	petot_value.text = "%03d" % Session.total_petot
	back_button.pressed.connect(_on_back_pressed)

	for i in Session.LEVELS.size():
		var info: Dictionary = Session.LEVELS[i]
		var unlocked: bool = (i + 1) <= Session.unlocked_day
		var stars: int = Session.level_stars[i]
		var card := _build_level_card(i, info, unlocked, stars)
		grid.add_child(card)
		day_buttons.append(card)

	var endless_unlocked := Session.is_endless_unlocked()
	endless_button = _build_endless_banner(endless_unlocked)
	add_child(endless_button)
	move_child(endless_button, fade_overlay.get_index())

	if Session.endless_mode and endless_unlocked:
		endless_button.grab_focus()
	else:
		var focus_idx := clampi(Session.current_day, 0, Session.unlocked_day - 1)
		day_buttons[focus_idx].grab_focus()
	_fade_in()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_F11:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()


func _build_level_card(day_index: int, info: Dictionary, unlocked: bool, stars: int) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(436, 250)
	btn.disabled = not unlocked
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if unlocked else Control.CURSOR_FORBIDDEN
	btn.theme_type_variation = &"SecondaryButton"
	btn.tooltip_text = "Start %s (%s)" % [info.day, info.name] if unlocked else "Complete the previous day to unlock"

	var header := Panel.new()
	header.position = Vector2(4, 4)
	header.size = Vector2(428, 72)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color("#ffc857") if unlocked else Color("#a89b95")
	hsb.border_color = Color("#2a1f1d")
	hsb.border_width_bottom = 4
	hsb.anti_aliasing = false
	header.add_theme_stylebox_override("panel", hsb)
	btn.add_child(header)

	var day_lbl := Label.new()
	day_lbl.text = info.day
	day_lbl.position = Vector2(20, 0)
	day_lbl.size = Vector2(388, 72)
	day_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	day_lbl.add_theme_font_override("font", FONT_BOLD)
	day_lbl.add_theme_font_size_override("font_size", 32)
	day_lbl.add_theme_color_override("font_color", Color("#2a1f1d"))
	header.add_child(day_lbl)

	var name_lbl := Label.new()
	name_lbl.text = info.name
	name_lbl.position = Vector2(24, 92)
	name_lbl.size = Vector2(388, 36)
	name_lbl.add_theme_font_override("font", FONT_REGULAR)
	name_lbl.add_theme_font_size_override("font_size", 24)
	name_lbl.add_theme_color_override("font_color", Color("#2a1f1d"))
	btn.add_child(name_lbl)

	for s in 3:
		var box := Panel.new()
		box.position = Vector2(24 + s * 64, 154)
		box.size = Vector2(54, 54)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color("#fff0d3")
		bsb.border_color = Color("#2a1f1d")
		bsb.set_border_width_all(4)
		bsb.anti_aliasing = false
		box.add_theme_stylebox_override("panel", bsb)
		btn.add_child(box)

		var star := TextureRect.new()
		star.texture = ICON_STAR_FILLED if s < stars else ICON_STAR_EMPTY
		star.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star.position = Vector2(10, 10)
		star.size = Vector2(34, 34)
		box.add_child(star)
		var quota := Label.new()
		quota.text = str(info.quotas[s])
		quota.position = Vector2(0, 55)
		quota.size = Vector2(54, 24)
		quota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		quota.add_theme_font_size_override("font_size", 18)
		quota.add_theme_color_override("font_color", Color("#2a1f1d"))
		box.add_child(quota)

	var status_lbl := Label.new()
	status_lbl.text = "UNLOCKED" if unlocked else "LOCKED"
	status_lbl.position = Vector2(228, 162)
	status_lbl.size = Vector2(184, 36)
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_lbl.add_theme_font_override("font", FONT_BOLD)
	status_lbl.add_theme_font_size_override("font_size", 18)
	status_lbl.add_theme_color_override("font_color", Color("#2a1f1d") if unlocked else Color("#6e5a54"))
	btn.add_child(status_lbl)

	if unlocked:
		btn.pressed.connect(_start_day.bind(day_index))
	return btn


func _build_endless_banner(unlocked: bool) -> Button:
	var btn := Button.new()
	btn.name = "EndlessButton"
	btn.position = Vector2(248, 860)
	btn.size = Vector2(1420, 140)
	btn.custom_minimum_size = Vector2(1420, 140)
	btn.disabled = not unlocked
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if unlocked else Control.CURSOR_FORBIDDEN
	btn.theme_type_variation = &"SecondaryButton"
	btn.tooltip_text = "Start Endless Night Shift (Survival Mode)" if unlocked else "Clear Day 6 to Unlock"

	var header := Panel.new()
	header.position = Vector2(4, 4)
	header.size = Vector2(548, 132)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color("#292f3a") if unlocked else Color("#a89b95")
	hsb.border_color = Color("#2a1f1d")
	hsb.border_width_right = 4
	hsb.anti_aliasing = false
	header.add_theme_stylebox_override("panel", hsb)
	btn.add_child(header)

	var title_lbl := Label.new()
	title_lbl.text = "ENDLESS NIGHT SHIFT"
	title_lbl.position = Vector2(24, 20)
	title_lbl.size = Vector2(500, 48)
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_override("font", FONT_BOLD)
	title_lbl.add_theme_font_size_override("font_size", 32)
	title_lbl.add_theme_color_override("font_color", Color("#ffc857") if unlocked else Color("#2a1f1d"))
	header.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "Midnight Pepper Diner  •  Survival" if unlocked else "Survival Mode"
	sub_lbl.position = Vector2(24, 74)
	sub_lbl.size = Vector2(500, 34)
	sub_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_override("font", FONT_REGULAR)
	sub_lbl.add_theme_font_size_override("font_size", 20)
	sub_lbl.add_theme_color_override("font_color", Color("#d2dfff") if unlocked else Color("#6e5a54"))
	header.add_child(sub_lbl)

	if unlocked:
		var stats_lbl := Label.new()
		stats_lbl.text = "BEST SCORE: %d    •    PLATES SERVED: %d" % [Session.best_endless_score, Session.best_endless_served]
		stats_lbl.position = Vector2(584, 42)
		stats_lbl.size = Vector2(640, 56)
		stats_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		stats_lbl.add_theme_font_override("font", FONT_BOLD)
		stats_lbl.add_theme_font_size_override("font_size", 24)
		stats_lbl.add_theme_color_override("font_color", Color("#2a1f1d"))
		btn.add_child(stats_lbl)

		var badge := Panel.new()
		badge.position = Vector2(1244, 42)
		badge.size = Vector2(148, 56)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color("#ffc857")
		bsb.border_color = Color("#2a1f1d")
		bsb.set_border_width_all(4)
		bsb.anti_aliasing = false
		badge.add_theme_stylebox_override("panel", bsb)
		btn.add_child(badge)

		var play_lbl := Label.new()
		play_lbl.text = "START"
		play_lbl.position = Vector2.ZERO
		play_lbl.size = Vector2(148, 56)
		play_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		play_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		play_lbl.add_theme_font_override("font", FONT_BOLD)
		play_lbl.add_theme_font_size_override("font_size", 22)
		play_lbl.add_theme_color_override("font_color", Color("#2a1f1d"))
		badge.add_child(play_lbl)

		btn.pressed.connect(_start_endless)
	else:
		var lock_lbl := Label.new()
		lock_lbl.text = "Clear Day 6 to Unlock"
		lock_lbl.position = Vector2(584, 42)
		lock_lbl.size = Vector2(580, 56)
		lock_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lock_lbl.add_theme_font_override("font", FONT_BOLD)
		lock_lbl.add_theme_font_size_override("font_size", 26)
		lock_lbl.add_theme_color_override("font_color", Color("#6e5a54"))
		btn.add_child(lock_lbl)

		var status_lbl := Label.new()
		status_lbl.text = "LOCKED"
		status_lbl.position = Vector2(1210, 42)
		status_lbl.size = Vector2(180, 56)
		status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		status_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		status_lbl.add_theme_font_override("font", FONT_BOLD)
		status_lbl.add_theme_font_size_override("font_size", 20)
		status_lbl.add_theme_color_override("font_color", Color("#6e5a54"))
		btn.add_child(status_lbl)

	return btn


func _fade_in() -> void:
	fade_overlay.color = Color(0.129412, 0.101961, 0.113725, 1.0)
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(fade_overlay, "color:a", 0.0, FADE_DURATION)


func _transition_to(scene_path: String) -> void:
	if transitioning:
		return
	transitioning = true
	Audio.cue("tap")
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(fade_overlay, "color:a", 1.0, FADE_DURATION)
	await tween.finished
	get_tree().change_scene_to_file(scene_path)


func _start_day(day_index: int) -> void:
	Session.select_day(day_index)
	_transition_to(SHIFT_SCENE)


func _start_endless() -> void:
	Session.select_endless()
	_transition_to(SHIFT_SCENE)


func _on_back_pressed() -> void:
	_transition_to(TITLE_SCENE)
