extends "res://game/ui/collection_screen.gd"

const WARDROBE := "res://game/ui/Wardrobe.tscn"
const TITLE := "res://game/ui/Title.tscn"
const POT = preload("res://game/ui/reward_pot.gd")

var from_wardrobe := false
var selected := ""
var pot := POT.new()
var menu := Control.new()
var reveal := Control.new()
var result := Control.new()
var rows := VBoxContainer.new()
var claim: Button
var skip: Button
var equip: Button
var proceed: Button
var wardrobe: Button
var hint: Label
var summary: Label
var headline: Label
var award: Label
var grade: Label
var detail: Label


func _ready() -> void:
	_backdrop()
	UI.place(menu, self, Rect2(Vector2.ZERO, size))
	var back := _button(menu, "   BACK", Rect2(88, 53, 170, 68), _back)
	UI.texture(back, preload("res://assets/sprites/ui/icon_arrow_left.svg"), Rect2(18, 17, 34, 34))
	_label(menu, "MYSTERY POT", Rect2(480, 28, 960, 106), 68, GOLD)
	wardrobe = _button(menu, "CHEF WARDROBE", Rect2(1504, 53, 328, 68), _wardrobe)
	var stove := _panel(menu, Rect2(88, 162, 792, 854), PAPER)
	var tiles := _panel(stove, Rect2(22, 22, 748, 612), TEAL)
	tiles.draw.connect(_kitchen.bind(tiles))
	hint = _label(stove, "", Rect2(14, 648, 764, 72), 28)
	claim = _button(stove, "CLAIM REWARD", Rect2(56, 736, 680, 84), _claim, 34)
	claim.theme_type_variation = &"PrimaryButton"
	var book := _panel(menu, Rect2(910, 162, 922, 854), PAPER)
	_label(book, "MILESTONE REWARDS", Rect2(30, 16, 610, 68), 40).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	summary = _label(book, "", Rect2(624, 16, 276, 68), 26, TEAL)
	_label(book, "Complete a goal, then claim its chef for free.", Rect2(20, 80, 882, 54), 28, TEAL)
	var scroll := ScrollContainer.new()
	UI.place(scroll, book, Rect2(28, 154, 884, 678))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	rows.add_theme_constant_override("separation", 16)
	scroll.add_child(rows)
	_build_reveal()
	add_child(pot)
	pot.finished.connect(_finish)
	_refresh()
	UI.appear(self)


func _kitchen(tiles: Panel) -> void:
	for x in range(8, 740, 61):
		tiles.draw_rect(Rect2(x, 4, 3, 498), Color("#33655c"))
	for y in range(6, 502, 61):
		tiles.draw_rect(Rect2(4, y, 740, 3), Color("#33655c"))
	# Diner shelf with brass hooks, ladle and slotted spatula.
	tiles.draw_rect(Rect2(4, 36, 740, 18), INK)
	tiles.draw_rect(Rect2(4, 40, 740, 8), GOLD)
	for x in [66, 142, 606, 682]:
		tiles.draw_rect(Rect2(x-8, 34, 16, 36), INK)
		tiles.draw_rect(Rect2(x-4, 38, 8, 28), GOLD)
		tiles.draw_rect(Rect2(x-6, 70, 12, 100), Color("#9fc7b1"))
		tiles.draw_rect(Rect2(x-8, 70, 16, 50), Color("#cc6844"))
		var metal := Color("#cde2c6")
		if x in [66, 606]:
			tiles.draw_rect(Rect2(x-24, 160, 48, 54), metal)
			for slot in [-12, 0, 12]:
				tiles.draw_rect(Rect2(x+slot-3, 170, 6, 32), TEAL)
		else:
			tiles.draw_rect(Rect2(x-26, 160, 52, 34), metal)
			tiles.draw_rect(Rect2(x-18, 194, 36, 10), metal)
			tiles.draw_rect(Rect2(x-14, 166, 30, 22), Color("#6f9990"))
	tiles.draw_rect(Rect2(4, 500, 740, 108), INK)
	tiles.draw_rect(Rect2(4, 508, 740, 70), Color("#bc6239"))
	tiles.draw_rect(Rect2(4, 508, 740, 10), GOLD)
	for i in 20:
		tiles.draw_rect(Rect2(4 + 37*i, 582, 37, 26), PAPER if i % 2 else RED)


func _refresh() -> void:
	reveal.hide()
	menu.show()
	pot.position = Vector2(484, 553)
	pot.simmer(reduced_motion())
	for row in rows.get_children():
		rows.remove_child(row)
		row.queue_free()
	var rewards: Array[Dictionary] = []
	var progress := Session.chef_progress()
	var earned := 0
	for skin in Session.chef_skins.list_skins():
		var info := Session.chef_skins.reward_info(skin.id, progress)
		if not info.is_empty():
			rewards.append(info)
			earned += int(info.owned)
	var order := RARITIES.keys()
	rewards.sort_custom(func(a, b): return order.find(a.rarity) < order.find(b.rarity))
	summary.text = "%d / %d CLAIMED" % [earned, rewards.size()]
	if rewards.is_empty():
		claim.disabled = true
		hint.text = "No milestone rewards available."
		wardrobe.grab_focus()
		return
	if not rewards.any(func(info): return info.id == selected):
		selected = ""
		for info in rewards:
			if info.ready:
				selected = info.id
				break
		if selected == "":
			selected = rewards[0].id
	for info in rewards:
		_add_row(info)
	_select(selected)
	for row in rows.get_children():
		if row.get_meta("id") == selected:
			row.grab_focus()


func _add_row(info: Dictionary) -> void:
	var row := _button(rows, "", Rect2(0, 0, 858, 156), _select.bind(info.id))
	row.custom_minimum_size = Vector2(858, 156)
	row.set_meta("id", info.id)
	row.add_theme_stylebox_override("focus", UI.box(Color.TRANSPARENT, TEAL, 5))
	var color: Color = RARITIES[info.rarity]
	_rect(row, Rect2(12, 12, 134, 132), color.lightened(0.3))
	var frames := Session.ChefArt.frames(info)
	if frames:
		var portrait := UI.texture(row, frames.get_frame_texture("idle", 0), Rect2(-11, -44, 180, 180))
		portrait.modulate = info.tint
	_label(row, info.name, Rect2(168, 12, 302, 46), 32).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var badge := _label(row, info.rarity.to_upper(), Rect2(476, 16, 166, 38), 21)
	badge.add_theme_stylebox_override("normal", UI.box(color, color, 0))
	_label(row, goal_text(info), Rect2(168, 60, 490, 42), 25).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_rect(row, Rect2(168, 118, 472, 14), INK)
	_rect(row, Rect2(171, 121, roundf(466.0 * info.progress / info.target), 8), TEAL if info.owned else RED)
	var status := "CLAIMED" if info.owned else ("READY" if info.ready else "LOCKED")
	_label(row, status, Rect2(656, 28, 188, 50), 26, Color("#ad332c") if info.ready else TEAL)
	_label(row, "%d / %d" % [info.progress, info.target], Rect2(656, 82, 188, 44), 26)


func _select(id: String) -> void:
	selected = id
	for row in rows.get_children():
		var active: bool = row.get_meta("id") == id
		row.add_theme_stylebox_override("normal", UI.box(Color("#ffdf99") if active else Color("#fffaf0"), RED if active else INK, 5 if active else 3))
	var info := Session.chef_skins.reward_info(id, Session.chef_progress())
	claim.disabled = not info.ready
	claim.text = "CLAIMED" if info.owned else "CLAIM REWARD"
	if Session.chef_skins.completion() == 1.0:
		hint.text = "Collection complete! All chefs unlocked."
	elif info.owned:
		hint.text = "%s is in your wardrobe." % info.name
	elif not Session.ChefArt.frames(info):
		claim.disabled = true
		hint.text = "Artwork unavailable. Reward kept for later."
	elif info.ready:
		hint.text = "%s is ready to serve!" % info.name
	else:
		hint.text = goal_text(info)


func _build_reveal() -> void:
	UI.place(reveal, self, Rect2(Vector2.ZERO, size))
	_rect(reveal, Rect2(Vector2.ZERO, size), Color("#1e1921cc"))
	headline = _label(reveal, "", Rect2(160, 26, 1600, 94), 60, GOLD)
	skip = _button(reveal, "SKIP", Rect2(1620, 54, 202, 66), pot.skip)
	UI.place(result, reveal, Rect2(340, 740, 1240, 316))
	award = _label(result, "", Rect2(0, 0, 1240, 74), 60, PAPER)
	grade = _label(result, "", Rect2(482, 80, 276, 46), 28)
	detail = _label(result, "", Rect2(0, 130, 1240, 68), 30, PAPER)
	equip = _button(result, "EQUIP NOW", Rect2(180, 212, 420, 76), _equip, 32)
	equip.theme_type_variation = &"PrimaryButton"
	proceed = _button(result, "CONTINUE", Rect2(640, 212, 420, 76), _continue, 32)


func _claim() -> void:
	if not menu.visible or claim.disabled:
		return
	if not Session.claim_chef_reward(selected):
		_select(selected)
		hint.text = "Could not claim reward. Check progress or save access."
		Audio.cue("error")
		return
	Audio.cue("load_ready")
	menu.hide()
	reveal.show()
	result.hide()
	skip.show()
	skip.grab_focus()
	headline.text = "COOKING UP A REWARD..."
	pot.position = Vector2(960, 524)
	var skin := Session.chef_skins.get_skin(selected)
	pot.reveal(skin, RARITIES[skin.rarity])


func _finish() -> void:
	var skin := Session.chef_skins.get_skin(selected)
	headline.text = "COLLECTION COMPLETE!" if Session.chef_skins.completion() == 1.0 else "CHEF UNLOCKED!"
	award.text = skin.name
	grade.text = skin.rarity.to_upper()
	grade.add_theme_stylebox_override("normal", UI.box(RARITIES[skin.rarity], INK, 3))
	detail.text = skin.description
	skip.hide()
	result.show()
	equip.disabled = false
	equip.text = "EQUIP NOW"
	proceed.grab_focus()
	if not reduced_motion():
		UI.appear(result)


func _equip() -> void:
	if Session.equip_chef_skin(selected):
		Audio.cue("success")
		equip.text = "EQUIPPED"
		equip.disabled = true
		proceed.grab_focus()
	else:
		detail.text = "Could not save. The skin is still yours."


func _continue() -> void:
	if from_wardrobe:
		_wardrobe()
	else:
		selected = ""
		_refresh()


func _wardrobe() -> void:
	get_tree().change_scene_to_file(WARDROBE)


func _back() -> void:
	if reveal.visible:
		if result.visible:
			_continue()
		else:
			pot.skip()
	else:
		get_tree().change_scene_to_file(WARDROBE if from_wardrobe else TITLE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_back()
