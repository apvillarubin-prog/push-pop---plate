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


func run() -> void:
	reparent(get_tree().root)
	Session.save_path = "user://pot_%s.cfg" % Time.get_ticks_usec()
	check(Session.reset_progress() == OK, "fresh profile")
	var registry := Session.chef_skins
	for id in ["peach", "punch", "berry", "sunset"]:
		check(not Session.claim_chef_reward(id), "unearned " + id)
		check(not registry.can_unlock(id, 9999, 6), "no Petot shortcut")
		check(not registry.claim_reward(id, {"delivery": "yes", "punch": 0, "day": 2, "stars": 11}), "invalid or partial progress")
	check(not Session.claim_chef_reward("gold") and not Session.claim_chef_reward("absent"), "no shop items or unknown IDs")
	Session.total_petot = 125
	Session.first_delivery_done = true
	Session.punch_unlocked = true
	Session.unlocked_day = 6
	Session.level_stars.assign([3, 3, 3, 2, 0, 0])
	check(registry.reward_info("sunset", Session.chef_progress()).progress == 11, "star sum")
	check(not Session.claim_chef_reward("sunset"), "one short")
	Session.level_stars[3] = 3
	check(Session.unlock_chef_skin("gold") and Session.unlock_chef_skin("mint"), "buy only store skins")
	check(Session.total_petot == 0, "empty wallet")
	var path := Session.save_path
	Session.save_path = "user://no_pot_folder_%s/test.cfg" % Time.get_ticks_usec()
	check(not Session.claim_chef_reward("peach") and not registry.owns("peach"), "failed save rolls back")
	Session.save_path = path
	Session.screen_shake = true
	Session.sound_on = true
	Audio.set_effects_volume(0)
	check(AudioServer.is_bus_mute(Audio.effects_bus_idx), "effects slider")
	Audio.set_effects_volume(80)
	check(not AudioServer.is_bus_mute(Audio.effects_bus_idx), "effects restored")
	get_tree().change_scene_to_file("res://game/ui/Title.tscn")
	await get_tree().scene_changed
	get_tree().current_scene.pot_button.pressed.emit()
	await get_tree().scene_changed
	var screen = get_tree().current_scene
	check(screen.name == "MysteryPot" and screen.rows.get_child_count() == 4, "menu access")
	var quiet := OS.get_cmdline_user_args().has("--reduced-motion")
	for i in 4:
		var id: String = ["peach", "punch", "berry", "sunset"][i]
		screen.rows.get_child(i).pressed.emit()
		check(screen.selected == id and not screen.claim.disabled, "eligible " + id)
		var before := Audio._sfx_counter
		screen.claim.pressed.emit()
		check(registry.owns(id) and registry.get_skin(id).is_new, "commit before reveal")
		check(Session.total_petot == 0 and not Session.claim_chef_reward(id), "duplicate blocked")
		var fresh := NativeChefSkins.new()
		var cfg := ConfigFile.new()
		check(cfg.load(path) == OK, "read while revealing")
		fresh.restore(cfg.get_value("progress", "chef_skins"))
		check(fresh.owns(id) and fresh.get_skin(id).is_new and not fresh.claim_reward(id, Session.chef_progress()), "persistent once-only reward")
		var skin := registry.get_skin(id)
		check(screen.pot.rarity == skin.rarity and screen.pot.accent == screen.RARITIES[skin.rarity], "effect profile")
		if quiet or i == 3:
			check(screen.result.visible and screen.pot.clock.is_stopped(), "instant reduced result")
		elif i == 0:
			check(screen.skip.has_focus() and not screen.result.visible, "skip focus")
			screen.skip.pressed.emit()
		elif i == 1:
			await get_tree().create_timer(3.2).timeout
			check(Audio._sfx_counter >= before + 6, "sound sequence")
		else:
			await get_tree().create_timer(2.05).timeout
			screen._back()
		check(screen.result.visible and screen.pot.clock.is_stopped() and screen.pot.chef.modulate.a == 1, "result visible")
		check(screen.pot.chef.animation == &"idle" and screen.pot.chef.is_playing(), "idle reward")
		check(screen.grade.text == skin.rarity.to_upper() and screen.award.text == skin.name, "text identifies reward")
		if i == 0:
			screen.equip.pressed.emit()
			check(registry.current().id == id, "equip now")
		if i == 2:
			Session.sound_on = false
			Session.screen_shake = false
		if i == 3:
			check(Audio._sfx_counter == before, "muted reward")
			check(registry.completion() == 1 and "COMPLETE" in screen.headline.text, "collection complete")
		screen.proceed.pressed.emit()
		check(screen.menu.visible, "return to pot")
	check(screen.claim.disabled and screen.summary.text == "4 / 4 CLAIMED", "all claimed")
	screen.wardrobe.pressed.emit()
	await get_tree().scene_changed
	var wardrobe = get_tree().current_scene
	check(wardrobe.count.text == "7 / 7" and wardrobe.milestone.text == "FULL!", "wardrobe synchronization")
	for card in wardrobe.grid.get_children():
		if card.get_meta("id") == "peach":
			check(card.has_node("NewTag"), "new indicator")
			card.pressed.emit()
			check(not card.get_node("NewTag").visible, "dismiss new")
	Session.chef_skins = NativeChefSkins.new()
	Session.load_progress()
	check(not Session.chef_skins.current().is_new and Session.chef_skins.current().id == "peach", "seen and equipped persist")
	check(Session.chef_skins.get_skin("punch").is_new and Session.chef_skins.completion() == 1, "other badges retained")
	check(Session.reset_progress() == OK and not Session.chef_skins.owns("punch"), "reset")
	DirAccess.remove_absolute(path)
	print("Mystery Pot: %d checks, %d failed" % [checks, failures])
	# Let the audio mixer retire any playing WAVs before the test process exits.
	Audio.stop()
	Audio.stop_music()
	await get_tree().create_timer(0.25).timeout
	get_tree().quit(1 if failures else 0)
