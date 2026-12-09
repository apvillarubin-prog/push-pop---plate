extends Control

const LEVEL_SELECT_SCENE := "res://game/ui/LevelSelect.tscn"
const SETTINGS_SCENE := "res://game/ui/SettingsScreen.tscn"
const CREDITS_SCENE := "res://game/ui/CreditsScreen.tscn"
const HOVER_DURATION := 0.08
const PRESS_DURATION := 0.05
const FADE_DURATION := 0.18

const COLOR_BG_DARK := Color("#211a1d")
const TITLE_DINER = preload("res://game/ui/title_diner.gd")

@onready var play_button: Button = $MarqueePanel/ButtonStack/PlayButton
@onready var settings_button: Button = $MarqueePanel/ButtonStack/SettingsButton
@onready var credits_button: Button = $MarqueePanel/ButtonStack/CreditsButton
@onready var quit_button: Button = $MarqueePanel/ButtonStack/QuitButton
@onready var fade_overlay: ColorRect = $FadeOverlay

var buttons: Array[Button] = []
var starting := false
var _hover_tweens: Dictionary = {}
var _press_tweens: Dictionary = {}


func _ready() -> void:
	Session.running = false
	# Compensate for Display autoload's legacy 990x540 transform so this 1920x1080
	# Main Menu renders 1:1 without changing global viewport settings.
	position = Display.FRAME.position
	scale = Vector2.ONE / Display.ART_SCALE
	Audio.play_title_music()
	var vignette := TITLE_DINER.new()
	add_child(vignette)
	move_child(vignette, $DimOverlay.get_index())

	buttons = [play_button, settings_button, credits_button, quit_button]
	for button in buttons:
		_wire_button_motion(button)

	play_button.pressed.connect(_navigate_to.bind(LEVEL_SELECT_SCENE))
	settings_button.pressed.connect(_navigate_to.bind(SETTINGS_SCENE))
	credits_button.pressed.connect(_navigate_to.bind(CREDITS_SCENE))
	quit_button.pressed.connect(_on_quit_pressed)

	play_button.grab_focus()
	_fade_in()


func _fade_in() -> void:
	fade_overlay.color = Color(COLOR_BG_DARK.r, COLOR_BG_DARK.g, COLOR_BG_DARK.b, 1.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(fade_overlay, "color:a", 0.0, FADE_DURATION)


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


func _navigate_to(scene_path: String) -> void:
	if starting:
		return
	starting = true
	Audio.cue("tap")
	for button in buttons:
		button.disabled = true
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(fade_overlay, "color:a", 1.0, FADE_DURATION)
	await tween.finished
	get_tree().change_scene_to_file(scene_path)


func _on_quit_pressed() -> void:
	if starting:
		return
	Audio.cue("tap")
	get_tree().quit()
