extends CanvasLayer

const UI = preload("res://game/ui/style.gd")
const THEME = preload("res://game/ui/diner_hud_theme.tres")
const RED := Color("#e63946")

var show_station_stats := false
var overlay: Control
var message: Panel
var station_stats: Panel
var station_score: Label
var station_timer: Label
var warning_tint: ColorRect


func _ready() -> void:
	layer = 4
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.theme = THEME
	overlay.position = Display.FRAME.position
	overlay.scale = Vector2.ONE / Display.ART_SCALE
	overlay.size = Display.DESIGN_SIZE
	add_child(overlay)

	message = UI.panel(overlay, Rect2(740, 20, 440, 52), UI.PAPER, UI.INK)
	var alert := UI.label(message, "Halfway rush! 2× points", Rect2(0, 0, 440, 52), 30, UI.INK)
	alert.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	alert.mouse_filter = Control.MOUSE_FILTER_IGNORE

	station_stats = UI.panel(overlay, Rect2(1432, 20, 432, 52), UI.CREAM, UI.INK)
	station_score = UI.label(station_stats, "", Rect2(16, 0, 264, 52), 26, UI.INK)
	station_timer = UI.label(station_stats, "", Rect2(312, 0, 104, 52), 28, UI.INK)
	station_score.mouse_filter = Control.MOUSE_FILTER_IGNORE
	station_timer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	warning_tint = ColorRect.new()
	warning_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(warning_tint, overlay, Rect2(Vector2.ZERO, Display.DESIGN_SIZE))
	clear()


func _process(_delta: float) -> void:
	if not Session.rush_active():
		clear()
		return
	overlay.show()
	message.visible = Session.time_left > Session.rush_threshold() - 3.5
	station_stats.visible = show_station_stats
	var seconds := ceili(Session.time_left)
	station_score.text = "SCORE %d   2×" % Session.score
	station_timer.text = "%02d:%02d" % [seconds / 60, seconds % 60]
	station_timer.add_theme_color_override("font_color", RED if Session.critical_time() else UI.INK)
	warning_tint.visible = Session.critical_time()
	var phase := clampf(Session.warning_phase() / 1.25, 0.0, 1.0)
	var color := RED
	color.a = 0.035 + 0.14 * sin(phase * PI)
	warning_tint.color = color


func clear() -> void:
	overlay.hide()
	message.hide()
	station_stats.hide()
	warning_tint.hide()
