extends Control

const TITLE_SCENE := "res://game/ui/Title.tscn"
const FADE_DURATION := 0.18

@onready var back_button: Button = $CreditsPanel/BackButton
@onready var fade_overlay: ColorRect = $FadeOverlay

var transitioning := false


func _ready() -> void:
	Session.running = false
	position = Display.FRAME.position
	scale = Vector2.ONE / Display.ART_SCALE

	back_button.pressed.connect(_on_back_pressed)
	$CreditsPanel/AudioValue.meta_clicked.connect(func(url): OS.shell_open(str(url)))
	back_button.grab_focus()

	fade_overlay.color = Color(0.129412, 0.101961, 0.113725, 1.0)
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(fade_overlay, "color:a", 0.0, FADE_DURATION)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_F11:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()


func _on_back_pressed() -> void:
	if transitioning:
		return
	transitioning = true
	Audio.cue("tap")
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(fade_overlay, "color:a", 1.0, FADE_DURATION)
	await tween.finished
	get_tree().change_scene_to_file(TITLE_SCENE)
