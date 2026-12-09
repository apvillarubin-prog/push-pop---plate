extends Control

const TARGET_SCENE := "res://game/ui/Title.tscn"
const SEGMENT_COUNT := 12
const MIN_LOAD_TIME := 0.65
const FADE_DURATION := 0.18
const C_LIT := Color("#ffc857")
const C_DIM := Color("#4a4246")

@onready var status_label: Label = $StatusLabel
@onready var segments_box: HBoxContainer = $ProgressBarFrame/Segments
@onready var fade_overlay: ColorRect = $FadeOverlay

var _segments: Array[ColorRect] = []
var _elapsed := 0.0
var _done := false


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

	ResourceLoader.load_threaded_request(TARGET_SCENE)
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(fade_overlay, "color:a", 0.0, FADE_DURATION)


func _process(delta: float) -> void:
	if _done:
		return
	_elapsed += delta
	var progress_arr := []
	var load_status := ResourceLoader.load_threaded_get_status(TARGET_SCENE, progress_arr)
	var ready_to_finish := load_status != ResourceLoader.THREAD_LOAD_IN_PROGRESS
	var real_progress: float = 1.0 if ready_to_finish else (float(progress_arr[0]) if not progress_arr.is_empty() else 0.0)
	var visual_progress := minf(real_progress, clampf(_elapsed / MIN_LOAD_TIME, 0.0, 1.0))
	_set_progress(visual_progress)

	if ready_to_finish and _elapsed >= MIN_LOAD_TIME:
		_done = true
		_set_progress(1.0)
		var packed: PackedScene = ResourceLoader.load_threaded_get(TARGET_SCENE) as PackedScene if load_status == ResourceLoader.THREAD_LOAD_LOADED else null
		var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(fade_overlay, "color:a", 1.0, FADE_DURATION)
		await tween.finished
		if packed != null:
			get_tree().change_scene_to_packed(packed)
		else:
			get_tree().change_scene_to_file(TARGET_SCENE)


func _set_progress(ratio: float) -> void:
	var pct := int(roundf(clampf(ratio, 0.0, 1.0) * 100.0))
	status_label.text = "Loading Kitchen... %d%%" % pct
	var lit := int(floor(clampf(ratio, 0.0, 1.0) * SEGMENT_COUNT))
	for i in SEGMENT_COUNT:
		_segments[i].color = C_LIT if i < lit else C_DIM
