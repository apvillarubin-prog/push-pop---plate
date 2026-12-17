extends Node

var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _ready() -> void:
	Session.save_path = "user://chef_test_%s.cfg" % Time.get_ticks_usec()
	var path := Session.save_path
	var legacy := ConfigFile.new()
	legacy.set_value("progress", "total_petot", 24)
	check(legacy.save(path) == OK, "write legacy save")
	Session.load_progress()
	var skins := Session.chef_skins
	check(skins.current().id == "default" and skins.owns("default"), "legacy default")
	check(skins.completion() == 1.0 / 7 and skins.list_skins().size() == 7, "initial collection")
	check(skins.get_skin("missing").is_empty() and not skins.owns("missing"), "unknown ID")
	check(not Session.equip_chef_skin("mint") and not Session.equip_chef_skin("missing"), "locked equip")
	var mint := skins.get_skin("mint")
	mint.owned = true
	check(not skins.owns("mint"), "detached snapshot")
	check(not Session.unlock_chef_skin("mint") and Session.total_petot == 24, "insufficient funds")
	Session.total_petot = 25
	Session.petot = 12
	Session.save_path = "user://missing_chef_folder_%s/save.cfg" % Time.get_ticks_usec()
	check(not Session.unlock_chef_skin("mint") and not skins.owns("mint") and Session.total_petot == 25, "rollback")
	Session.save_path = path
	check(Session.unlock_chef_skin("mint") and Session.total_petot == 0 and Session.petot == 12, "exact price")
	Session.total_petot = 100
	check(not Session.unlock_chef_skin("mint") and Session.total_petot == 100, "duplicate purchase")
	check(not Session.unlock_chef_skin("gold") and Session.total_petot == 100, "day gate")
	check(not Session.unlock_chef_skin("berry"), "early milestone")
	Session.unlocked_day = 3
	check(Session.unlock_chef_skin("berry") and not Session.unlock_chef_skin("berry"), "one milestone")
	check(Session.total_petot == 100 and skins.completion() == 3.0 / 7, "free reward")
	check(skins.list_skins("Rare", 1).size() == 1 and skins.list_skins("", 0).size() == 4, "filters")
	var chef := preload("res://game/world/Chef.tscn").instantiate()
	add_child(chef)
	check(Session.equip_chef_skin("mint") and chef.get_node("Sprite").modulate == mint.tint, "live equip")
	skins.restore({})
	Session.total_petot = 0
	Session.load_progress()
	check(skins.current().id == "mint" and skins.owns("berry") and Session.total_petot == 100, "save round trip")
	skins.restore({"owned": ["mint", "mint", "old", 9], "equipped": "gold"})
	check(skins.current().id == "default" and skins.completion() == 2.0 / 7, "locked and obsolete IDs")
	for bad in [null, 7, {"owned": "mint", "equipped": 1}, {"equipped": "old"}]:
		skins.restore(bad)
		check(skins.current().id == "default" and skins.completion() == 1.0 / 7, "invalid data")
	Session.load_progress()
	check(Session.reset_progress() == OK and skins.completion() == 1.0 / 7 and skins.current().id == "default", "reset")
	var registry := NativeChefSkins.new()
	var register := func(id: String, price: int) -> bool:
		return registry.register_skin(id, "Sample", "Test", "Common", mint.sprite,
				mint.animations, "petot", price, 1, Color.WHITE)
	check(register.call("test", 1), "register")
	check(not register.call("test", 2) and registry.get_skin("test").price == 1, "duplicate ID")
	check(not register.call("", 1) and not register.call("invalid", -1), "invalid registration")
	check(registry.list_skins().size() == 8 and not registry.owns("test"), "initial ownership")
	check(registry.unlock("test", 1, 1) == 0, "registered skin")
	DirAccess.remove_absolute(path)
	print("Chef skin test failures: ", failures)
	get_tree().quit(1 if failures else 0)
