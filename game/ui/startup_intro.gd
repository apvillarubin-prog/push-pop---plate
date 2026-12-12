extends Control

const SPLASH_SCENE := "res://game/ui/SplashScreen.tscn"
const Press := preload("res://game/ui/opening/press.gd")

@onready var video: VideoStreamPlayer = $Video
var advancing := false


func _ready() -> void:
	position = Display.FRAME.position
	scale = Vector2.ONE / Display.ART_SCALE
	video.bus = &"Effects"
	video.play()
	if not video.is_playing():
		_show_splash.call_deferred()


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_IN]:
		video.paused = what == NOTIFICATION_APPLICATION_FOCUS_OUT


func _input(event: InputEvent) -> void:
	if not video.paused and Press.accepts(event):
		get_viewport().set_input_as_handled()
		_show_splash()


func _show_splash() -> void:
	if advancing:
		return
	advancing = true
	video.stop()
	get_tree().change_scene_to_file(SPLASH_SCENE)
