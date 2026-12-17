extends Node

var failures := 0
var checks := 0


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _ready() -> void:
	run.call_deferred()


func click(button: Button) -> void:
	var point := button.get_global_transform_with_canvas() * (button.size / 2)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		get_viewport().push_input(event, true)
		await get_tree().process_frame


func run() -> void:
	# Stay alive while navigating between real menu scenes.
	reparent(get_tree().root)
	Session.save_path = "user://wardrobe_%s.cfg" % Time.get_ticks_usec()
	check(Session.reset_progress() == OK, "fresh profile")
	get_tree().change_scene_to_file("res://game/ui/Title.tscn")
	await get_tree().scene_changed
	await get_tree().create_timer(0.6).timeout
	await click(get_tree().current_scene.wardrobe_button)
	await get_tree().create_timer(0.5).timeout
	var screen = get_tree().current_scene
	check(screen.name == "Wardrobe", "main menu navigation")
	if failures:
		get_tree().quit(1)
		return
	var registry := Session.chef_skins
	check(screen.grid.get_child_count() == 7 and screen.count.text == "1 / 7", "catalog")
	check(screen.selected == "default" and screen.action.disabled, "equipped selection")
	for i in 4:
		await click(screen.filters[i + 1])
		check(screen.grid.get_child_count() == [2, 2, 1, 2][i], "rarity filter")
		check(registry.get_skin(screen.selected).rarity == screen.filters[i + 1].text, "preview follows filter")
		for j in screen.ANIMATIONS.size():
			screen._cycle(1)
			check(screen.preview.is_playing() and screen.preview.animation == screen.ANIMATIONS[screen.pose], "animation")
	check(screen.action.disabled and "Day 6" in screen.message.text, "day gate")
	await click(screen.filters[6])
	check(screen.empty.visible and screen.action.disabled, "empty combined filters")
	await click(screen.filters[0])
	check(screen.grid.get_child_count() == 1, "owned filter")
	await click(screen.filters[7])
	check(screen.grid.get_child_count() == 6, "locked filter")
	await click(screen.filters[2])
	await click(screen.grid.get_child(0))
	check(screen.selected == "mint" and screen.action.disabled and "25" in screen.message.text, "insufficient funds")
	Session.total_petot = 60
	Session.stats_changed.emit()
	check(screen.balance.text == "60 Petot" and not screen.action.disabled, "balance sync")
	await click(screen.action)
	check(screen.modal.visible and screen.cancel.has_focus(), "safe initial focus")
	await click(screen.cancel)
	check(not screen.modal.visible and Session.total_petot == 60 and not registry.owns("mint"), "cancel")
	await click(screen.action)
	Session.total_petot = 0
	await click(screen.confirm)
	check(not registry.owns("mint") and Session.total_petot == 0, "revalidate on confirm")
	Session.total_petot = 60
	Session.stats_changed.emit()
	await click(screen.action)
	await click(screen.confirm)
	check(registry.owns("mint") and Session.total_petot == 35 and screen.balance.text == "35 Petot", "purchase")
	check(screen.count.text == "2 / 7" and screen.action.text == "EQUIP", "unlocked state")
	check(not Session.unlock_chef_skin("mint") and Session.total_petot == 35, "no duplicates")
	await click(screen.action)
	check(screen.action.disabled and registry.current().id == "mint", "equip")
	Session.chef_skins = NativeChefSkins.new()
	Session.total_petot = 0
	Session.load_progress()
	registry = Session.chef_skins
	check(registry.current().id == "mint" and Session.total_petot == 35, "fresh registry reload")
	Session.unlocked_day = 3
	await click(screen.filters[3])
	check(screen.action.text == "CLAIM IN MYSTERY POT" and not screen.action.disabled, "Day 3 claim")
	await click(screen.action)
	await get_tree().process_frame
	screen = get_tree().current_scene
	check(screen.name == "MysteryPot" and screen.selected == "berry", "targeted milestone")
	await click(screen.claim)
	check(registry.owns("berry") and Session.total_petot == 35, "free reward")
	if screen.skip.visible:
		await click(screen.skip)
	await click(screen.proceed)
	await get_tree().process_frame
	screen = get_tree().current_scene
	check(screen.name == "Wardrobe" and screen.count.text == "3 / 7", "wardrobe updates")
	check(registry.current().id == "mint", "unlock preserves equipped choice")
	var chef = preload("res://game/world/Chef.tscn").instantiate()
	add_child(chef)
	check(chef.sprite.modulate == registry.current().tint and chef.speed == 187.0, "gameplay sprite")
	chef.queue_free()
	await click(screen.back)
	await get_tree().process_frame
	check(get_tree().current_scene.name == "Title", "back navigation")
	for node in get_tree().current_scene.get_children():
		if node.get_script() == preload("res://game/ui/title_diner.gd"):
			check(node.chef_sprite.modulate == registry.current().tint, "title appearance")
	var mint := registry.current()
	for i in 8:
		registry.register_skin("extra%d" % i, "Extra", "Test", "Common", mint.sprite, mint.animations, "milestone", 0, 1, Color.WHITE)
	registry.register_skin("broken", "Broken", "Test", "Rare", mint.sprite, "res://missing.tres", "petot", 1, 1, Color.RED)
	check(not Session.unlock_chef_skin("broken") and Session.total_petot == 35, "missing assets cannot charge")
	registry.restore({"owned": ["broken"], "equipped": "broken"})
	Session.save_progress()
	Session.load_progress()
	check(registry.current().id == "default" and not Session.equip_chef_skin("broken"), "missing asset fallback")
	var bad := mint.duplicate()
	bad.sprite = "res://assets/characters/chef_expressions.png"
	check(Session.ChefArt.frames(bad) == null, "mismatched sheet")
	get_tree().change_scene_to_file("res://game/ui/Wardrobe.tscn")
	await get_tree().scene_changed
	screen = get_tree().current_scene
	await get_tree().process_frame
	await get_tree().process_frame
	screen.grid.get_child(-1).grab_focus()
	await get_tree().process_frame
	check(screen.scroll.scroll_vertical > 0, "scroll follows keyboard focus after registry growth")
	DirAccess.remove_absolute(Session.save_path)
	print("Wardrobe: %d checks, %d failed" % [checks, failures])
	# Let the audio mixer retire any playing WAVs before the test process exits.
	Audio.stop()
	Audio.stop_music()
	await get_tree().create_timer(0.25).timeout
	get_tree().quit(1 if failures else 0)
