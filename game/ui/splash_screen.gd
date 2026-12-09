extends Control

const NEXT_SCENE := "res://game/ui/LoadingScreen.tscn"
const FADE_DURATION := 0.18

@onready var fade_overlay: ColorRect = $FadeOverlay

var _advancing := false
var _start_label: Label


func _ready() -> void:
	Session.running = false
	position = Display.FRAME.position
	scale = Vector2.ONE / Display.ART_SCALE

	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(fade_overlay, "color:a", 0.0, FADE_DURATION)
	_start_label = DinerUI.label(self, "", Rect2(400, 716, 1120, 42), 26, DinerUI.AMBER)
	_start_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_start_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	move_child(_start_label, fade_overlay.get_index())
	_update_prompt()
	var pulse := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	pulse.tween_property(_start_label, "modulate:a", 0.53, 1.1)
	pulse.tween_property(_start_label, "modulate:a", 1.0, 1.1)
	var idle := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	var home: float = $Insignia.position.y
	idle.tween_property($Insignia, "position:y", home - 4.0, 1.8)
	idle.tween_property($Insignia, "position:y", home, 1.8)
	var icon: TextureRect = $Insignia/BurgerIcon
	var icon_home := icon.position
	var layer := DinerUI.texture($Insignia, DinerUI.food("top_bun"),
		Rect2(icon_home + Vector2(0, -46), icon.size))
	layer.modulate.a = 0
	var signature := create_tween()
	signature.tween_interval(0.15)
	signature.tween_callback(Audio.cue.bind("logo_drop"))
	signature.tween_property(layer, "modulate:a", 1.0, 0.08)
	signature.tween_property(layer, "position", icon_home, 0.19).set_trans(Tween.TRANS_QUAD)
	signature.tween_callback(Audio.cue.bind("logo_pop"))
	signature.tween_property(layer, "position:y", icon_home.y - 8, 0.12)
	signature.tween_callback(Audio.cue.bind("logo_plate"))
	signature.tween_property(layer, "modulate:a", 0.0, 0.14)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		if event.pressed:
			_advance()


func _update_prompt() -> void:
	var touch := OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	_start_label.text = "Tap to start" if touch else "Click to start"


func _advance() -> void:
	if _advancing:
		return
	_advancing = true
	get_tree().change_scene_to_file(NEXT_SCENE)
