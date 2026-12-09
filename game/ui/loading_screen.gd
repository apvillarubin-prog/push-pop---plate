extends Control

const TARGET_SCENE := "res://game/ui/Title.tscn"
const SEGMENT_COUNT := 12
const FADE_DURATION := 0.18
const MINIMUM_SECONDS := 3.0
const READY_HOLD := 0.4
const C_LIT := Color("#ffc857")
const C_DIM := Color("#4a4246")

@onready var status_label: Label = $StatusLabel
@onready var segments_box: HBoxContainer = $ProgressBarFrame/Segments
@onready var fade_overlay: ColorRect = $FadeOverlay

var _segments: Array[ColorRect] = []
var _fills: Array[ColorRect] = []
var _done := false
var _lit_count := 0
var _elapsed := 0.0
var _failed := false


func _ready() -> void:
	Session.running = false
	position = Display.FRAME.position
	scale = Vector2.ONE / Display.ART_SCALE

	for i in SEGMENT_COUNT:
		var seg := ColorRect.new()
		seg.custom_minimum_size = Vector2(56, 32)
		seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seg.color = C_DIM
		segments_box.add_child(seg)
		_segments.append(seg)
		var fill := ColorRect.new()
		fill.color = C_LIT
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seg.add_child(fill)
		_fills.append(fill)

	_failed = ResourceLoader.load_threaded_request(TARGET_SCENE) != OK
	fade_overlay.color.a = 0.0
	_set_progress(0.0)


func _process(delta: float) -> void:
	if _done:
		return
	_elapsed += delta
	var lead_in := clampf(_elapsed / MINIMUM_SECONDS, 0.0, 1.0)
	_set_progress(lead_in * float(SEGMENT_COUNT - 1) / SEGMENT_COUNT)
	if _elapsed < MINIMUM_SECONDS:
		return
	var status := ResourceLoader.load_threaded_get_status(TARGET_SCENE)
	if not _failed and status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	_done = true
	if _failed or status != ResourceLoader.THREAD_LOAD_LOADED:
		_failed = true
		status_label.text = "Kitchen could not load. Click or tap to try again."
		return
	_finish_loading(ResourceLoader.load_threaded_get(TARGET_SCENE))


func _finish_loading(packed: PackedScene) -> void:
	_set_progress(1.0)
	Audio.cue("load_ready")
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_interval(READY_HOLD)
	tween.tween_property(fade_overlay, "color:a", 1.0, FADE_DURATION)
	await tween.finished
	get_tree().change_scene_to_packed(packed)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if _done and _failed and event.pressed:
			get_tree().change_scene_to_file("res://game/ui/SplashScreen.tscn")


func _set_progress(ratio: float) -> void:
	var pct := int(roundf(clampf(ratio, 0.0, 1.0) * 100.0))
	status_label.text = "Loading Kitchen... %d%%" % pct
	var lit := int(floor(clampf(ratio, 0.0, 1.0) * SEGMENT_COUNT))
	if lit > _lit_count and lit < SEGMENT_COUNT:
		Audio.cue("load_tick")
	_lit_count = lit
	for i in SEGMENT_COUNT:
		var fill_fraction := clampf(ratio * SEGMENT_COUNT - i, 0.0, 1.0)
		var segment_size := _segments[i].size
		_fills[i].size = Vector2(segment_size.x * fill_fraction, segment_size.y)
