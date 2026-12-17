extends Control

enum State { INITIALIZING, INTRO, IDLE, INPUT_CONFIRMED, TRANSITION, MAIN_MENU }

const MENU := preload("res://game/ui/Title.tscn")
const Press := preload("res://game/ui/opening/press.gd")
const INTRO_SECONDS := 6.0
const CHEF_ENTRY_START := 2.92
const CHEF_ENTRY_END := 3.35
const EXIT_SECONDS := 1.08
@export var chef_home := Vector2(1170,963)
@export var chef_scale := .5
@export var reduced_motion := false

var state := State.INITIALIZING
var elapsed := 0.0
var exit := 0.0
var focus_paused := false
var input_delay := 0.0


func _ready() -> void:
	Session.running = false
	position = Display.FRAME.position
	scale = Vector2.ONE / Display.ART_SCALE
	reduced_motion = reduced_motion or OS.get_cmdline_user_args().has("--reduced-motion")
	$Sweep.reduced = reduced_motion
	state = State.INTRO
	if reduced_motion:
		_skip()
	_render(0)


func _notification(what: int) -> void:
	if not is_node_ready() or state == State.MAIN_MENU:
		return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_IN]:
		focus_paused = what == NOTIFICATION_APPLICATION_FOCUS_OUT
		$Sound.pause_audio(focus_paused)
		input_delay = .14


func _exit_tree() -> void:
	if state != State.MAIN_MENU and Audio.music_key == Audio.OPENING:
		Audio.stop_music()


func _input(event: InputEvent) -> void:
	if not Press.accepts(event):
		return
	get_viewport().set_input_as_handled()
	if focus_paused or input_delay > 0:
		return
	match state:
		State.INTRO:
			_skip()
			_render(0)
		State.IDLE:
			state = State.INPUT_CONFIRMED
			$Chef.snap()
			$Lettering.frame(elapsed,.001,0,reduced_motion)


func _skip() -> void:
	state = State.IDLE
	elapsed = INTRO_SECONDS
	input_delay = .08
	$Sound.start_music()


func _process(delta: float) -> void:
	if focus_paused or state == State.MAIN_MENU:
		return
	input_delay = maxf(0,input_delay-delta)
	match state:
		State.INTRO:
			var before := elapsed
			elapsed = minf(INTRO_SECONDS,elapsed+delta)
			$Sound.cue_intro(before,elapsed)
			if elapsed >= INTRO_SECONDS:
				state = State.IDLE
		State.INPUT_CONFIRMED, State.TRANSITION:
			var before := exit
			exit = minf(EXIT_SECONDS,exit+delta)
			$Sound.cue_exit(before,exit)
			if exit >= .24:
				state = State.TRANSITION
			if exit >= EXIT_SECONDS:
				_open_menu()
				return
	_render(delta)


func _render(delta: float) -> void:
	var travel := smoothstep(.29,1.15,exit)
	$Restaurant.frame(elapsed,travel,delta,reduced_motion)
	var arrival := 1.0 if reduced_motion else smoothstep(CHEF_ENTRY_START,CHEF_ENTRY_END,elapsed)
	$Chef.visible = arrival > 0.0
	$Chef.position = chef_home
	$Chef.scale = Vector2.ONE*chef_scale
	if not reduced_motion and state == State.INTRO:
		var remaining := 1.0 - arrival
		var settle_age := maxf(0.0,elapsed-CHEF_ENTRY_END)
		var settle := sin(settle_age*19.0) * exp(-settle_age*9.0)
		$Chef.position += Vector2(1060,-122)*remaining + Vector2(-22,7)*settle
		$Chef.rotation = .21*remaining - .067*settle
		$Chef.scale *= 1.0 + 1.15*remaining - .047*settle
	else:
		$Chef.rotation = 0.0
	if $Chef.visible:
		$Chef.frame(delta,reduced_motion)
	$Lettering.frame(elapsed,exit,delta,reduced_motion)
	$Sweep.seek(smoothstep(.52,EXIT_SECONDS,exit))


func _open_menu() -> void:
	state = State.MAIN_MENU
	var menu := MENU.instantiate()
	menu.from_opening = true
	menu.reduced_opening = reduced_motion
	var error := get_tree().change_scene_to_node(menu)
	if error != OK:
		menu.free()
		state = State.IDLE
		exit = 0.0
		push_error("Could not open main menu: " + error_string(error))
