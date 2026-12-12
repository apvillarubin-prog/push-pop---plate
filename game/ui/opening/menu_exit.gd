extends Node

# Godot's mixer releases stopped playback on a later audio mix. Let that
# complete on a normal window close and when selecting Quit in the menu.
var previous_auto_quit: bool
var closing := false
var quit_at := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	previous_auto_quit = get_tree().auto_accept_quit
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(finish)


func _exit_tree() -> void:
	get_tree().auto_accept_quit = previous_auto_quit


func finish() -> void:
	if closing:
		return
	closing = true
	Audio.stop()
	Audio.stop_music()
	for node in get_parent().find_children("*","AudioStreamPlayer",true,false):
		node.stop()
	get_parent().process_mode = Node.PROCESS_MODE_DISABLED
	# Audio runs in real time, even with a fixed frame rate or time scaling.
	quit_at = Time.get_ticks_msec() + 160
	set_process(true)


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() >= quit_at:
		get_tree().quit()
