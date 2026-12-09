extends Button

signal finish_requested
var finish_level := false
var available_in_view := true


func _ready() -> void:
	name = "DevFinishLevel" if finish_level else "DevCompleteDish"
	text = "Dev · Finish Level" if finish_level else "Dev · Complete Dish"
	tooltip_text = "Finish with at least one star" if finish_level else "Plate the next uncooked ticket in the first empty tray slot"
	theme_type_variation = &"IconButton"
	position = Vector2(383 if finish_level else 193, 4)
	custom_minimum_size = Vector2(184, 32)
	size = custom_minimum_size
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_font_size_override("font_size", 17)
	pressed.connect(_plate_front)
	_refresh()


func _process(_delta: float) -> void:
	_refresh()


func _plate_front() -> void:
	if disabled or not (OS.is_debug_build() or OS.has_feature("editor")):
		return
	if finish_level:
		finish_requested.emit()
	else:
		Session.debug_complete_dish()
	_refresh()


func _refresh() -> void:
	disabled = not (Session.running and not get_tree().paused) if finish_level else not Session.can_debug_complete_dish()
	visible = available_in_view and Session.running and not get_tree().paused
