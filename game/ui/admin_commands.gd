extends CanvasLayer

signal finish_requested

const UI = preload("res://game/ui/style.gd")
const THEME = preload("res://game/ui/diner_hud_theme.tres")
const BOLD = preload("res://assets/fonts/PixelifySans-Bold.ttf")
const TRAY_TRAIL = preload("res://game/stations/tray_trail.gd")
const SPEED_MULTIPLIER := 4.0

var station: Control
var _widget: Button
var _menu: Panel
var _complete: Button
var _speed: Button
var _skip: Button
var _speed_boosted := false
var _normal_speed := 1.0


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = THEME
	root.position = Vector2(243, 48) / Display.ART_SCALE
	root.scale = Vector2.ONE / Display.ART_SCALE
	add_child(root)

	_widget = Button.new()
	_widget.name = "AdminToggle"
	_widget.text = "A"
	_widget.tooltip_text = "Admin commands"
	_widget.accessibility_name = _widget.tooltip_text
	_widget.theme_type_variation = &"IconButton"
	_widget.focus_mode = Control.FOCUS_NONE
	_widget.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_widget.toggle_mode = true
	_widget.add_theme_font_override("font", BOLD)
	_widget.add_theme_font_size_override("font_size", 34)
	_widget.add_theme_color_override("font_color", UI.INK)
	_widget.add_theme_color_override("font_hover_color", UI.INK)
	_widget.add_theme_color_override("font_pressed_color", UI.INK)
	UI.place(_widget, root, Rect2(0, 0, 52, 52))

	_menu = UI.panel(root, Rect2(0, 62, 260, 216), UI.DARK, UI.INK)
	_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	_complete = _command("Complete Dish", 10, Session.debug_complete_dish)
	_complete.name = "DevCompleteDish"
	_complete.tooltip_text = "Plate the next uncooked ticket in the first empty tray slot"
	var finish := _command("Finish Level", 60, finish_requested.emit)
	finish.name = "DevFinishLevel"
	finish.tooltip_text = "Finish with at least one star"
	_speed = _command("4× Speed", 110, _toggle_speed)
	_speed.name = "SpeedBoost"
	_speed.tooltip_text = "Quadruple gameplay speed, including the shift clock"
	_skip = _command("Skip Tray Trail", 160, _skip_tray_trail)
	_skip.name = "SkipTrayTrail"
	_skip.tooltip_text = "Deliver the current dish during Tray Trail"
	_widget.toggled.connect(_menu.set_visible)
	_menu.hide()
	_process(0.0)


func _command(title: String, top: float, action: Callable) -> Button:
	var button := UI.button(_menu, title, Rect2(10, top, 240, 46), action)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 23)
	return button


func _process(_delta: float) -> void:
	visible = _can_use_commands()
	if not visible:
		_widget.set_pressed_no_signal(false)
		_menu.hide()
		if not Session.running:
			_restore_speed()
		return
	_complete.disabled = is_instance_valid(station) or not Session.can_debug_complete_dish()
	_skip.disabled = not station is TRAY_TRAIL


func _can_use_commands() -> bool:
	return Session.running and not get_tree().paused


func _toggle_speed() -> void:
	if not _can_use_commands():
		return
	if _speed_boosted:
		_restore_speed()
		return
	_normal_speed = Engine.time_scale
	Engine.time_scale = _normal_speed * SPEED_MULTIPLIER
	_speed_boosted = true
	_speed.text = "4× Speed (On)"


func _restore_speed() -> void:
	if _speed_boosted:
		Engine.time_scale = _normal_speed
		_speed_boosted = false
		_speed.text = "4× Speed"


func _skip_tray_trail() -> void:
	if _can_use_commands() and station is TRAY_TRAIL:
		station.finish_delivery()


func _exit_tree() -> void:
	if _speed_boosted:
		Engine.time_scale = _normal_speed
