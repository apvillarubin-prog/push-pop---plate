extends Control

signal finished

const STEPS := [
	{
		"title": "TAKE ORDERS IN LINE",
		"body": "Move with [W][A][S][D] or Arrow Keys. Approach the front customer and press [E] when prompted. Their order bubble shows the dish to prepare.",
	},
	{
		"title": "PUSH, POP & COOK",
		"body": "Enter the kitchen through the south service door. Cook the oldest ticket that still needs food. You can carry up to three ready plates on the tray belt.",
	},
	{
		"title": "SERVE FAST FOR TIPS!",
		"body": "Press [2], [3], or [4] or tap a tray slot to choose a plate. Press [E] at its customer's table and solve Tray Trail to serve it. One star unlocks the next level.",
	},
]

@onready var step_label: Label = $LessonCard/StepLabel
@onready var title_label: Label = $LessonCard/TitleLabel
@onready var instruction_label: Label = $LessonCard/Bubble/InstructionLabel
@onready var skip_button: Button = $LessonCard/SkipButton
@onready var next_button: Button = $LessonCard/NextButton

var _index := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	skip_button.pressed.connect(_complete)
	next_button.pressed.connect(_on_next)
	skip_button.focus_neighbor_right = skip_button.get_path_to(next_button)
	next_button.focus_neighbor_left = next_button.get_path_to(skip_button)


func open() -> void:
	_index = 0
	_render_step()
	visible = true
	get_tree().paused = true
	modulate.a = 0.0
	create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(self, "modulate:a", 1.0, 0.18)
	next_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_complete()


func _render_step() -> void:
	var step: Dictionary = STEPS[_index]
	step_label.text = "STEP %d / %d" % [_index + 1, STEPS.size()]
	title_label.text = step.title
	instruction_label.text = step.body
	next_button.text = "GOT IT!" if _index == STEPS.size() - 1 else "NEXT"


func _on_next() -> void:
	Audio.cue("tap")
	if _index < STEPS.size() - 1:
		_index += 1
		_render_step()
	else:
		_complete()


func _complete() -> void:
	Audio.cue("tap")
	visible = false
	get_tree().paused = false
	Session.mark_tutorial_seen()
	finished.emit()
