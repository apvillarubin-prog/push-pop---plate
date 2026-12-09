extends Control

const TITLE_SCENE := "res://game/ui/Title.tscn"
const FADE_DURATION := 0.18

@onready var master_slider: HSlider = $SettingsPanel/AudioSection/MasterCard/MasterSlider
@onready var master_value: Label = $SettingsPanel/AudioSection/MasterCard/MasterValue
@onready var sfx_toggle: Button = $SettingsPanel/AudioSection/SfxCard/SfxToggle
@onready var sfx_slider: HSlider = $SettingsPanel/AudioSection/SfxCard/SfxSlider
@onready var sfx_value: Label = $SettingsPanel/AudioSection/SfxCard/SfxValue
@onready var music_slider: HSlider = $SettingsPanel/AudioSection/MusicCard/MusicSlider
@onready var music_value: Label = $SettingsPanel/AudioSection/MusicCard/MusicValue
@onready var fullscreen_toggle: Button = $SettingsPanel/DisplaySection/FullscreenToggle
@onready var screen_shake_btn: Button = $SettingsPanel/DisplaySection/ScreenShakeBtn
@onready var back_button: Button = $SettingsPanel/BackButton
@onready var apply_button: Button = $SettingsPanel/ApplyButton
@onready var fade_overlay: ColorRect = $FadeOverlay

var transitioning := false


func _ready() -> void:
	Session.running = false
	position = Display.FRAME.position
	scale = Vector2.ONE / Display.ART_SCALE

	master_slider.value = Session.master_volume
	master_value.text = "%d%%" % int(Session.master_volume)
	master_slider.value_changed.connect(_on_master_changed)

	music_slider.value = Session.music_volume
	music_value.text = "%d%%" % int(Session.music_volume)
	music_slider.value_changed.connect(_on_music_changed)

	_sync_sfx()
	sfx_toggle.pressed.connect(_on_toggle_sfx)
	sfx_slider.value = Session.effects_volume
	sfx_value.text = "%d%%" % int(Session.effects_volume)
	sfx_slider.value_changed.connect(_on_effects_changed)

	_sync_shake()
	screen_shake_btn.pressed.connect(_on_toggle_shake)

	if OS.has_feature("mobile"):
		fullscreen_toggle.disabled = true
	else:
		fullscreen_toggle.pressed.connect(_on_toggle_fullscreen)

	back_button.pressed.connect(_go_back)
	apply_button.pressed.connect(_go_back)

	sfx_toggle.grab_focus()
	fade_overlay.color = Color(0.129412, 0.101961, 0.113725, 1.0)
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(fade_overlay, "color:a", 0.0, FADE_DURATION)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_F11:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_go_back()


func _on_master_changed(val: float) -> void:
	master_value.text = "%d%%" % int(val)
	Audio.set_master_volume(val)


func _on_music_changed(val: float) -> void:
	music_value.text = "%d%%" % int(val)
	Audio.set_music_volume(val)


func _sync_sfx() -> void:
	sfx_toggle.text = "SFX  •  " + ("ON" if Session.sound_on else "OFF")


func _on_toggle_sfx() -> void:
	Audio.set_effects_enabled(not Session.sound_on)
	_sync_sfx()
	Audio.cue("tap")


func _on_effects_changed(value: float) -> void:
	sfx_value.text = "%d%%" % int(value)
	Audio.set_effects_volume(value)


func _sync_shake() -> void:
	screen_shake_btn.text = "SCREEN SHAKE  •  " + ("ON" if Session.screen_shake else "OFF")


func _on_toggle_shake() -> void:
	Session.screen_shake = not Session.screen_shake
	_sync_shake()
	Audio.cue("tap")


func _on_toggle_fullscreen() -> void:
	Audio.cue("tap")
	Display.toggle_fullscreen()


func _go_back() -> void:
	if transitioning:
		return
	transitioning = true
	Session.save_progress()
	Audio.cue("tap")
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(fade_overlay, "color:a", 1.0, FADE_DURATION)
	await tween.finished
	get_tree().change_scene_to_file(TITLE_SCENE)
