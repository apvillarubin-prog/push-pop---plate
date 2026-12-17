extends Control

const UI = preload("res://game/ui/style.gd")
const BOLD = preload("res://assets/fonts/PixelifySans-Bold.ttf")
const INK := Color("#2a1f1d")
const PAPER := Color("#fff0d3")
const GOLD := Color("#ffc857")
const RED := Color("#e94b35")
const TEAL := Color("#27554f")
const RARITIES := {
	"Common": Color("#b7bec4"), "Rare": Color("#76baff"),
	"Epic": Color("#c79aff"), "Legendary": GOLD,
}


func _rect(parent: Control, area: Rect2, color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = color
	rect.mouse_filter = MOUSE_FILTER_IGNORE
	UI.place(rect, parent, area)
	return rect


func _panel(parent: Control, area: Rect2, fill: Color) -> Panel:
	var panel := UI.panel(parent, area, fill, INK)
	panel.add_theme_stylebox_override("panel", UI.box(fill, INK, 4))
	return panel


func _label(parent: Control, value: String, area: Rect2, pixels: int, color := INK) -> Label:
	var label := UI.label(parent, value, area, pixels, color)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", BOLD)
	label.clip_text = true
	return label


func _button(parent: Control, value: String, area: Rect2, callback: Callable, pixels := 26) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"SecondaryButton"
	button.text = value
	button.add_theme_font_override("font", BOLD)
	button.add_theme_font_size_override("font_size", pixels)
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.pressed.connect(Audio.cue.bind("tap"))
	button.pressed.connect(callback)
	UI.place(button, parent, area)
	if not reduced_motion():
		UI.press_motion(button)
	return button


func reduced_motion() -> bool:
	return not Session.screen_shake or OS.get_cmdline_user_args().has("--reduced-motion")


func goal_text(skin: Dictionary) -> String:
	match skin.goal:
		"punch": return "Serve Punch a banana on Day 1"
		"delivery": return "Complete your first delivery"
		"stars": return "Earn %d stars across all days" % skin.target
		"day": return "Reach Day %d" % skin.target
	return ""


func _backdrop() -> void:
	position = Display.FRAME.position
	scale = Vector2.ONE / Display.ART_SCALE
	UI.texture(self, preload("res://assets/sprites/ui/kitchen_bg.png"), Rect2(Vector2.ZERO, size)).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_rect(self, Rect2(Vector2.ZERO, size), Color("#211a1dca"))
	Audio.play_title_music()
