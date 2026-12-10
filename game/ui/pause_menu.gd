extends Control

signal resumed
signal restarted
signal exited_to_menu

const TITLE_SCENE := "res://game/ui/Title.tscn"
const LEVELS_SCENE := "res://game/ui/LevelSelect.tscn"
const HOVER_DURATION := 0.08
const PRESS_DURATION := 0.05
const FADE_DURATION := 0.18

@onready var title_label: Label = $DialogPanel/TitleRail/TitleLabel
@onready var main_buttons: VBoxContainer = $DialogPanel/MainButtons
@onready var settings_buttons: VBoxContainer = $DialogPanel/SettingsButtons
@onready var resume_button: Button = $DialogPanel/MainButtons/ResumeButton
@onready var restart_button: Button = $DialogPanel/MainButtons/RestartButton
@onready var settings_button: Button = $DialogPanel/MainButtons/SettingsButton
@onready var levels_button: Button = $DialogPanel/MainButtons/LevelsButton
@onready var exit_button: Button = $DialogPanel/MainButtons/ExitButton
@onready var sound_button: Button = $DialogPanel/SettingsButtons/SoundButton
@onready var fullscreen_button: Button = $DialogPanel/SettingsButtons/FullscreenButton
@onready var back_button: Button = $DialogPanel/SettingsButtons/BackButton

var _in_settings := false
var _hover_tweens: Dictionary = {}
var _press_tweens: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	for btn in [resume_button, restart_button, settings_button, levels_button, exit_button, sound_button, fullscreen_button, back_button]:
		_wire_button_motion(btn)

	resume_button.pressed.connect(_on_resume_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	levels_button.pressed.connect(_leave_shift.bind(LEVELS_SCENE))
	exit_button.pressed.connect(_leave_shift.bind(TITLE_SCENE))
	sound_button.pressed.connect(_on_toggle_sound)
	fullscreen_button.pressed.connect(_on_toggle_fullscreen)
	back_button.pressed.connect(_on_back_to_pause)

	if OS.has_feature("mobile"):
		fullscreen_button.visible = false
		sound_button.focus_neighbor_bottom = sound_button.get_path_to(back_button)
		back_button.focus_neighbor_top = back_button.get_path_to(sound_button)


func open() -> void:
	if visible:
		return
	_in_settings = false
	_show_main_view()
	visible = true
	get_tree().paused = true
	modulate.a = 0.0
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "modulate:a", 1.0, FADE_DURATION)
	resume_button.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	resumed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.keycode == KEY_F11:
		return
	if event.is_action_pressed("pause_shift") or event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		Audio.cue("tap")
		if _in_settings:
			_on_back_to_pause()
		else:
			close()


func _show_main_view() -> void:
	title_label.text = "PAUSED"
	main_buttons.visible = true
	settings_buttons.visible = false


func _on_resume_pressed() -> void:
	Audio.cue("tap")
	close()


func _on_restart_pressed() -> void:
	Audio.cue("tap")
	visible = false
	get_tree().paused = false
	restarted.emit()
	get_tree().reload_current_scene()


func _on_settings_pressed() -> void:
	Audio.cue("tap")
	_in_settings = true
	title_label.text = "SETTINGS"
	sound_button.text = _sound_label()
	main_buttons.visible = false
	settings_buttons.visible = true
	sound_button.grab_focus()


func _on_back_to_pause() -> void:
	Audio.cue("tap")
	_in_settings = false
	_show_main_view()
	settings_button.grab_focus()


func _leave_shift(destination: String) -> void:
	Audio.cue("tap")
	visible = false
	get_tree().paused = false
	Session.running = false
	if destination == TITLE_SCENE:
		exited_to_menu.emit()
	get_tree().change_scene_to_file(destination)


func _on_toggle_sound() -> void:
	Audio.set_effects_enabled(not Session.sound_on)
	sound_button.text = _sound_label()
	Audio.cue("tap")


func _on_toggle_fullscreen() -> void:
	Audio.cue("tap")
	Display.toggle_fullscreen()


func _sound_label() -> String:
	return "SOUND EFFECTS  •  " + ("ON" if Session.sound_on else "OFF")


func _wire_button_motion(button: Button) -> void:
	DinerUI.press_motion(button)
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
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(highlight, "modulate:a", target_alpha, HOVER_DURATION)
	_hover_tweens[button] = tween


func _animate_press(button: Button, pressed: bool) -> void:
	if button.disabled:
		return
	var highlight := button.get_node_or_null("HoverHighlight") as ColorRect
	var prev: Tween = _press_tweens.get(button)
	if is_instance_valid(prev):
		prev.kill()
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel().set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(button, "modulate", Color(0.95, 0.95, 0.95, 1.0) if pressed else Color.WHITE, PRESS_DURATION)
	if highlight != null:
		var target_alpha := 0.0 if pressed else (1.0 if button.is_hovered() else 0.0)
		tween.tween_property(highlight, "modulate:a", target_alpha, PRESS_DURATION)
	_press_tweens[button] = tween
