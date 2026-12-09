extends Control

const UI = preload("res://game/ui/style.gd")
const Customer = preload("res://game/world/customer.gd")
const ORDER_TICKET_SCENE = preload("res://game/ui/OrderTicket.tscn")
const SHIFT_RESULTS_SCENE = preload("res://game/ui/ShiftResults.tscn")
const ICON_PLATED_BURGER = preload("res://assets/sprites/ui/icon_plated_burger.svg")

const MAX_VISIBLE_TICKETS := 3
const PATIENCE_TRACK_INNER_WIDTH := 200.0
const COLOR_NORMAL_FILL := Color("#4caf50")
const COLOR_NORMAL_BADGE := Color("#4ca58b")
const COLOR_WARNING := Color("#ffb703")
const COLOR_CRITICAL := Color("#e63946")

@onready var hud_root: Control = $HudRoot
@onready var empty_queue_card: PanelContainer = $HudRoot/OrderQueueArea/EmptyQueueCard
@onready var tickets_row: BoxContainer = $HudRoot/OrderQueueArea/TicketsRow
@onready var score_value: Label = $HudRoot/StatsHUD/ScorePill/HBox/Value
@onready var petot_value: Label = $HudRoot/StatsHUD/PetotCounter/HBox/Value
@onready var timer_value: Label = $HudRoot/StatsHUD/LevelTimer/HBox/Value
@onready var pause_button: Button = $HudRoot/StatsHUD/PauseButton
@onready var held_plate_hud: Panel = $HudRoot/HeldPlateHUD
@onready var held_plate_status: Label = $HudRoot/HeldPlateHUD/HeldPlateStatus
@onready var plate_icon: TextureRect = $HudRoot/HeldPlateHUD/PlateSlot/PlateIcon
@onready var plate_empty_label: Label = $HudRoot/HeldPlateHUD/PlateSlot/EmptyLabel
@onready var prompt_keycap: PanelContainer = $HudRoot/PromptKeycap
@onready var prompt_key_box: PanelContainer = $HudRoot/PromptKeycap/HBox/KeycapBox
@onready var prompt_key_label: Label = $HudRoot/PromptKeycap/HBox/KeycapBox/KeyLabel
@onready var prompt_action_label: Label = $HudRoot/PromptKeycap/HBox/ActionLabel
@onready var notice_banner: PanelContainer = $HudRoot/NoticeBanner
@onready var notice_label: Label = $HudRoot/NoticeBanner/NoticeLabel
@onready var pause_menu: Control = $HudRoot/PauseMenu
@onready var tutorial_overlay: Control = $HudRoot/TutorialOverlay

var cards: Array[PanelContainer] = []
var tickets: Array = []
var banner_time := 0.0
var _showing_results := false
var _badge_styles: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Compensate for Display autoload's legacy 990x540 scale so the 1920x1080 HUD
	# renders 1:1 without changing global viewport settings or other screens.
	hud_root.scale = Vector2.ONE / Display.ART_SCALE

	_badge_styles["normal"] = _make_badge_style(COLOR_NORMAL_BADGE)
	_badge_styles["warning"] = _make_badge_style(COLOR_WARNING)
	_badge_styles["critical"] = _make_badge_style(COLOR_CRITICAL)

	pause_button.accessibility_name = "Pause"
	pause_button.pressed.connect(_on_pause_pressed)

	Session.orders_changed.connect(sync)
	Session.stats_changed.connect(_sync_stats)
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
	score_value.text = str(Session.score)
	petot_value.text = "%03d" % Session.petot


func sync() -> void:
	tickets = Session.orders.snapshot()
	var visible_count := mini(tickets.size(), MAX_VISIBLE_TICKETS)
	empty_queue_card.visible = visible_count == 0

	while cards.size() < visible_count:
		var card := ORDER_TICKET_SCENE.instantiate() as PanelContainer
		tickets_row.add_child(card)
		cards.append(card)
	while cards.size() > visible_count:
		var extra: PanelContainer = cards.pop_back()
		extra.queue_free()

	for i in visible_count:
		var ticket: Dictionary = tickets[i]
		var card := cards[i]
		var portrait := card.get_node("VBox/SummaryRow/PortraitSlot/CustomerIcon") as TextureRect
		var meta := card.get_node("VBox/SummaryRow/DishBox/TicketMeta") as Label
		var dish := card.get_node("VBox/SummaryRow/DishBox/DishLabel") as Label
		var dish_icon := card.get_node("VBox/SummaryRow/DishIcon") as TextureRect
		portrait.texture = Customer.portrait_for(int(ticket.customer))
		meta.text = "#%02d  •  %s" % [ticket.id, "NEXT" if i == 0 else ticket.status.to_upper()]
		dish.text = ticket.dish
		dish_icon.texture = UI.dish_icon(ticket.dish)

	_sync_stats()
	_sync_held_plate()
	_update_ticket_patience()


func _sync_held_plate() -> void:
	if Session.hand.is_empty():
		held_plate_status.text = "EMPTY"
		plate_icon.texture = null
		plate_icon.visible = false
		plate_empty_label.visible = true
	else:
		var dish_name: String = Session.hand.dish
		held_plate_status.text = "#%02d%s" % [Session.hand.order, "" if Session.hand.quality else " POOR"]
		plate_icon.texture = ICON_PLATED_BURGER if dish_name == "Burger" else UI.dish_icon(dish_name)
		plate_icon.visible = true
		plate_empty_label.visible = false


func _process(delta: float) -> void:
	_update_ticket_patience()
	var total_sec := maxi(0, ceili(Session.time_left))
	timer_value.text = "%02d:%02d" % [total_sec / 60, total_sec % 60]
	timer_value.add_theme_color_override("font_color", COLOR_CRITICAL if total_sec <= 30 else Color("#2a1f1d"))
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


func update_guide(_diner, _in_kitchen: bool, cooking: bool, _touch: bool) -> void:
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
	prompt_keycap.visible = false
	notice_banner.visible = false
	var results := SHIFT_RESULTS_SCENE.instantiate()
	hud_root.add_child(results)
	results.setup(diner, retry)


func hint(value: String, point: Vector2) -> void:
	if value.is_empty():
		prompt_keycap.visible = false
		return

	var key_text := ""
	var action_text := value
	if value.begins_with("E   "):
		key_text = "[E]"
		action_text = value.substr(4).strip_edges()
	elif value.begins_with("USE   "):
		key_text = "[USE]"
		action_text = value.substr(6).strip_edges()

	if not key_text.is_empty() and action_text.begins_with("Serve "):
		action_text = "Serve"

	prompt_key_box.visible = not key_text.is_empty()
	prompt_key_label.text = key_text
	prompt_action_label.text = action_text
	prompt_keycap.visible = true
	prompt_keycap.reset_size()

	# Convert legacy art-space chef position to 1920x1080 HUD space and keep clear of HUD zones.
	var hud_pos := Vector2(
		point.x * Display.ART_SCALE,
		(point.y + Display.EXTRA_HEIGHT) * Display.ART_SCALE
	)
	var prompt_size := prompt_keycap.get_combined_minimum_size()
	var x := clampf(hud_pos.x - prompt_size.x * 0.5, 56.0, 1864.0 - prompt_size.x)
	var y := clampf(hud_pos.y - 190.0, 268.0, 800.0)
	prompt_keycap.position = Vector2(roundf(x), roundf(y))


func announce(message: String) -> void:
	notice_label.text = message
	banner_time = 3.5
	notice_banner.visible = true
	notice_banner.modulate.a = 0.0
	notice_banner.create_tween().tween_property(notice_banner, "modulate:a", 1.0, 0.16)
