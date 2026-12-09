extends Control

const NEXT_SCENE := "res://game/ui/LoadingScreen.tscn"
const HOLD_SECONDS := 1.0
const FADE_DURATION := 0.18

@onready var fade_overlay: ColorRect = $FadeOverlay

var _advancing := false


func _ready() -> void:
	Session.running = false
	position = Display.FRAME.position
	scale = Vector2.ONE / Display.ART_SCALE

	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(fade_overlay, "color:a", 0.0, FADE_DURATION)
	tween.tween_interval(HOLD_SECONDS)
	tween.tween_callback(_advance)


func _input(event: InputEvent) -> void:
	if _advancing or (event is InputEventKey and event.keycode == KEY_F11):
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed) or (event is InputEventJoypadButton and event.pressed)
	if pressed:
		get_viewport().set_input_as_handled()
		_advance()


func _advance() -> void:
	if _advancing:
		return
	_advancing = true
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(fade_overlay, "color:a", 1.0, FADE_DURATION)
	await tween.finished
	get_tree().change_scene_to_file(NEXT_SCENE)
