extends Control

signal dev_finish_requested

const UI = preload("res://game/ui/style.gd")
const ORDER_TICKET_SCENE = preload("res://game/ui/OrderTicket.tscn")
const SHIFT_RESULTS_SCENE = preload("res://game/ui/ShiftResults.tscn")
const ART = preload("res://game/world/customer_art.gd")
const STAR_EMPTY = preload("res://assets/sprites/ui/icon_star_empty.svg")
const STAR_FILLED = preload("res://assets/sprites/ui/icon_star_filled.svg")

const MAX_VISIBLE_TICKETS := 3
const PATIENCE_TRACK_INNER_WIDTH := 172.0
const COLOR_NORMAL_FILL := Color("#4caf50")
const COLOR_NORMAL_BADGE := Color("#4ca58b")
const COLOR_WARNING := Color("#ffb703")
const COLOR_CRITICAL := Color("#e63946")

@onready var hud_root: Control = $HudRoot
@onready var empty_queue_card: PanelContainer = $HudRoot/OrderQueueArea/EmptyQueueCard
@onready var tickets_row: Control = $HudRoot/OrderQueueArea/TicketsRow
@onready var score_value: Label = $HudRoot/StatsHUD/ScorePill/HBox/Value
@onready var petot_value: Label = $HudRoot/StatsHUD/PetotCounter/HBox/Value
@onready var timer_value: Label = $HudRoot/StatsHUD/LevelTimer/HBox/Value
@onready var pause_button: Button = $HudRoot/StatsHUD/PauseButton
@onready var held_plate_hud: Panel = $HudRoot/HeldPlateHUD
@onready var held_plate_status: Label = $HudRoot/HeldPlateHUD/HeldPlateStatus
@onready var plate_icon: TextureRect = $HudRoot/HeldPlateHUD/PlateSlot/PlateIcon
@onready var plate_empty_label: Label = $HudRoot/HeldPlateHUD/PlateSlot/EmptyLabel
@onready var hint_panel: PanelContainer = $HudRoot/HintArea
@onready var hint_instruction: Label = $HudRoot/HintArea/VBox/Instruction
@onready var notice_banner: PanelContainer = $HudRoot/NoticeBanner
@onready var notice_label: Label = $HudRoot/NoticeBanner/NoticeLabel
@onready var pause_menu: Control = $HudRoot/PauseMenu
@onready var tutorial_overlay: Control = $HudRoot/TutorialOverlay

var cards: Array[PanelContainer] = []
var tickets: Array = []
var banner_time := 0.0
var _showing_results := false
var _badge_styles: Dictionary = {}
var _rush_badge: PanelContainer
var _star_target: Label
var _dev_complete: Button
var _touch_hints := false
var _star_icons: Array[TextureRect] = []
var _shown_stars := 0
var _shown_score := 0.0
var _score_goal := 0
var _score_tween: Tween
var _plate_tween: Tween
var _plate_bounce_pending := false
var _hint_key: Panel
var _hint_key_text: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Compensate for Display autoload's legacy 990x540 scale so the 1920x1080 HUD
	# renders 1:1 without changing global viewport settings or other screens.
	hud_root.scale = Vector2.ONE / Display.ART_SCALE

	_badge_styles["normal"] = _make_badge_style(COLOR_NORMAL_BADGE)
	_badge_styles["warning"] = _make_badge_style(COLOR_WARNING)
	_badge_styles["critical"] = _make_badge_style(COLOR_CRITICAL)
	_rush_badge = PanelContainer.new()
	_rush_badge.add_theme_stylebox_override("panel", _make_badge_style(UI.AMBER))
	_rush_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var multiplier := Label.new()
	multiplier.text = "2×"
	multiplier.theme_type_variation = &"PromptLabel"
	multiplier.add_theme_color_override("font_color", UI.INK)
	multiplier.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rush_badge.add_child(multiplier)
	score_value.get_parent().add_child(_rush_badge)
	_rush_badge.hide()
	var star_panel := UI.panel(held_plate_hud, Rect2(-218, 0, 205, 66), UI.CREAM, UI.INK)
	_star_target = UI.label(star_panel, "", Rect2(0, 24, 205, 40), 22, UI.INK)
	_star_target.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_star_target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 3:
		_star_icons.append(UI.texture(star_panel, STAR_EMPTY, Rect2(66 + i * 27, 5, 20, 20)))
	score_value.custom_minimum_size.x = 60
	score_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var rail := UI.panel($HudRoot/OrderQueueArea, Rect2(0, 48, 1020, 13), Color("#4d594e"), UI.INK)
	$HudRoot/OrderQueueArea.move_child(rail, tickets_row.get_index())
	var hint_style := UI.box(UI.CREAM, UI.TEAL, 5)
	hint_style.anti_aliasing = false
	hint_style.content_margin_left = 14.0
	hint_style.content_margin_right = 14.0
	hint_style.content_margin_top = 7.0
	hint_style.content_margin_bottom = 7.0
	hint_panel.add_theme_stylebox_override("panel", hint_style)
	var hint_row := HBoxContainer.new()
	hint_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_row.add_theme_constant_override("separation", 8)
	var hint_column := hint_instruction.get_parent()
	hint_column.add_child(hint_row)
	_hint_key = UI.panel(hint_row, Rect2(0, 0, 36, 28), UI.TEAL, UI.DARK)
	_hint_key.custom_minimum_size = Vector2(36, 28)
	_hint_key_text = UI.label(_hint_key, "E", Rect2(0, 0, 36, 28), 17)
	_hint_key_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_key.hide()
	hint_instruction.reparent(hint_row, false)

	# Developer shortcut attachment. Remove this block with dev_complete_dish.gd.
	if OS.is_debug_build() or OS.has_feature("editor"):
		var dev_script = preload("res://game/ui/dev_complete_dish.gd")
		var dev_layer := CanvasLayer.new()
		dev_layer.layer = 3
		add_child(dev_layer)
		var dev_root := Control.new()
		dev_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dev_root.theme = theme
		dev_root.position = Vector2(56, 48) / Display.ART_SCALE
		dev_root.scale = Vector2.ONE / Display.ART_SCALE
		dev_layer.add_child(dev_root)
		var debug_panel := UI.panel(dev_root, Rect2(187, 0, 386, 40), Color("#3e4b43"), UI.INK)
		_dev_complete = dev_script.new()
		dev_root.add_child(_dev_complete)
		var finish := dev_script.new()
		finish.finish_level = true
		finish.finish_requested.connect(dev_finish_requested.emit)
		dev_root.add_child(finish)
		finish.visibility_changed.connect(func(): debug_panel.visible = finish.visible)
		debug_panel.visible = finish.visible

	pause_button.accessibility_name = "Pause"
	pause_button.pressed.connect(_on_pause_pressed)
	UI.press_motion(pause_button)

	Session.orders_changed.connect(sync)
	Session.stats_changed.connect(_sync_stats)
	Session.plated.connect(_animate_held_plate)
	Session.notice.connect(announce)
	_sync_stats()
	sync()


func _make_badge_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	style.anti_aliasing = false
	return style


func _on_pause_pressed() -> void:
	Audio.cue("tap")
	pause_button.release_focus()
	open_pause()


func is_paused() -> bool:
	return is_instance_valid(pause_menu) and pause_menu.visible


func open_tutorial() -> void:
	if is_instance_valid(tutorial_overlay) and not tutorial_overlay.visible:
		tutorial_overlay.open()


func open_pause() -> void:
	if not Session.running or is_paused() or (is_instance_valid(tutorial_overlay) and tutorial_overlay.visible):
		return
	hud_root.show()
	pause_menu.z_index = 10
	pause_menu.open()


func close_pause() -> void:
	if is_paused():
		pause_menu.close()


func toggle_pause() -> void:
	if is_paused():
		close_pause()
	else:
		open_pause()


func _sync_stats() -> void:
	if Session.score != _score_goal:
		var gained := Session.score > _score_goal
		_score_goal = Session.score
		if _score_tween:
			_score_tween.kill()
		if gained:
			_score_tween = create_tween()
			_score_tween.tween_method(_draw_score, _shown_score, float(_score_goal), 0.36).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		else:
			_draw_score(_score_goal)
	petot_value.text = "%03d" % Session.petot
	var quota := Session.next_star_quota()
	_star_target.text = "%d / %d" % [Session.score, quota] if quota > 0 else "ALL STARS"
	var stars := Session.stars_for_points(Session.score)
	for i in _star_icons.size():
		var icon := _star_icons[i]
		icon.texture = STAR_FILLED if i < stars else STAR_EMPTY
		if i < stars and i >= _shown_stars:
			icon.pivot_offset = icon.size / 2.0
			var pop := icon.create_tween()
			pop.tween_property(icon, "scale", Vector2(1.33, 1.33), 0.09)
			pop.tween_property(icon, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)
			var glint := UI.label(icon, "✦", Rect2(14, -10, 18, 18), 15, UI.AMBER)
			var flash := glint.create_tween()
			flash.tween_property(glint, "modulate:a", 0.0, 0.3)
			flash.tween_callback(glint.queue_free)
	_shown_stars = stars


func _draw_score(value: float) -> void:
	_shown_score = value
	score_value.text = str(roundi(value))


func sync() -> void:
	tickets = Session.orders.snapshot()
	var visible_count := mini(tickets.size(), MAX_VISIBLE_TICKETS)
	empty_queue_card.visible = visible_count == 0

	var remaining: Dictionary = {}
	for card in cards:
		remaining[card.get_meta("ticket_id")] = card
	cards.clear()

	for i in visible_count:
		var ticket: Dictionary = tickets[i]
		var target := Vector2(i * 344, 0)
		var card: PanelContainer = remaining.get(ticket.id)
		if card:
			remaining.erase(ticket.id)
		else:
			card = ORDER_TICKET_SCENE.instantiate()
			tickets_row.add_child(card)
			card.set_meta("ticket_id", ticket.id)
			card.position = target + Vector2(18, -14)
			card.modulate.a = 0.0
			var clip := UI.panel(card.get_node("VBox/SummaryRow/PortraitSlot"), Rect2(0, -21, 62, 17), UI.PAPER, UI.INK)
			clip.name = "TicketClip"
		cards.append(card)
		var clip_panel: Panel = card.get_node("VBox/SummaryRow/PortraitSlot/TicketClip")
		clip_panel.add_theme_stylebox_override("panel", UI.box(UI.AMBER if i == 0 else Color("#aab0a1"), UI.INK))
		if card.position != target or card.modulate.a < 1.0:
			var motion: Tween = card.get_meta("motion") if card.has_meta("motion") else null
			if motion and motion.is_running() and card.get_meta("target", Vector2.INF) != target:
				motion.kill()
			if not motion or not motion.is_running():
				motion = card.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				motion.tween_property(card, "position", target, 0.22)
				motion.tween_property(card, "modulate:a", 1.0, 0.16)
				card.set_meta("motion", motion)
				card.set_meta("target", target)
		var meta := card.get_node("VBox/SummaryRow/DishBox/TicketMeta") as Label
		var dish := card.get_node("VBox/SummaryRow/DishBox/DishLabel") as Label
		var status: String = "NEXT" if i == 0 else ticket.status.to_upper()
		if i == 0 and ticket.status == "Ready":
			status = "NEXT · READY"
		meta.text = "#%02d  •  %s" % [ticket.id, status]
		dish.text = ticket.dish
		var dish_icon := card.get_node("VBox/SummaryRow/DishIcon") as TextureRect
		dish_icon.texture = UI.dish_icon(ticket.dish)
		var portrait := card.get_node("VBox/SummaryRow/PortraitSlot/CustomerIcon") as TextureRect
		if not portrait.texture is AtlasTexture:
			portrait.texture = ART.animations(ART.atlas_for(ticket.customer)).get_frame_texture(&"idle", 0)

	for departing in remaining.values():
		var previous: Tween = departing.get_meta("motion") if departing.has_meta("motion") else null
		if previous:
			previous.kill()
		departing.z_index = 1
		var lift: Tween = departing.create_tween().set_parallel()
		lift.tween_property(departing, "position:y", departing.position.y - 31.0, 0.20)
		lift.tween_property(departing, "modulate:a", 0.0, 0.20)
		lift.chain().tween_callback(departing.queue_free)

	_sync_stats()
	_sync_held_plate()
	_update_ticket_patience()


func _sync_held_plate() -> void:
	if Session.hand.is_empty():
		_plate_bounce_pending = false
		held_plate_status.text = "EMPTY"
		plate_icon.texture = null
		plate_icon.visible = false
		plate_empty_label.visible = true
	else:
		var dish_name: String = Session.hand.dish
		held_plate_status.text = "#%02d%s" % [Session.hand.order, "" if Session.hand.quality else " POOR"]
		plate_icon.texture = UI.dish_icon(dish_name)
		plate_icon.visible = true
		plate_empty_label.visible = false


func _animate_held_plate(_dish: String) -> void:
	_plate_bounce_pending = true


func _settle_held_plate() -> void:
	_plate_bounce_pending = false
	if _plate_tween:
		_plate_tween.kill()
	plate_icon.pivot_offset = plate_icon.size / 2.0
	plate_icon.scale = Vector2(0.80, 0.80)
	_plate_tween = plate_icon.create_tween()
	_plate_tween.tween_property(plate_icon, "scale", Vector2(1.13, 1.13), 0.15).set_trans(Tween.TRANS_QUAD)
	_plate_tween.tween_property(plate_icon, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK)


func _process(delta: float) -> void:
	if _plate_bounce_pending and hud_root.visible and plate_icon.visible:
		_settle_held_plate()
	_update_ticket_patience()
	var total_sec := maxi(0, ceili(Session.time_left))
	timer_value.text = "%02d:%02d" % [total_sec / 60, total_sec % 60]
	timer_value.add_theme_color_override("font_color", COLOR_CRITICAL if Session.critical_time() else Color("#2a1f1d"))
	_rush_badge.visible = Session.final_minute()
	banner_time = maxf(0.0, banner_time - delta)
	notice_banner.modulate.a = minf(1.0, banner_time * 3.0)
	notice_banner.visible = notice_banner.modulate.a > 0.01


func _update_ticket_patience() -> void:
	var max_patience := maxf(0.001, Session.patience_seconds)
	for i in mini(tickets.size(), cards.size()):
		var ticket: Dictionary = tickets[i]
		var ratio := clampf(float(ticket.left) / max_patience, 0.0, 1.0)
		var card := cards[i]
		var fill := card.get_node("VBox/PatienceRow/PatienceTrack/PatienceFill") as ColorRect
		var badge := card.get_node("VBox/PatienceRow/UrgencyBadge") as PanelContainer
		var badge_label := card.get_node("VBox/PatienceRow/UrgencyBadge/UrgencyLabel") as Label

		fill.size.x = maxf(0.0, roundf(PATIENCE_TRACK_INNER_WIDTH * ratio))
		if ratio <= 0.25:
			fill.color = COLOR_CRITICAL
			badge.add_theme_stylebox_override("panel", _badge_styles["critical"])
			badge_label.text = "! CRITICAL"
		elif ratio <= 0.50:
			fill.color = COLOR_WARNING
			badge.add_theme_stylebox_override("panel", _badge_styles["warning"])
			badge_label.text = "WARNING"
		else:
			fill.color = COLOR_NORMAL_FILL
			badge.add_theme_stylebox_override("panel", _badge_styles["normal"])
			badge_label.text = "NORMAL"


func update_guide(_diner, _in_kitchen: bool, cooking: bool, touch: bool) -> void:
	_touch_hints = touch
	if _dev_complete:
		_dev_complete.available_in_view = not cooking
	if _showing_results:
		hud_root.visible = true
		return
	hud_root.visible = Session.running and not cooking


func show_results(diner, retry: Callable) -> void:
	_showing_results = true
	hud_root.visible = true
	$HudRoot/OrderQueueArea.visible = false
	$HudRoot/StatsHUD.visible = false
	held_plate_hud.visible = false
	hint_panel.visible = false
	notice_banner.visible = false
	var results := SHIFT_RESULTS_SCENE.instantiate()
	hud_root.add_child(results)
	results.setup(diner, retry)


func hint(value: String) -> void:
	if _showing_results:
		return
	hint_panel.position = Vector2(56, 606 if _touch_hints else 924)
	if value.is_empty():
		return
	var key_length := 4 if value.begins_with("E   ") else (6 if value.begins_with("USE   ") else 0)
	_hint_key.visible = key_length > 0
	if key_length > 0:
		_hint_key_text.text = "E" if key_length == 4 else "USE"
	hint_instruction.text = value.substr(key_length)


func announce(message: String) -> void:
	notice_label.text = message
	banner_time = 3.5
	notice_banner.visible = true
	notice_banner.modulate.a = 0.0
	notice_banner.create_tween().tween_property(notice_banner, "modulate:a", 1.0, 0.16)
