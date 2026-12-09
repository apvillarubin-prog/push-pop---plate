extends Control

const SHIFT_SCENE := "res://game/world/Shift.tscn"
const HOVER_DURATION := 0.08
const PRESS_DURATION := 0.05
const FADE_DURATION := 0.18

const COLOR_BG_DARK := Color("#211a1d")
const COLOR_PANEL := Color("#fff0d3")
const COLOR_INK := Color("#2a1f1d")
const COLOR_MUTED := Color("#6e5a54")
const COLOR_INVERSE := Color("#fff8eb")
const COLOR_SECONDARY := Color("#ffc857")

@onready var play_button: Button = $MarqueePanel/ButtonStack/PlayButton
@onready var settings_button: Button = $MarqueePanel/ButtonStack/SettingsButton
@onready var credits_button: Button = $MarqueePanel/ButtonStack/CreditsButton
@onready var quit_button: Button = $MarqueePanel/ButtonStack/QuitButton
@onready var modal_host: Control = $ModalHost
@onready var fade_overlay: ColorRect = $FadeOverlay

var buttons: Array[Button] = []
var starting := false
var modal: Control
var modal_return_focus: Button
var _hover_tweens: Dictionary = {}
var _press_tweens: Dictionary = {}


func _ready() -> void:
	Session.running = false
	# Compensate for Display autoload's legacy 990x540 transform so this 1920x1080
	# Main Menu renders 1:1 without changing global viewport settings.
	position = Display.FRAME.position
	scale = Vector2.ONE / Display.ART_SCALE

	buttons = [play_button, settings_button, credits_button, quit_button]
	for button in buttons:
		_wire_button_motion(button)

	play_button.pressed.connect(_on_play_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	credits_button.pressed.connect(_on_credits_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

	play_button.grab_focus()
	_fade_in()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_F11:
		return
	if modal and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close_modal()


func _fade_in() -> void:
	fade_overlay.color = Color(COLOR_BG_DARK.r, COLOR_BG_DARK.g, COLOR_BG_DARK.b, 1.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(fade_overlay, "color:a", 0.0, FADE_DURATION)


func _wire_button_motion(button: Button) -> void:
	button.mouse_entered.connect(_animate_hover.bind(button, true))
	button.mouse_exited.connect(_animate_hover.bind(button, false))
	button.button_down.connect(_animate_press.bind(button, true))
	button.button_up.connect(_animate_press.bind(button, false))


func _animate_hover(button: Button, hovered: bool) -> void:
	if button.disabled:
		return
	var highlight := button.get_node_or_null("HoverHighlight") as ColorRect
	if highlight == null:
		return
	var prev: Tween = _hover_tweens.get(button)
	if is_instance_valid(prev):
		prev.kill()
	var target_alpha := 1.0 if hovered and not button.button_pressed else 0.0
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(highlight, "modulate:a", target_alpha, HOVER_DURATION)
	_hover_tweens[button] = tween


func _animate_press(button: Button, pressed: bool) -> void:
	if button.disabled:
		return
	var highlight := button.get_node_or_null("HoverHighlight") as ColorRect
	var prev: Tween = _press_tweens.get(button)
	if is_instance_valid(prev):
		prev.kill()
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(button, "modulate", Color(0.95, 0.95, 0.95, 1.0) if pressed else Color.WHITE, PRESS_DURATION)
	if highlight != null:
		var target_alpha := 0.0 if pressed else (1.0 if button.is_hovered() else 0.0)
		tween.tween_property(highlight, "modulate:a", target_alpha, PRESS_DURATION)
	_press_tweens[button] = tween


func _on_play_pressed() -> void:
	if modal or starting:
		return
	starting = true
	Audio.cue("tap")
	for button in buttons:
		button.disabled = true
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(fade_overlay, "color:a", 1.0, FADE_DURATION)
	await tween.finished
	get_tree().change_scene_to_file(SHIFT_SCENE)


func _on_settings_pressed() -> void:
	if modal or starting:
		return
	Audio.cue("tap")
	_open_modal("SETTINGS", settings_button, true)


func _on_credits_pressed() -> void:
	if modal or starting:
		return
	Audio.cue("tap")
	_open_modal("CREDITS", credits_button, false)


func _on_quit_pressed() -> void:
	if modal or starting:
		return
	Audio.cue("tap")
	get_tree().quit()


func _open_modal(title_text: String, return_focus: Button, is_settings: bool) -> void:
	modal_return_focus = return_focus
	for button in buttons:
		button.disabled = true

	var shade := ColorRect.new()
	shade.name = "ModalShade"
	shade.position = Vector2.ZERO
	shade.size = Vector2(1920, 1080)
	shade.color = Color(COLOR_BG_DARK.r, COLOR_BG_DARK.g, COLOR_BG_DARK.b, 0.65)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_host.add_child(shade)
	modal = shade

	var dialog_size := Vector2(720, 520)
	var dialog_pos := (Vector2(1920, 1080) - dialog_size) * 0.5

	var shadow := Panel.new()
	shadow.position = dialog_pos + Vector2(4, 8)
	shadow.size = dialog_size
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow.theme_type_variation = &"MarqueeShadow"
	shade.add_child(shadow)

	var panel := Panel.new()
	panel.name = "DialogPanel"
	panel.position = dialog_pos
	panel.size = dialog_size
	panel.theme_type_variation = &"MarqueePanel"
	shade.add_child(panel)

	var header := Panel.new()
	header.position = Vector2(20, 20)
	header.size = Vector2(dialog_size.x - 40, 88)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.theme_type_variation = &"ModalHeader"
	panel.add_child(header)

	var header_label := Label.new()
	header_label.position = Vector2(28, 0)
	header_label.size = Vector2(header.size.x - 56, header.size.y)
	header_label.text = title_text
	header_label.theme_type_variation = &"H2Label"
	header_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(header_label)

	var modal_buttons: Array[Button] = []
	if is_settings:
		var sound_btn := _create_modal_button(_sound_label(), &"SecondaryButton", _on_toggle_sound)
		sound_btn.name = "SoundButton"
		sound_btn.position = Vector2(48, 152)
		sound_btn.size = Vector2(dialog_size.x - 96, 72)
		panel.add_child(sound_btn)
		modal_buttons.append(sound_btn)

		if not OS.has_feature("mobile"):
			var fs_btn := _create_modal_button("FULLSCREEN  •  F11", &"SecondaryButton", _on_toggle_fullscreen)
			fs_btn.name = "FullscreenButton"
			fs_btn.position = Vector2(48, 252)
			fs_btn.size = Vector2(dialog_size.x - 96, 72)
			panel.add_child(fs_btn)
			modal_buttons.append(fs_btn)
	else:
		var credits := Label.new()
		credits.position = Vector2(48, 148)
		credits.size = Vector2(dialog_size.x - 96, 224)
		credits.theme_type_variation = &"BodyLabel"
		credits.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		credits.text = "PUSH, POP & PLATE\n\nCMSC 123 Project — Team Capscicum\nOriginal restaurant art, character animations, and kitchen ADT gameplay.\n\nPress Esc or Back to return to the Main Menu."
		panel.add_child(credits)

	var back_btn := _create_modal_button("BACK TO MENU", &"PrimaryButton", _close_modal)
	back_btn.name = "BackButton"
	back_btn.position = Vector2(48, dialog_size.y - 112)
	back_btn.size = Vector2(dialog_size.x - 96, 72)
	panel.add_child(back_btn)
	modal_buttons.append(back_btn)

	for i in modal_buttons.size():
		var prev_btn := modal_buttons[(i - 1 + modal_buttons.size()) % modal_buttons.size()]
		var next_btn := modal_buttons[(i + 1) % modal_buttons.size()]
		modal_buttons[i].focus_neighbor_top = modal_buttons[i].get_path_to(prev_btn)
		modal_buttons[i].focus_neighbor_bottom = modal_buttons[i].get_path_to(next_btn)

	modal_buttons[0].grab_focus()
	shade.modulate.a = 0.0
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(shade, "modulate:a", 1.0, FADE_DURATION)


func _create_modal_button(label_text: String, variation: StringName, action: Callable) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.theme_type_variation = variation
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var highlight := ColorRect.new()
	highlight.name = "HoverHighlight"
	highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	highlight.color = Color(1, 1, 1, 0.35) if variation == &"PrimaryButton" else Color(COLOR_SECONDARY.r, COLOR_SECONDARY.g, COLOR_SECONDARY.b, 0.8)
	highlight.modulate.a = 0.0
	highlight.set_anchors_preset(Control.PRESET_TOP_WIDE)
	highlight.offset_left = 4.0
	highlight.offset_top = 4.0
	highlight.offset_right = -4.0
	highlight.offset_bottom = 8.0
	btn.add_child(highlight)
	_wire_button_motion(btn)
	btn.pressed.connect(action)
	return btn


func _sound_label() -> String:
	return "SOUND EFFECTS  •  " + ("ON" if Session.sound_on else "OFF")


func _on_toggle_sound() -> void:
	Session.sound_on = not Session.sound_on
	if is_instance_valid(modal):
		var sound_btn := modal.find_child("SoundButton", true, false) as Button
		if sound_btn != null:
			sound_btn.text = _sound_label()
	Audio.cue("tap")


func _on_toggle_fullscreen() -> void:
	Audio.cue("tap")
	Display.toggle_fullscreen()


func _close_modal() -> void:
	if not is_instance_valid(modal):
		return
	Audio.cue("tap")
	modal.queue_free()
	modal = null
	for button in buttons:
		button.disabled = false
	if is_instance_valid(modal_return_focus):
		modal_return_focus.grab_focus()
	else:
		play_button.grab_focus()
