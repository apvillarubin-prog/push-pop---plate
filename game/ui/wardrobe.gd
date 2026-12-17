extends "res://game/ui/collection_screen.gd"

const ANIMATIONS := [&"idle", &"walk_down", &"walk_left", &"walk_right", &"walk_up", &"happy", &"angry"]

var selected := ""
var rarity := ""
var ownership := -1
var pose := 0
var preview := AnimatedSprite2D.new()
var grid := GridContainer.new()
var scroll := ScrollContainer.new()
var filters: Array[Button] = []
var balance: Label
var count: Label
var progress: ColorRect
var empty: Label
var animation_name: Label
var skin_name: Label
var description: Label
var badge: Label
var message: Label
var action: Button
var modal: ColorRect
var question: Label
var cancel: Button
var confirm: Button
var back: Button
var pending := ""
var milestone: Label
var transition: Tween


func _ready() -> void:
	_backdrop()
	_button(self, "MYSTERY POT", Rect2(278, 53, 248, 68), _open_pot, 25)
	back = _button(self, "   BACK", Rect2(88, 53, 170, 68), _back)
	UI.texture(back, preload("res://assets/sprites/ui/icon_arrow_left.svg"), Rect2(18, 17, 34, 34))
	_label(self, "CHEF WARDROBE", Rect2(400, 28, 1120, 106), 68, GOLD)
	var wallet := _panel(self, Rect2(1544, 52, 288, 72), GOLD)
	UI.texture(wallet, preload("res://assets/sprites/ui/icon_petot_rim.svg"), Rect2(20, 14, 44, 44))
	UI.texture(wallet, preload("res://assets/sprites/ui/icon_petot_stamp.svg"), Rect2(32, 24, 20, 24))
	balance = _label(wallet, "", Rect2(68, 0, 204, 72), 30)
	_build_preview()
	_build_collection()
	_build_confirmation()
	selected = Session.chef_skins.current().id
	_refresh()
	_focus_selection()
	Session.stats_changed.connect(_sync_balance)
	UI.appear(self)


func _build_preview() -> void:
	var panel := _panel(self, Rect2(88, 162, 636, 854), PAPER)
	var stage := _panel(panel, Rect2(22, 22, 592, 444), TEAL)
	stage.draw.connect(_draw_stage.bind(stage))
	stage.add_child(preview)
	preview.position = Vector2(296, 166)
	preview.scale = Vector2.ONE * 4
	preview.animation_finished.connect(func(): preview.play(ANIMATIONS[pose]))
	_button(panel, "<", Rect2(34, 482, 80, 60), _cycle.bind(-1), 34)
	animation_name = _label(panel, "", Rect2(118, 482, 400, 60), 28, TEAL)
	_button(panel, ">", Rect2(522, 482, 80, 60), _cycle.bind(1), 34)
	skin_name = _label(panel, "", Rect2(24, 560, 588, 60), 46)
	badge = _label(panel, "", Rect2(212, 624, 212, 40), 24)
	description = _label(panel, "", Rect2(24, 670, 588, 48), 25)
	description.add_theme_font_override("font", preload("res://assets/fonts/PixelifySans-Regular.ttf"))
	message = _label(panel, "", Rect2(16, 718, 604, 40), 23, TEAL)
	action = _button(panel, "", Rect2(34, 762, 568, 66), _activate, 30)
	action.theme_type_variation = &"PrimaryButton"


func _draw_stage(stage: Control) -> void:
	# Diner awning, tiled wall and a low display plinth.
	for x in range(48, 588, 62):
		stage.draw_rect(Rect2(x, 4, 3, 436), Color("#32615b"))
	for y in range(70, 440, 62):
		stage.draw_rect(Rect2(4, y, 584, 3), Color("#32615b"))
	for i in 12:
		var x := 8 + i * 48
		var stripe := RED if i % 2 == 0 else PAPER
		stage.draw_rect(Rect2(x, 6, 48, 40), stripe)
		stage.draw_rect(Rect2(x + 4, 46, 40, 8), stripe.darkened(0.13))
		stage.draw_rect(Rect2(x + 10, 54, 28, 5), stripe.darkened(0.13))
	for point in [Vector2(96, 128), Vector2(480, 184), Vector2(126, 298), Vector2(510, 316)]:
		stage.draw_rect(Rect2(point - Vector2(12, 3), Vector2(24, 6)), GOLD)
		stage.draw_rect(Rect2(point - Vector2(3, 12), Vector2(6, 24)), GOLD)
	stage.draw_rect(Rect2(102, 394, 388, 34), INK)
	stage.draw_rect(Rect2(108, 400, 376, 22), Color("#ba693d"))
	stage.draw_rect(Rect2(108, 400, 376, 8), GOLD)
	stage.draw_rect(Rect2(188, 387, 216, 9), Color("#193d39"))


func _build_collection() -> void:
	var panel := _panel(self, Rect2(756, 162, 1076, 854), PAPER)
	_label(panel, "COLLECTION", Rect2(36, 22, 352, 62), 40).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_rect(panel, Rect2(490, 42, 404, 22), INK)
	progress = _rect(panel, Rect2(494, 46, 396, 14), RED)
	count = _label(panel, "", Rect2(898, 22, 150, 62), 32)
	milestone = _label(panel, "", Rect2(360, 22, 120, 62), 22, TEAL)
	for step in [0.25, 0.5, 0.75]:
		_rect(panel, Rect2(492 + roundf(396 * step), 42, 4, 22), INK)
	var categories := ["All"] + RARITIES.keys()
	for i in categories.size():
		var key: String = "" if i == 0 else categories[i]
		var button := _button(panel, categories[i], Rect2(36 + 203 * i, 102, 190, 60), _filter_rarity.bind(key))
		filters.append(button)
		_rect(button, Rect2(6, 50, 178, 6), RARITIES.get(key, RED))
	for i in 3:
		filters.append(_button(panel, ["All skins", "Owned", "Locked"][i],
				Rect2(36 + 338 * i, 184, 326, 58), _filter_ownership.bind([-1, 1, 0][i])))
	UI.place(scroll, panel, Rect2(34, 270, 1024, 558))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.scroll_deadzone = 12
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	scroll.add_child(grid)
	empty = _label(panel, "No skins match these filters.", Rect2(32, 440, 1012, 72), 32, TEAL)


func _filter_rarity(value: String) -> void:
	rarity = value
	_refresh()


func _filter_ownership(value: int) -> void:
	ownership = value
	_refresh()


func _refresh() -> void:
	var registry := Session.chef_skins
	count.text = "%d / %d" % [registry.list_skins("", 1).size(), registry.list_skins().size()]
	progress.size.x = roundf(396 * registry.completion())
	var fraction := registry.completion()
	milestone.text = "FULL!" if fraction == 1.0 else "%d%%" % roundi(fraction * 100)
	for i in filters.size():
		var active := i == RARITIES.keys().find(rarity) + 1 or i == RARITIES.size() + 1 + [-1, 1, 0].find(ownership)
		filters[i].theme_type_variation = &"PrimaryButton" if active else &"SecondaryButton"
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	var results := registry.list_skins(rarity, ownership)
	var order := RARITIES.keys()
	results.sort_custom(func(a, b): return order.find(a.rarity) < order.find(b.rarity))
	empty.visible = results.is_empty()
	if not results.is_empty() and not results.any(func(skin): return skin.id == selected):
		selected = results.front().id
	for skin in results:
		_add_card(skin)
	scroll.scroll_vertical = 0
	_select(selected)


func _add_card(skin: Dictionary) -> void:
	var card := _button(grid, "", Rect2(0, 0, 490, 266), _inspect.bind(skin.id))
	card.custom_minimum_size = Vector2(490, 266)
	card.set_meta("id", skin.id)
	card.tooltip_text = skin.name
	card.add_theme_stylebox_override("hover", UI.box(Color("#ffe4ad"), RED, 5))
	card.add_theme_stylebox_override("pressed", UI.box(GOLD, INK, 6))
	card.add_theme_stylebox_override("focus", UI.box(Color.TRANSPARENT, TEAL, 5))
	var color: Color = RARITIES[skin.rarity]
	_rect(card, Rect2(14, 14, 196, 238), color.lightened(0.36))
	_rect(card, Rect2(14, 14, 196, 10), color)
	var frames := Session.ChefArt.frames(skin)
	if frames:
		var portrait := UI.texture(card, frames.get_frame_texture("idle", 0), Rect2(-16, -30, 256, 256))
		portrait.modulate = skin.tint
	else:
		_label(card, "Unavailable", Rect2(14, 90, 196, 80), 23)
	if skin.is_new:
		var tag := _label(card, "NEW", Rect2(16, 18, 86, 36), 24, PAPER)
		tag.name = "NewTag"
		tag.add_theme_stylebox_override("normal", UI.box(RED, INK, 2))
	var grade := _label(card, skin.rarity.to_upper(), Rect2(232, 38, 232, 40), 23)
	grade.add_theme_stylebox_override("normal", UI.box(color, color, 0))
	_label(card, skin.name, Rect2(216, 90, 264, 50), 28)
	var equipped: bool = skin.id == Session.chef_skins.current().id
	var status := "EQUIPPED" if equipped else ("OWNED" if skin.owned else "LOCKED")
	_label(card, status, Rect2(220, 150, 256, 42), 24, TEAL if skin.owned else Color("#89402f"))
	var cost := "%d Petot" % skin.price if skin.price else "Day %d" % skin.required_day
	if skin.price and skin.required_day > Session.unlocked_day:
		cost = "Day %d  /  %d Petot" % [skin.required_day, skin.price]
	if skin.method == "milestone":
		cost = {"day": "Day %d" % skin.target, "stars": "%d stars" % skin.target,
				"delivery": "First delivery", "punch": "PUNCH! exclusive"}[skin.goal]
	_label(card, "" if skin.owned and skin.goal != "punch" else cost, Rect2(220, 192, 256, 42), 25)


func _focus_selection() -> void:
	for card in grid.get_children():
		if card.get_meta("id") == selected:
			card.grab_focus()
			return
	back.grab_focus()


func _inspect(id: String) -> void:
	if Session.mark_skin_seen(id):
		for card in grid.get_children():
			if card.get_meta("id") == id and card.has_node("NewTag"):
				card.get_node("NewTag").hide()
	_select(id)


func _select(id: String) -> void:
	selected = id
	for card in grid.get_children():
		var active: bool = card.get_meta("id") == id
		card.add_theme_stylebox_override("normal", UI.box(Color("#ffdf99") if active else Color("#fffaf0"), RED if active else INK, 6 if active else 3))
	var skin := Session.chef_skins.get_skin(id)
	Session.ChefArt.apply(preview, skin)
	_cycle(0)
	if transition:
		transition.kill()
	if not reduced_motion():
		preview.modulate.a = 0.25
		preview.position.y = 178
		transition = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		transition.tween_property(preview, "modulate:a", 1.0, 0.18)
		transition.tween_property(preview, "position:y", 166, 0.18)
	skin_name.text = skin.name
	description.text = skin.description
	badge.text = skin.rarity.to_upper()
	badge.add_theme_stylebox_override("normal", UI.box(RARITIES[skin.rarity], INK, 2))
	_sync_balance()


func _cycle(direction: int) -> void:
	pose = posmod(pose + direction, ANIMATIONS.size())
	preview.play(ANIMATIONS[pose])
	animation_name.text = String(ANIMATIONS[pose]).capitalize().to_upper()


func _sync_balance() -> void:
	balance.text = "%d Petot" % Session.total_petot
	var registry := Session.chef_skins
	var skin := registry.get_skin(selected)
	message.text = ""
	action.disabled = true
	if empty.visible:
		action.text = "NO MATCHES"
		message.text = "Change a filter to select a skin."
	elif not Session.ChefArt.frames(skin):
		action.text = "UNAVAILABLE"
		message.text = "Missing artwork. Showing Classic Pepper."
	elif skin.owned:
		action.disabled = selected == registry.current().id
		action.text = "EQUIPPED" if action.disabled else "EQUIP"
		if registry.completion() == 1.0:
			message.text = "Collection complete!"
	elif skin.method == "milestone":
		var info := registry.reward_info(selected, Session.chef_progress())
		action.disabled = false
		action.text = "CLAIM IN MYSTERY POT" if info.ready else "VIEW IN MYSTERY POT"
		message.text = goal_text(skin)
	else:
		action.text = "UNLOCK  -  %d PETOT" % skin.price
		action.disabled = not registry.can_unlock(selected, Session.total_petot, Session.unlocked_day)
		if action.disabled:
			if Session.unlocked_day < skin.required_day:
				message.text = "Reach Day %d to unlock." % skin.required_day
			else:
				message.text = "Earn %d more Petot." % (skin.price - Session.total_petot)


func _build_confirmation() -> void:
	modal = _rect(self, Rect2(Vector2.ZERO, size), Color("#211a1dca"))
	modal.mouse_filter = MOUSE_FILTER_STOP
	var panel := _panel(modal, Rect2(540, 358, 840, 364), PAPER)
	_panel(panel, Rect2(0, 0, 840, 88), RED)
	_label(panel, "CONFIRM PURCHASE", Rect2(0, 0, 840, 88), 40, PAPER)
	question = _label(panel, "", Rect2(20, 96, 800, 146), 30)
	cancel = _button(panel, "CANCEL", Rect2(46, 252, 350, 70), _dismiss)
	confirm = _button(panel, "BUY", Rect2(444, 252, 350, 70), _purchase)
	confirm.theme_type_variation = &"PrimaryButton"
	for button in [cancel, confirm]:
		var other := confirm if button == cancel else cancel
		for side in ["left", "right", "top", "bottom"]:
			button.set("focus_neighbor_" + side, button.get_path_to(other))
		button.focus_next = button.get_path_to(other)
		button.focus_previous = button.focus_next
	modal.hide()


func _activate() -> void:
	if action.disabled or modal.visible:
		return
	var skin := Session.chef_skins.get_skin(selected)
	if skin.owned:
		if Session.equip_chef_skin(selected):
			Audio.cue("load_ready")
			_refresh()
			message.text = "Equipped for every shift."
			_focus_selection()
		else:
			message.text = "Could not save. Try again."
	elif skin.method == "milestone":
		_open_pot(selected)
	else:
		pending = selected
		question.text = "Buy %s for %d Petot?\nBalance after purchase: %d Petot" % [skin.name, skin.price, Session.total_petot - skin.price]
		modal.show()
		cancel.grab_focus()


func _dismiss() -> void:
	pending = ""
	modal.hide()
	if action.disabled:
		_focus_selection()
	else:
		action.grab_focus()


func _purchase() -> void:
	if not modal.visible or pending.is_empty():
		return
	var id := pending
	_dismiss()
	_unlock(id)


func _unlock(id: String) -> void:
	if not Session.unlock_chef_skin(id):
		_sync_balance()
		if message.text.is_empty():
			message.text = "Unlock failed. No Petot spent."
		return
	ownership = -1
	_refresh()
	Audio.cue("success")
	message.text = "Collection complete!" if Session.chef_skins.completion() == 1.0 else "%s unlocked!" % Session.chef_skins.get_skin(id).name
	action.grab_focus()


func _open_pot(id := "") -> void:
	var pot = load("res://game/ui/MysteryPot.tscn").instantiate()
	pot.from_wardrobe = true
	pot.selected = id
	get_tree().change_scene_to_node(pot)


func _back() -> void:
	if modal.visible:
		_dismiss()
	else:
		get_tree().change_scene_to_file("res://game/ui/Title.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_back()
