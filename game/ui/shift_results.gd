extends Control

const LEVEL_SELECT_SCENE := "res://game/ui/LevelSelect.tscn"
const TITLE_SCENE := "res://game/ui/Title.tscn"
const SHIFT_SCENE := "res://game/world/Shift.tscn"
const ICON_STAR_FILLED = preload("res://assets/sprites/ui/icon_star_filled.svg")
const ICON_STAR_EMPTY = preload("res://assets/sprites/ui/icon_star_empty.svg")
const FONT_REGULAR = preload("res://assets/fonts/PixelifySans-Regular.ttf")
const FONT_BOLD = preload("res://assets/fonts/PixelifySans-Bold.ttf")

const C_RAIL_WIN := Color("#4a4246")
const C_RAIL_ENDLESS := Color("#292f3a")
const C_RAIL_FAIL := Color("#e94b35")
const C_PANEL_ALT := Color("#f4dfba")
const C_INK := Color("#2a1f1d")
const C_INVERSE := Color("#fff8eb")
const C_SECONDARY := Color("#ffc857")

@onready var title_rail: Panel = $DialogPanel/TitleRail
@onready var title_label: Label = $DialogPanel/TitleRail/TitleLabel
@onready var rewards_row: HBoxContainer = $DialogPanel/RewardsRow
@onready var medal_box: Panel = $DialogPanel/RewardsRow/MedalBox
@onready var medal_label: Label = $DialogPanel/RewardsRow/MedalBox/Label
@onready var section_heading: Label = $DialogPanel/SectionHeading
@onready var rows_container: VBoxContainer = $DialogPanel/Rows
@onready var retry_button: Button = $DialogPanel/ButtonsRow/RetryButton
@onready var level_select_button: Button = $DialogPanel/ButtonsRow/LevelSelectButton
@onready var menu_button: Button = $DialogPanel/ButtonsRow/MenuButton

var _retry_callback: Callable
var _has_next_level := false


func setup(diner, retry: Callable) -> void:
	for button in [retry_button, level_select_button, menu_button]:
		DinerUI.press_motion(button)
	_retry_callback = retry
	if Session.endless_mode:
		_setup_endless(diner)
		return
	var total: int = diner.menu.size()
	var stars := Session.record_shift_result()
	var passed: bool = stars > 0
	Audio.cue("shift_reward" if passed else "shift_closed")
	var next_quota := Session.next_star_quota()
	_has_next_level = passed and (Session.current_day + 1 < Session.LEVELS.size())

	var rail_sb := StyleBoxFlat.new()
	rail_sb.bg_color = C_RAIL_WIN if passed else C_RAIL_FAIL
	rail_sb.border_color = C_INK
	rail_sb.set_border_width_all(4)
	rail_sb.anti_aliasing = false
	title_rail.add_theme_stylebox_override("panel", rail_sb)

	if passed:
		title_label.text = "SHIFT COMPLETE!"
		title_label.add_theme_color_override("font_color", C_SECONDARY)
		section_heading.text = "SCORE BREAKDOWN  •  NEXT STAR %d" % next_quota if next_quota > 0 else "SCORE BREAKDOWN  •  ALL STARS EARNED"
		rewards_row.visible = true
		for i in 3:
			var star_icon := rewards_row.get_node("Star%d/Icon" % (i + 1)) as TextureRect
			star_icon.texture = ICON_STAR_FILLED if i < stars else ICON_STAR_EMPTY
		var medal_sb := StyleBoxFlat.new()
		medal_sb.bg_color = C_SECONDARY
		medal_sb.border_color = C_INK
		medal_sb.set_border_width_all(4)
		medal_sb.anti_aliasing = false
		medal_box.add_theme_stylebox_override("panel", medal_sb)
		medal_label.text = ["", "BRONZE", "SILVER", "GOLD"][stars]
		medal_label.add_theme_font_override("font", FONT_BOLD)
		medal_label.add_theme_font_size_override("font_size", 16)
		medal_label.add_theme_color_override("font_color", C_INK)

		_add_receipt_rows("ORDERS SERVED", "%d / %d" % [diner.correct, total])

		if _has_next_level:
			retry_button.text = "NEXT LEVEL"
			level_select_button.text = "REPLAY"
			retry_button.pressed.connect(_on_next_level)
			level_select_button.pressed.connect(_on_retry)
		else:
			retry_button.text = "REPLAY"
			level_select_button.text = "LEVEL SELECT"
			retry_button.pressed.connect(_on_retry)
			level_select_button.pressed.connect(_on_level_select)
	else:
		title_label.text = "TIME'S UP!" if Session.timed_out else "SHIFT FAILED!"
		title_label.add_theme_color_override("font_color", C_INVERSE)
		section_heading.text = "SHIFT SUMMARY  •  FIRST STAR %d" % next_quota
		rewards_row.visible = false
		section_heading.position.y = 228.0
		rows_container.position.y = 292.0

		_add_receipt_rows("ORDERS SERVED", "%d / %d" % [diner.correct, total])

		retry_button.text = "RETRY SHIFT"
		level_select_button.text = "LEVEL SELECT"
		retry_button.pressed.connect(_on_retry)
		level_select_button.pressed.connect(_on_level_select)

	menu_button.pressed.connect(_on_main_menu)
	retry_button.grab_focus()

	modulate.a = 0.0
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(self, "modulate:a", 1.0, 0.24)


func _setup_endless(diner) -> void:
	Session.record_shift_result()
	var plates_served: int = maxi(diner.correct, Session.endless_served)
	var survival_sec: int = maxi(0, floori(Session.clock))
	var new_best: bool = Session.endless_new_best
	Audio.cue("shift_reward" if new_best else "shift_closed")

	var rail_sb := StyleBoxFlat.new()
	rail_sb.bg_color = C_RAIL_ENDLESS
	rail_sb.border_color = C_INK
	rail_sb.set_border_width_all(4)
	rail_sb.anti_aliasing = false
	title_rail.add_theme_stylebox_override("panel", rail_sb)

	title_label.text = "ENDLESS NIGHT SHIFT"
	title_label.add_theme_color_override("font_color", C_SECONDARY)
	section_heading.text = "SURVIVAL SUMMARY"

	for child in rewards_row.get_children():
		child.visible = false
	if new_best:
		rewards_row.visible = true
		var badge := Panel.new()
		badge.name = "PersonalBestBadge"
		badge.custom_minimum_size = Vector2(460, 68)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = C_SECONDARY
		bsb.border_color = C_INK
		bsb.set_border_width_all(4)
		bsb.anti_aliasing = false
		badge.add_theme_stylebox_override("panel", bsb)
		rewards_row.add_child(badge)

		var badge_lbl := Label.new()
		badge_lbl.text = "NEW PERSONAL BEST!"
		badge_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge_lbl.add_theme_font_override("font", FONT_BOLD)
		badge_lbl.add_theme_font_size_override("font_size", 28)
		badge_lbl.add_theme_color_override("font_color", C_INK)
		badge.add_child(badge_lbl)
	else:
		rewards_row.visible = false
		section_heading.position.y = 228.0
		rows_container.position.y = 292.0

	_add_receipt_rows("PLATES SERVED", "%d  •  %02d:%02d" % [plates_served, survival_sec / 60, survival_sec % 60])

	retry_button.text = "PLAY AGAIN"
	level_select_button.text = "LEVEL SELECT"
	retry_button.pressed.connect(_on_retry)
	level_select_button.pressed.connect(_on_level_select)
	menu_button.pressed.connect(_on_main_menu)
	retry_button.grab_focus()

	modulate.a = 0.0
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(self, "modulate:a", 1.0, 0.24)


func _add_receipt_rows(orders_label: String, orders_value: String) -> void:
	rows_container.add_theme_constant_override("separation", 10)
	_add_row(orders_label, orders_value)
	_add_row("SPEED & COMBO BONUSES", "+%d  (%d speed • %d combo)" % [Session.speed_tips + Session.combo_bonus, Session.speed_tips, Session.combo_bonus])
	_add_row("CLEANING & TIME BONUS", "+%d  (%d clean • %d time)" % [Session.cleaning_points + Session.time_bonus, Session.cleaning_points, Session.time_bonus])
	_add_row("FINAL SCORE", str(Session.score))
	_add_row("PETOT EARNED", "%03d" % Session.petot)


func _add_row(label_text: String, value_text: String) -> void:
	var row := PanelContainer.new()
	row.custom_minimum_size = Vector2(792, 52)
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_PANEL_ALT
	sb.border_color = C_INK
	sb.set_border_width_all(4)
	sb.content_margin_left = 20.0
	sb.content_margin_right = 20.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	sb.anti_aliasing = false
	row.add_theme_stylebox_override("panel", sb)
	rows_container.add_child(row)

	var hbox := HBoxContainer.new()
	row.add_child(hbox)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", FONT_REGULAR)
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", C_INK)
	hbox.add_child(lbl)

	var val := Label.new()
	val.text = value_text
	val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	val.add_theme_font_override("font", FONT_BOLD)
	val.add_theme_font_size_override("font_size", 22)
	val.add_theme_color_override("font_color", C_INK)
	hbox.add_child(val)


func _on_next_level() -> void:
	Audio.cue("tap")
	Session.select_day(Session.current_day + 1)
	get_tree().change_scene_to_file(SHIFT_SCENE)


func _on_retry() -> void:
	Audio.cue("tap")
	if _retry_callback.is_valid():
		_retry_callback.call()


func _on_level_select() -> void:
	Audio.cue("tap")
	Session.running = false
	get_tree().change_scene_to_file(LEVEL_SELECT_SCENE)


func _on_main_menu() -> void:
	Audio.cue("tap")
	Session.running = false
	get_tree().change_scene_to_file(TITLE_SCENE)
