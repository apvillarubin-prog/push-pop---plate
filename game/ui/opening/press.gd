extends RefCounted

# Ignore pointer motion, analogue stick noise, wheel events, OS shortcuts
# and the project's global fullscreen binding.
static func accepts(event: InputEvent) -> bool:
	if not event.is_pressed() or event.is_echo():
		return false
	if event is InputEventKey:
		return not (event.alt_pressed or event.meta_pressed or event.ctrl_pressed
			or event.keycode in [KEY_F11, KEY_SHIFT, KEY_ALT, KEY_CTRL, KEY_META])
	if event is InputEventMouseButton:
		return event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_MIDDLE,MOUSE_BUTTON_RIGHT,
			MOUSE_BUTTON_XBUTTON1,MOUSE_BUTTON_XBUTTON2]
	return event is InputEventJoypadButton or event is InputEventScreenTouch
