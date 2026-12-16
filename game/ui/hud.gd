extends Control

const UI = preload("res://game/ui/style.gd")
const TrayBelt = preload("res://game/ui/tray_belt.gd")
const CUSTOMER_ART = preload("res://game/world/customer_art.gd")
const ORDER_TICKET_SCENE = preload("res://game/ui/OrderTicket.tscn")
const SHIFT_RESULTS_SCENE = preload("res://game/ui/ShiftResults.tscn")
var guests: Dictionary = {}
const STAR_EMPTY = preload("res://assets/sprites/ui/icon_star_empty.svg")
const STAR_FILLED = preload("res://assets/sprites/ui/icon_star_filled.svg")
const FONT_BOLD = preload("res://assets/fonts/PixelifySans-Bold.ttf")
const FONT_SEMIBOLD = preload("res://assets/fonts/PixelifySans-SemiBold.ttf")

const MAX_VISIBLE_TICKETS := 3
const TIP_DURATION := 5.0
const COLOR_NORMAL_FILL := Color("#4caf50")
const COLOR_NORMAL_BADGE := Color("#4ca58b")
const COLOR_WARNING := Color("#ffb703")
const COLOR_CRITICAL := Color("#e63946")
const ARCHETYPE_LABELS := {Session.ARCHETYPE_COMMUTER: "FAST", Session.ARCHETYPE_CRITIC: "CRITIC"}

@onready var hud_root: Control = $HudRoot
@onready var empty_queue_card: PanelContainer = $HudRoot/OrderQueueArea/EmptyQueueCard
@onready var ticket_stack: VBoxContainer = $HudRoot/OrderQueueArea/TicketStack
@onready var score_value: Label = $HudRoot/StatsHUD/ScorePill/HBox/Value
@onready var petot_value: Label = $HudRoot/StatsHUD/PetotCounter/HBox/Value
@onready var timer_value: Label = $HudRoot/StatsHUD/LevelTimer/HBox/Value
@onready var pause_button: Button = $HudRoot/StatsHUD/PauseButton
@onready var hint_panel: PanelContainer = $HudRoot/HintArea
@onready var hint_instruction: Label = $HudRoot/HintArea/VBox/Instruction
@onready var notice_banner: PanelContainer = $HudRoot/NoticeBanner
@onready var notice_label: Label = $HudRoot/NoticeBanner/NoticeLabel
@onready var pause_menu: Control = $HudRoot/PauseMenu
@onready var tutorial_overlay: Control = $HudRoot/TutorialOverlay

var cards: Array[PanelContainer] = []
var tickets: Array = []
var banner_time := 0.0
var achievement_banner := false
var _showing_results := false
var _badge_styles: Dictionary = {}
var _rush_badge: PanelContainer
var _star_target: Label
var _endless_header: Label
var _touch_hints := false
var _star_icons: Array[TextureRect] = []
var _shown_stars := 0
var _shown_score := 0.0
var _score_goal := 0
var _score_tween: Tween
var tray_belt: Control
var star_panel: Panel
var satisfaction_panel: Panel
var satisfaction_fill: ColorRect
var satisfaction_label: Label
var _hint_key: Panel
var _hint_key_text: Label
var _tip_layer: CanvasLayer
var tip_banner: PanelContainer
var tip_label: Label
var tip_time := 0.0
var _tip_tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Compensate for Display autoload's legacy 990x540 scale so the 1920x1080 HUD
	# renders 1:1 without changing global viewport settings or other screens.
	hud_root.scale = Vector2.ONE / Display.ART_SCALE

	_badge_styles["normal"] = _make_badge_style(COLOR_NORMAL_BADGE, 4.0, 0.0)
	_badge_styles["warning"] = _make_badge_style(COLOR_WARNING, 4.0, 0.0)
	_badge_styles["critical"] = _make_badge_style(Color("#a52b37"), 4.0, 0.0)
	_badge_styles["FAST"] = _make_badge_style(Color("#a4d9da"), 4.0, 0.0)
	_badge_styles["CRITIC"] = _make_badge_style(UI.AMBER, 4.0, 0.0)
	_rush_badge = PanelContainer.new()
	_rush_badge.add_theme_stylebox_override("panel", _make_badge_style(UI.AMBER))
	_rush_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var multiplier := UI.apply_numeral_font(Label.new())
	multiplier.text = "2×"
	multiplier.theme_type_variation = &"PromptLabel"
	multiplier.add_theme_color_override("font_color", UI.INK)
	multiplier.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rush_badge.add_child(multiplier)
	score_value.get_parent().add_child(_rush_badge)
	_rush_badge.hide()
	star_panel = UI.panel(hud_root, Rect2(1398, 126, 205, 66), UI.CREAM, UI.INK)
	satisfaction_panel = UI.panel(hud_root, Rect2(1619, 126, 245, 66), UI.CREAM, UI.INK)
	satisfaction_label = UI.apply_numeral_font(UI.label(satisfaction_panel, "", Rect2(12, 6, 221, 28), 22, UI.INK))
	satisfaction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var track := UI.panel(satisfaction_panel, Rect2(12, 38, 221, 15), UI.INK, UI.INK)
	satisfaction_fill = ColorRect.new()
	satisfaction_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(satisfaction_fill, track, Rect2(3, 3, 215, 9))
	tray_belt = TrayBelt.new()
	tray_belt.name = "TrayBelt"
	hud_root.add_child(tray_belt)
	_star_target = UI.apply_numeral_font(UI.label(star_panel, "", Rect2(0, 24, 205, 40), 22, UI.INK))
	_star_target.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_star_target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_endless_header = UI.apply_numeral_font(UI.label(star_panel, "", Rect2(0, 4, 205, 24), 16, UI.INK))
	_endless_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_endless_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_endless_header.hide()
	for i in 3:
		_star_icons.append(UI.texture(star_panel, STAR_EMPTY, Rect2(66 + i * 27, 5, 20, 20)))
	score_value.custom_minimum_size.x = 60
	score_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var hint_style := UI.box(UI.CREAM, UI.TEAL, 5)
	hint_style.anti_aliasing = false
	hint_style.content_margin_left = 14.0
	hint_style.content_margin_right = 14.0
	hint_style.content_margin_top = 7.0
	hint_style.content_margin_bottom = 7.0
	hint_panel.add_theme_stylebox_override("panel", hint_style)
	hint_instruction.custom_minimum_size.x = 515
	hint_instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	_build_tip_banner()

	pause_button.accessibility_name = "Pause"
	pause_button.pressed.connect(_on_pause_pressed)
	UI.press_motion(pause_button)

	Session.orders_changed.connect(sync)
	Session.stats_changed.connect(_sync_stats)
	Session.notice.connect(announce)
	Session.achievement_unlocked.connect(_announce_achievement)
	_sync_stats()
	sync()


func _make_badge_style(color: Color, horizontal_margin := 8.0, vertical_margin := 4.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.content_margin_left = horizontal_margin
	style.content_margin_right = horizontal_margin
	style.content_margin_top = vertical_margin
	style.content_margin_bottom = vertical_margin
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
	var satisfaction := Session.satisfaction
	satisfaction_label.text = "Satisfaction %d%%" % satisfaction
	satisfaction_fill.size.x = roundf(215.0 * satisfaction / Session.MAX_SATISFACTION)
	satisfaction_fill.color = COLOR_NORMAL_FILL if satisfaction >= 70 else (COLOR_WARNING if satisfaction >= 35 else COLOR_CRITICAL)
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
	if Session.endless_mode:
		for icon in _star_icons:
			icon.hide()
		_endless_header.show()
		_endless_header.text = "EXPIRED %d / %d" % [Session.endless_expired, Session.ENDLESS_MAX_EXPIRED]
		_endless_header.add_theme_color_override("font_color",
			COLOR_CRITICAL if Session.endless_expired >= Session.ENDLESS_MAX_EXPIRED - 1 else UI.INK)
		_star_target.text = "PLATES %d" % Session.endless_served
		return
	_endless_header.hide()
	for icon in _star_icons:
		icon.show()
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

	var next := Session.next_to_cook()
	for i in visible_count:
		var ticket: Dictionary = tickets[i]
		var card: PanelContainer = remaining.get(ticket.id)
		if card:
			remaining.erase(ticket.id)
		else:
			card = ORDER_TICKET_SCENE.instantiate()
			card.set_meta("ticket_id", ticket.id)
			ticket_stack.add_child(card)
			card.modulate.a = 0.0
			card.create_tween().tween_property(card, "modulate:a", 1.0, 0.16)
		cards.append(card)
		ticket_stack.move_child(card, i)
		card.theme_type_variation = &"FrontTicketCard" if i == 0 else &"TicketCard"

		var slot := UI.ticket_slot_index(ticket)
		var chip := card.get_node("%TicketChip") as PanelContainer
		chip.add_theme_stylebox_override("panel", _make_badge_style(UI.order_accent(slot), 4.0, 0.0))
		var number := card.get_node("%TicketNumber") as Label
		number.text = "#%02d" % ticket.id
		number.add_theme_color_override("font_color", UI.order_accent_text(slot))

		var status := card.get_node("%TicketStatus") as Label
		status.text = "NEXT" if is_same(ticket, next) and ticket.status == "Waiting" else ticket.status.to_upper()
		var dish := card.get_node("%DishLabel") as Label
		dish.text = ticket.dish
		var dish_icon := card.get_node("%DishIcon") as TextureRect
		dish_icon.texture = UI.dish_icon(ticket.dish)

		var archetype: String = ticket.get("archetype", Session.ARCHETYPE_REGULAR)
		var archetype_badge := card.get_node("%ArchetypeBadge") as PanelContainer
		archetype_badge.visible = ARCHETYPE_LABELS.has(archetype)
		if archetype_badge.visible:
			var archetype_label := card.get_node("%ArchetypeLabel") as Label
			archetype_label.text = ARCHETYPE_LABELS[archetype]
			archetype_badge.add_theme_stylebox_override("panel", _badge_styles[archetype_label.text])

		var guest = guests.get(ticket.customer)
		if is_instance_valid(guest):
			var idle := guest.sprite.sprite_frames.get_frame_texture(&"idle", 0) as AtlasTexture
			if idle:
				var head := CUSTOMER_ART.head_portrait(idle)
				if head:
					var portrait := card.get_node("%CustomerIcon") as TextureRect
					portrait.texture = head

	for departing in remaining.values():
		ticket_stack.remove_child(departing)
		departing.queue_free()

	_sync_stats()
	_update_ticket_patience()


func _process(delta: float) -> void:
	_update_ticket_patience()
	var total_sec := maxi(0, floori(Session.clock)) if Session.endless_mode else maxi(0, ceili(Session.time_left))
	timer_value.text = "%02d:%02d" % [total_sec / 60, total_sec % 60]
	timer_value.add_theme_color_override("font_color", COLOR_CRITICAL if Session.critical_time() else Color("#2a1f1d"))
	_rush_badge.visible = Session.rush_active()
	banner_time = maxf(0.0, banner_time - delta)
	if banner_time == 0.0:
		achievement_banner = false
	notice_banner.modulate.a = minf(1.0, banner_time * 3.0)
	notice_banner.visible = notice_banner.modulate.a > 0.01
	if tip_time > 0.0:
		tip_time = maxf(0.0, tip_time - delta)
		if tip_time < 0.35:
			tip_banner.modulate.a = clampf(tip_time / 0.35, 0.0, 1.0)
		if tip_time <= 0.0:
			tip_banner.visible = false


func _update_ticket_patience() -> void:
	for i in cards.size():
		var ticket: Dictionary = tickets[i]
		var max_patience := maxf(0.001, float(ticket.get("max_patience", Session.patience_seconds)))
		var ratio := clampf(float(ticket.left) / max_patience, 0.0, 1.0)
		var card := cards[i]
		var fill := card.get_node("%PatienceFill") as ColorRect
		var badge := card.get_node("%UrgencyBadge") as PanelContainer
		var label := card.get_node("%UrgencyLabel") as Label

		fill.anchor_right = ratio
		var state := "normal"
		var caption := "NORMAL"
		var fill_color := COLOR_NORMAL_FILL
		if ratio <= 0.25:
			state = "critical"
			caption = "CRITICAL"
			fill_color = COLOR_CRITICAL
		elif ratio <= 0.50:
			state = "warning"
			caption = "WARNING"
			fill_color = COLOR_WARNING
		fill.color = fill_color
		var style: StyleBoxFlat = _badge_styles[state]
		if badge.get_theme_stylebox("panel") != style:
			badge.add_theme_stylebox_override("panel", style)
			label.text = caption
			label.add_theme_color_override("font_color", Color("#fff8eb") if state == "critical" else UI.INK)


func update_guide(cooking: bool, touch: bool) -> void:
	_touch_hints = touch
	if _showing_results or achievement_banner:
		hud_root.visible = true
		return
	hud_root.visible = Session.running and not cooking


func show_results(diner, retry: Callable) -> void:
	_showing_results = true
	hud_root.visible = true
	$HudRoot/OrderQueueArea.visible = false
	$HudRoot/StatsHUD.visible = false
	tray_belt.hide()
	star_panel.hide()
	satisfaction_panel.hide()
	hint_panel.visible = false
	notice_banner.visible = achievement_banner
	tip_time = 0.0
	if is_instance_valid(tip_banner):
		tip_banner.visible = false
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
	if not achievement_banner:
		_show_notice(message)


func _announce_achievement(title: String) -> void:
	achievement_banner = true
	_show_notice("Achievement unlocked   •   %s" % title)


func _show_notice(message: String) -> void:
	notice_label.text = message
	banner_time = 3.5
	notice_banner.visible = true
	notice_banner.modulate.a = 0.0
	notice_banner.create_tween().tween_property(notice_banner, "modulate:a", 1.0, 0.16)


func _build_tip_banner() -> void:
	_tip_layer = CanvasLayer.new()
	_tip_layer.name = "TipLayer"
	_tip_layer.layer = 5
	add_child(_tip_layer)

	var tip_canvas := Control.new()
	tip_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_canvas.theme = hud_root.theme
	tip_canvas.position = Vector2.ZERO
	tip_canvas.scale = Vector2.ONE / Display.ART_SCALE
	tip_canvas.size = Display.DESIGN_SIZE
	_tip_layer.add_child(tip_canvas)

	tip_banner = PanelContainer.new()
	tip_banner.name = "TipBanner"
	tip_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_banner.position = Vector2(264, 16)
	tip_banner.custom_minimum_size = Vector2(936, 68)
	var banner_style := UI.box(Color("#fff3cc"), UI.INK, 4)
	banner_style.anti_aliasing = false
	banner_style.set_corner_radius_all(6)
	banner_style.content_margin_left = 16.0
	banner_style.content_margin_right = 20.0
	banner_style.content_margin_top = 10.0
	banner_style.content_margin_bottom = 10.0
	tip_banner.add_theme_stylebox_override("panel", banner_style)
	tip_banner.visible = false
	tip_canvas.add_child(tip_banner)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	tip_banner.add_child(row)

	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var badge_style := UI.box(UI.TEAL, UI.INK, 3)
	badge_style.anti_aliasing = false
	badge_style.set_corner_radius_all(4)
	badge_style.content_margin_left = 10.0
	badge_style.content_margin_right = 10.0
	badge_style.content_margin_top = 4.0
	badge_style.content_margin_bottom = 4.0
	badge.add_theme_stylebox_override("panel", badge_style)
	row.add_child(badge)

	var badge_label := Label.new()
	badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_label.text = "TIP"
	badge_label.add_theme_font_override("font", FONT_BOLD)
	badge_label.add_theme_font_size_override("font_size", 20)
	badge_label.add_theme_color_override("font_color", Color("#fff8eb"))
	badge.add_child(badge_label)

	tip_label = Label.new()
	tip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tip_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_label.add_theme_font_override("font", FONT_SEMIBOLD)
	tip_label.add_theme_font_size_override("font_size", 21)
	tip_label.add_theme_color_override("font_color", UI.INK)
	row.add_child(tip_label)


func show_tip_once(tip_id: String, message: String) -> bool:
	if not Session.mark_tip_seen(tip_id):
		return false
	tip_label.text = message
	tip_time = TIP_DURATION
	tip_banner.visible = true
	tip_banner.modulate.a = 0.0
	if _tip_tween:
		_tip_tween.kill()
	_tip_tween = tip_banner.create_tween()
	_tip_tween.tween_property(tip_banner, "modulate:a", 1.0, 0.18)
	return true
