extends CanvasLayer

const UI = preload("res://game/ui/style.gd")
const THEME = preload("res://game/ui/diner_hud_theme.tres")
const RED := Color("#e63946")
const AMBER := Color("#ffb703")
const GREEN := Color("#4caf50")
const TRACK_BG := Color("#2a1f1d")
const BOLD_FONT = preload("res://assets/fonts/PixelifySans-Bold.ttf")
const MAX_TICKET_INDICATORS := 3
const TICKET_FILL_WIDTH := 20.0

var show_station_stats := false
var has_active_spills := false
var overlay: Control
var message: Panel
var message_label: Label
var station_stats: Panel
var station_score: Label
var station_timer: Label
var warning_tint: ColorRect
var ticket_bars: Array[Dictionary] = []
var critical_badge: Panel
var critical_label: Label
var spill_badge: Panel
var _critical_flash_time := 0.0
var _critical_style_alert: StyleBoxFlat
var _critical_style_flash: StyleBoxFlat


class SpillIcon extends Control:
	func _draw() -> void:
		draw_rect(Rect2(2, 11, 16, 6), Color("#2a1f1d"))
		draw_rect(Rect2(4, 9, 12, 8), Color("#2a1f1d"))
		draw_rect(Rect2(3, 12, 14, 4), Color("#735148"))
		draw_rect(Rect2(5, 10, 10, 6), Color("#9a694f"))
		draw_rect(Rect2(13, 8, 4, 3), Color("#735148"))
		draw_rect(Rect2(9, 2, 2, 5), Color("#e63946"))
		draw_rect(Rect2(9, 8, 2, 2), Color("#e63946"))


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
	message_label = UI.label(message, "Halfway rush! 2× points", Rect2(0, 0, 440, 52), 30, UI.INK)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	station_stats = UI.panel(overlay, Rect2(1224, 20, 640, 52), UI.CREAM, UI.INK)
	_build_station_strip()

	warning_tint = ColorRect.new()
	warning_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(warning_tint, overlay, Rect2(Vector2.ZERO, Display.DESIGN_SIZE))
	clear()


func _build_station_strip() -> void:
	for i in MAX_TICKET_INDICATORS:
		var track := UI.panel(station_stats, Rect2(12 + i * 33, 17, 30, 18), TRACK_BG, UI.INK)
		var pip := ColorRect.new()
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.place(pip, track, Rect2(2, 2, 5, 14))
		var fill := ColorRect.new()
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.place(fill, track, Rect2(8, 3, TICKET_FILL_WIDTH, 12))
		track.hide()
		ticket_bars.append({"root": track, "pip": pip, "fill": fill})

	_critical_style_alert = UI.box(RED, UI.INK, 2)
	_critical_style_alert.anti_aliasing = false
	_critical_style_flash = UI.box(AMBER, UI.INK, 2)
	_critical_style_flash.anti_aliasing = false

	critical_badge = UI.panel(station_stats, Rect2(114, 11, 102, 30), RED, UI.INK)
	critical_badge.add_theme_stylebox_override("panel", _critical_style_alert)
	critical_label = UI.apply_numeral_font(UI.label(critical_badge, "! CRITICAL", Rect2(0, 0, 102, 30), 14, Color("#fff8eb")))
	critical_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	critical_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	critical_badge.hide()

	spill_badge = UI.panel(station_stats, Rect2(222, 11, 82, 30), AMBER, UI.INK)
	var spill_icon := SpillIcon.new()
	spill_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(spill_icon, spill_badge, Rect2(5, 5, 20, 20))
	var spill_label := UI.label(spill_badge, "SPILL", Rect2(26, 0, 52, 30), 14, UI.INK)
	spill_label.add_theme_font_override("font", BOLD_FONT)
	spill_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spill_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spill_badge.hide()

	station_score = UI.apply_numeral_font(UI.label(station_stats, "", Rect2(312, 0, 202, 52), 22, UI.INK))
	station_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	station_score.mouse_filter = Control.MOUSE_FILTER_IGNORE
	station_timer = UI.apply_numeral_font(UI.label(station_stats, "", Rect2(522, 0, 104, 52), 24, UI.INK))
	station_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	station_timer.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if not Session.running or Session.time_left <= 0.0:
		clear()
		return
	_update_overlay_visibility(delta)


func _update_overlay_visibility(delta: float) -> void:
	var rush := Session.rush_active()
	var critical := Session.critical_time()
	var show_rush_banner := Session.rush_banner_active()
	var show_strip := show_station_stats

	overlay.visible = show_rush_banner or show_strip or critical
	message.visible = show_rush_banner
	if show_rush_banner:
		message_label.text = "Rush surge! 2× points" if Session.endless_mode else "Halfway rush! 2× points"
	station_stats.visible = show_strip

	if show_strip:
		_sync_status_strip(delta, rush, critical)
	_sync_warning_tint(critical)


func _sync_status_strip(delta: float, rush: bool, critical: bool) -> void:
	var seconds := maxi(0, floori(Session.clock)) if Session.endless_mode else maxi(0, ceili(Session.time_left))
	station_score.text = "SCORE %d  2×" % Session.score if rush else "SCORE %d" % Session.score
	station_timer.text = "%02d:%02d" % [seconds / 60, seconds % 60]
	station_timer.add_theme_color_override("font_color", RED if critical else UI.INK)
	_sync_ticket_indicators(delta)
	spill_badge.visible = _has_diner_spills()


func _sync_ticket_indicators(delta: float) -> void:
	var active_tickets := Session.orders.snapshot()
	var any_critical := false
	for i in MAX_TICKET_INDICATORS:
		var bar := ticket_bars[i]
		var root: Panel = bar.root
		if i >= active_tickets.size():
			root.hide()
			continue
		var ticket: Dictionary = active_tickets[i]
		var max_patience := maxf(0.001, float(ticket.get("max_patience", Session.patience_seconds)))
		var ratio := clampf(float(ticket.left) / max_patience, 0.0, 1.0)
		var slot_idx := UI.ticket_slot_index(ticket)
		var pip: ColorRect = bar.pip
		var fill: ColorRect = bar.fill
		pip.color = UI.order_accent(slot_idx)
		fill.size.x = maxf(2.0, roundf(TICKET_FILL_WIDTH * ratio))
		if ratio <= 0.25:
			fill.color = RED
			any_critical = true
		elif ratio <= 0.50:
			fill.color = AMBER
		else:
			fill.color = GREEN
		root.show()

	critical_badge.visible = any_critical
	if any_critical:
		_critical_flash_time += delta
		var flash_phase := sin(_critical_flash_time * 8.0) >= 0.0
		critical_badge.add_theme_stylebox_override("panel", _critical_style_alert if flash_phase else _critical_style_flash)
		critical_label.add_theme_color_override("font_color", Color("#fff8eb") if flash_phase else UI.INK)
	else:
		_critical_flash_time = 0.0


func _has_diner_spills() -> bool:
	if has_active_spills:
		return true
	var parent := get_parent()
	if parent != null and "cleaning" in parent and parent.cleaning != null:
		return parent.cleaning.tree != null
	return false


func _sync_warning_tint(critical: bool) -> void:
	warning_tint.visible = critical
	if not critical:
		return
	var phase := clampf(Session.warning_phase() / 1.25, 0.0, 1.0)
	var color := RED
	color.a = 0.035 + 0.14 * sin(phase * PI)
	warning_tint.color = color


func clear() -> void:
	_critical_flash_time = 0.0
	if overlay:
		overlay.hide()
	if message:
		message.hide()
	if station_stats:
		station_stats.hide()
	if critical_badge:
		critical_badge.hide()
	if spill_badge:
		spill_badge.hide()
	if warning_tint:
		warning_tint.hide()
