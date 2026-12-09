extends Control

signal closed

const UI = preload("res://game/ui/style.gd")
const Job = preload("res://game/model/cooking_job.gd")
const MENU_THEME = preload("res://game/ui/main_menu_theme.tres")
const FONT_REGULAR = preload("res://assets/fonts/PixelifySans-Regular.ttf")
const FONT_SEMIBOLD = preload("res://assets/fonts/PixelifySans-SemiBold.ttf")
const FONT_BOLD = preload("res://assets/fonts/PixelifySans-Bold.ttf")
const ICON_CLOSE = preload("res://assets/sprites/ui/icon_close.svg")

const C_BG_DARK := Color("#211a1d")
const C_PANEL := Color("#fff0d3")
const C_PANEL_ALT := Color("#f4dfba")
const C_RAIL := Color("#4a4246")
const C_INK := Color("#2a1f1d")
const C_MUTED := Color("#6e5a54")
const C_INVERSE := Color("#fff8eb")
const C_PRIMARY := Color("#e94b35")
const C_SECONDARY := Color("#ffc857")
const C_ACCENT := Color("#4ca58b")
const C_DISABLED := Color("#a89b95")
const C_DANGER := Color("#e63946")

var ticket: Dictionary
var job: CookingJob
var station_root: Control
var board: Control
var header_accent: ColorRect
var kicker_label: Label
var title_label: Label
var patience: Label
var patience_pill: Panel
var feedback: Label
var rule_hint: Label
var close_button: Button
var done_timer := -1.0
var active := true
var ambience: AudioStreamPlayer


func _ready() -> void:
	ticket = Session.current()
	job = ticket.job

	station_root = Control.new()
	station_root.name = "StationRoot"
	station_root.position = Vector2.ZERO
	station_root.size = Vector2(1920, 1080)
	station_root.scale = Vector2.ONE / Display.ART_SCALE
	station_root.theme = MENU_THEME
	add_child(station_root)

	var veil := ColorRect.new()
	veil.position = Vector2.ZERO
	veil.size = Vector2(1920, 1080)
	veil.color = Color(C_BG_DARK.r, C_BG_DARK.g, C_BG_DARK.b, 0.72)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	station_root.add_child(veil)

	var dialog_rect := Rect2(264, 96, 1392, 888)
	var shadow := Panel.new()
	shadow.position = dialog_rect.position + Vector2(4, 8)
	shadow.size = dialog_rect.size
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow.theme_type_variation = &"MarqueeShadow"
	station_root.add_child(shadow)

	var frame := Panel.new()
	frame.name = "DialogFrame"
	frame.position = dialog_rect.position
	frame.size = dialog_rect.size
	frame.theme_type_variation = &"MarqueePanel"
	station_root.add_child(frame)

	# Header Rail
	var rail := _box_panel(frame, Rect2(20, 20, 1352, 128), C_RAIL, C_INK, 4)
	header_accent = ColorRect.new()
	header_accent.position = Vector2(28, 24)
	header_accent.size = Vector2(44, 8)
	header_accent.color = _accent_for_dish(job.dish)
	header_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rail.add_child(header_accent)

	kicker_label = _text(rail, "%s  •  ORDER #%02d" % [_kicker_for_dish(job.dish), ticket.id],
		Rect2(88, 16, 720, 24), FONT_BOLD, 16, C_INVERSE)
	title_label = _text(rail, _title_for_dish(job.dish),
		Rect2(28, 48, 760, 60), FONT_BOLD, 44, C_INVERSE)

	patience_pill = _box_panel(rail, Rect2(1012, 32, 244, 64), C_PANEL, C_INK, 4)
	patience = _text(patience_pill, "PATIENCE  --s", Rect2(12, 0, 220, 64), FONT_BOLD, 20, C_INK)
	patience.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	close_button = Button.new()
	close_button.name = "CloseButton"
	close_button.position = Vector2(1268, 32)
	close_button.size = Vector2(64, 64)
	close_button.theme_type_variation = &"SecondaryButton"
	close_button.tooltip_text = "Close (Esc)"
	close_button.accessibility_name = "Close station"
	close_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_button.pressed.connect(dismiss)
	rail.add_child(close_button)

	var close_icon := TextureRect.new()
	close_icon.texture = ICON_CLOSE
	close_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	close_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	close_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	close_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	close_icon.position = Vector2(14, 14)
	close_icon.size = Vector2(36, 36)
	close_button.add_child(close_icon)

	# Content Board
	board = Control.new()
	board.name = "Board"
	board.position = Vector2(40, 172)
	board.size = Vector2(1312, 596)
	frame.add_child(board)

	# Footer Feedback Strip
	var footer := _box_panel(frame, Rect2(40, 788, 1312, 72), C_PANEL, C_INK, 4)
	feedback = _text(footer, "", Rect2(24, 0, 620, 72), FONT_SEMIBOLD, 22, C_INK)
	var divider := ColorRect.new()
	divider.position = Vector2(656, 16)
	divider.size = Vector2(4, 40)
	divider.color = C_INK
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(divider)
	rule_hint = _text(footer, "", Rect2(680, 0, 608, 72), FONT_REGULAR, 18, C_MUTED)

	build()

	station_root.modulate.a = 0.0
	station_root.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(station_root, "modulate:a", 1.0, 0.16)


func _kicker_for_dish(dish: String) -> String:
	match dish:
		"Burger": return "BURGER GRILL"
		"Pizza": return "PIZZA OVEN"
		"Fried Chicken": return "CHICKEN FRYER"
		_: return dish.to_upper()


func _title_for_dish(dish: String) -> String:
	match dish:
		"Burger": return "Burger Stack"
		_: return dish


func _accent_for_dish(dish: String) -> Color:
	match dish:
		"Burger": return C_PRIMARY
		"Pizza": return C_SECONDARY
		"Fried Chicken": return C_ACCENT
		_: return C_PRIMARY


func _box_panel(parent: Control, rect: Rect2, fill: Color, border: Color, bw := 4, radius := 0, bottom_shadow := false) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.border_width_left = bw
	sb.border_width_top = bw
	sb.border_width_right = bw
	sb.border_width_bottom = bw + (4 if bottom_shadow else 0)
	if bottom_shadow:
		sb.expand_margin_bottom = 4.0
	if radius > 0:
		sb.set_corner_radius_all(radius)
	sb.anti_aliasing = false
	p.add_theme_stylebox_override("panel", sb)
	parent.add_child(p)
	return p


func _text(parent: Control, value: String, rect: Rect2, font: Font, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = value
	l.position = rect.position
	l.size = rect.size
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _action_button(parent: Control, label_text: String, rect: Rect2, variation: StringName, action: Callable) -> Button:
	var b := Button.new()
	b.text = label_text
	b.position = rect.position
	b.size = rect.size
	b.theme_type_variation = variation
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _sprite(parent: Control, tex: Texture2D, rect: Rect2) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.position = rect.position
	tr.size = rect.size
	parent.add_child(tr)
	return tr


func build() -> void:
	pass


func refresh(_delta: float) -> void:
	pass


func say(message: String, cue := "tap") -> void:
	feedback.text = message
	Audio.cue(cue)


func _set_ambience(playing: bool) -> void:
	if not ambience:
		return
	if playing and Session.sound_on:
		if not ambience.playing:
			ambience.play()
	elif ambience.playing:
		ambience.stop()


func _completion_effect() -> void:
	var effect := create_tween()
	if job.dish == Job.BURGER:
		effect.tween_interval(0.28)
	else:
		var chicken := job.dish == Job.CHICKEN
		var plated_art := _sprite(board, UI.dish_icon(job.dish), Rect2(594, 228, 124, 124))
		var color := C_ACCENT if chicken else C_INVERSE
		for i in 3:
			var particle := ColorRect.new()
			particle.mouse_filter = Control.MOUSE_FILTER_IGNORE
			particle.color = color
			particle.position = Vector2(26 + i * 26, 78 if chicken else 22)
			particle.size = Vector2(7, 10)
			plated_art.add_child(particle)
			var drift := particle.create_tween().set_parallel()
			drift.tween_property(particle, "position:y", particle.position.y + (34 if chicken else -34), 0.64)
			drift.tween_property(particle, "modulate:a", 0.0, 0.64)
		effect.tween_interval(0.18)
	effect.tween_callback(Audio.cue.bind("station_ready"))


func _process(delta: float) -> void:
	if not active or not job:
		return
	if ticket.status in ["Expired", "Disappointed", "Served"]:
		dismiss()
		return
	var secs: int = ceili(float(ticket.left))
	var urgent: bool = float(ticket.left) <= Session.patience_seconds * 0.25
	patience.text = "%sPATIENCE %ds" % ["! " if urgent else "", secs]
	patience.add_theme_color_override("font_color", C_DANGER if urgent else C_INK)
	refresh(delta)
	if job.finished:
		if done_timer < 0:
			done_timer = 1.15
			feedback.text = "Plated! Use the south service door to serve #%02d." % ticket.id
			_completion_effect()
			var pulse := title_label.create_tween()
			pulse.tween_property(title_label, "modulate", C_SECONDARY, 0.18)
			pulse.tween_property(title_label, "modulate", Color.WHITE, 0.35)
		else:
			done_timer -= delta
			if done_timer <= 0:
				dismiss()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		dismiss()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		dismiss()


func dismiss() -> void:
	if active:
		active = false
		_set_ambience(false)
		closed.emit()
		queue_free()
