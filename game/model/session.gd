extends Node

signal orders_changed
signal stats_changed
signal chef_skin_changed
signal customer_resolved(customer_id: int, happy: bool)
signal notice(message: String)
signal achievement_unlocked(title: String)
signal plated(dish: String, slot: int)
signal inventory_changed
signal shift_timed_out
signal endless_shift_ended
signal rush_began
signal rush_ended
signal final_seconds_beat(phase: float)

const Job = preload("res://game/model/cooking_job.gd")
const ChefArt = preload("res://game/world/chef_art.gd")
const SAVE_PATH := "user://save_data.cfg"
const BANANA := "Banana"
const PUNCH_REWARD := 26
const CRITICAL_SECONDS := 10.0
const WARNING_INTERVAL := 2.0
const MAX_SATISFACTION := 100
const TRAY_SIZE := NativePlateTray.CAPACITY
const SCANNER_SLOT := -1
const SCANNER_RECHARGE_SECONDS := 5.0
const INVENTORY_SIZE := TRAY_SIZE + 1
const SPEED_TIP_TIME := {Job.BURGER: 17.0, Job.CHICKEN: 19.0, Job.PIZZA: 22.5}
const SPEED_TIP_LEVEL_ALLOWANCE := [0.0, 0.3, 0.8, 1.0, 1.3, 1.5]
const ARCHETYPE_REGULAR := "regular"
const ARCHETYPE_COMMUTER := "commuter"
const ARCHETYPE_CRITIC := "critic"
const ARCHETYPE_PATIENCE := {ARCHETYPE_REGULAR: 1.0, ARCHETYPE_COMMUTER: 0.72, ARCHETYPE_CRITIC: 0.85}
const COMMUTER_EXTRA_PETOT := 3
const CRITIC_SERVE_BONUS := 120
const CRITIC_EXPIRE_PENALTY := 10
const CRITIC_BOOST_MULTIPLIER := 1.10
const ENDLESS_RUSH_INTERVAL := 90.0
const ENDLESS_RUSH_DURATION := 30.0
const ENDLESS_MAX_EXPIRED := 3

const LEVELS := [
	{
		"day": "DAY 1",
		"name": "Cozy Diner",
		"menu": [Job.BURGER, Job.CHICKEN, Job.PIZZA, Job.CHICKEN, Job.PIZZA, Job.BURGER],
		"quotas": [500, 1250, 2100],
		"duration": 300.0,
		"patience": 165.0,
		"arrival_spacing": [11.0],
	},
	{
		"day": "DAY 2",
		"name": "Pizza Bistro",
		"menu": [Job.PIZZA, Job.BURGER, Job.PIZZA, Job.CHICKEN, Job.PIZZA, Job.BURGER, Job.CHICKEN],
		"quotas": [600, 1550, 2550],
		"duration": 305.0,
		"patience": 170.0,
		"arrival_spacing": [10.0],
	},
	{
		"day": "DAY 3",
		"name": "Chicken Rush",
		"menu": [Job.CHICKEN, Job.BURGER, Job.CHICKEN, Job.PIZZA, Job.CHICKEN, Job.BURGER, Job.PIZZA, Job.BURGER],
		"quotas": [700, 1800, 3025],
		"duration": 320.0,
		"patience": 180.0,
		"arrival_spacing": [9.0, 15.0],
	},
	{
		"day": "DAY 4",
		"name": "Fryer Frenzy",
		"menu": [Job.CHICKEN, Job.PIZZA, Job.BURGER, Job.CHICKEN, Job.PIZZA, Job.CHICKEN, Job.BURGER, Job.PIZZA, Job.BURGER],
		"quotas": [800, 2050, 3525],
		"duration": 335.0,
		"patience": 190.0,
		"arrival_spacing": [8.0, 6.0, 17.0],
	},
	{
		"day": "DAY 5",
		"name": "Dinner Crowd",
		"menu": [Job.BURGER, Job.PIZZA, Job.CHICKEN, Job.BURGER, Job.PIZZA, Job.CHICKEN, Job.BURGER, Job.PIZZA, Job.CHICKEN, Job.BURGER],
		"quotas": [900, 2350, 4050],
		"duration": 355.0,
		"patience": 205.0,
		"arrival_spacing": [7.0, 6.0, 18.0],
	},
	{
		"day": "DAY 6",
		"name": "Final Shift",
		"menu": [Job.PIZZA, Job.CHICKEN, Job.BURGER, Job.PIZZA, Job.CHICKEN, Job.BURGER, Job.CHICKEN, Job.PIZZA, Job.BURGER, Job.CHICKEN, Job.PIZZA],
		"quotas": [1000, 2700, 4600],
		"duration": 375.0,
		"patience": 220.0,
		"arrival_spacing": [7.0, 5.0, 19.0],
	},
]

@export var patience_seconds := 165.0
@export var bake_seconds := 2.5
@export_range(0, 100) var late_order_penalty := 15
@export var score_happy := 250
@export var score_poor := 50
@export var speed_tip_bonus := 50
@export var combo_step_bonus := 25
@export var tray_trail_bonus := 25
@export var petot_happy := 5
@export var petot_poor := 1

var save_path := SAVE_PATH
var orders := KitchenQueue.new()
var _plate_tray := NativePlateTray.new()
var tray: Array[Dictionary]:
	get:
		return _plate_tray.snapshot()
	set(value):
		_plate_tray.assign(value)
var selected_slot := -1
var scanner_cooldown := 0.0
var scanner_equipped := false
var delivery_order := 0
var hand: Dictionary:
	get:
		return _plate_tray.plate_at(selected_slot)
var next_id := 1
var clock := 0.0
var shift_duration := 300.0
var time_left := 300.0
var rush_started := false
var _warning_beat := -1
var result_recorded := false
var timed_out := false
var score := 0
var satisfaction := MAX_SATISFACTION
var petot := 0
var _banked_petot := 0
var speed_tips := 0
var combo_bonus := 0
var time_bonus := 0
var cleaning_points := 0
var streak := 0
var running := false
var always_open_tray_trail := false
var deterministic_menus := false
var critic_boost_active := false
var endless_mode := false
var endless_served := 0
var endless_expired := 0
var endless_new_best := false

# Persisted progression & settings
var current_day := 0
var unlocked_day := 1
var level_stars: Array[int] = [0, 0, 0, 0, 0, 0]
var total_petot := 0
var chef_skins := NativeChefSkins.new()
var best_endless_score := 0
var best_endless_served := 0
var tutorial_seen := false
var first_delivery_done := false
var punch_seen := false
var punch_unlocked := false
var seen_tips: Dictionary = {}
var sound_on := true
var master_volume := 100.0
var music_volume := 65.0
var effects_volume := 100.0
var screen_shake := true


func _ready() -> void:
	load_progress()


func current_level() -> Dictionary:
	return LEVELS[clampi(current_day, 0, LEVELS.size() - 1)]


func is_endless_unlocked() -> bool:
	return level_stars.size() > 5 and level_stars[5] > 0


func select_day(day_index: int) -> void:
	endless_mode = false
	current_day = clampi(day_index, 0, LEVELS.size() - 1)
	var cfg := current_level()
	patience_seconds = float(cfg.patience)
	shift_duration = float(cfg.duration)


func select_endless() -> void:
	endless_mode = true
	current_day = LEVELS.size() - 1
	var cfg := current_level()
	patience_seconds = float(cfg.patience)
	shift_duration = float(cfg.duration)


func new_shift() -> void:
	if endless_mode:
		current_day = LEVELS.size() - 1
	var cfg := current_level()
	patience_seconds = float(cfg.patience)
	shift_duration = float(cfg.duration)
	time_left = shift_duration
	timed_out = false
	rush_started = false
	_warning_beat = -1
	result_recorded = false
	endless_served = 0
	endless_expired = 0
	endless_new_best = false
	orders = KitchenQueue.new()
	tray = [{}, {}, {}]
	selected_slot = SCANNER_SLOT
	scanner_cooldown = 0.0
	scanner_equipped = false
	delivery_order = 0
	clock = 0.0
	score = 0
	satisfaction = MAX_SATISFACTION
	petot = 0
	_banked_petot = 0
	speed_tips = 0
	combo_bonus = 0
	time_bonus = 0
	cleaning_points = 0
	streak = 0
	next_id = 1
	critic_boost_active = false
	running = true
	stats_changed.emit()
	inventory_changed.emit()
	orders_changed.emit()


func patience_for_archetype(archetype: String) -> float:
	return patience_seconds * float(ARCHETYPE_PATIENCE.get(archetype, 1.0))


func roll_archetype() -> String:
	if current_day < 2 or deterministic_menus:
		return ARCHETYPE_REGULAR
	var roll := randf()
	if roll < 0.60:
		return ARCHETYPE_REGULAR
	if roll < 0.85:
		return ARCHETYPE_COMMUTER
	return ARCHETYPE_CRITIC


func take_order(customer: int, food: String, remaining := -1.0, slot := -1, archetype := ARCHETYPE_REGULAR) -> Dictionary:
	var job_day := current_day
	if endless_mode:
		job_day = 5 if deterministic_menus else randi_range(4, 5)
	var job := Job.new(food, randi_range(2, 3), bake_seconds, job_day, randi()) if food != BANANA else null
	var max_patience := patience_for_archetype(archetype)
	var ticket := {
		"id": next_id,
		"customer": customer,
		"dish": food,
		"left": max_patience if remaining < 0 else remaining,
		"max_patience": max_patience,
		"archetype": archetype,
		"status": "Waiting",
		"complete": false,
		"job": job,
		"recipe": job.recipe_summary() if job else "Pick up in the kitchen",
		"front_since": -1.0,
		"slot": slot,
	}
	next_id += 1
	orders.enqueue(ticket)
	_mark_next_to_cook()
	orders_changed.emit()
	if food != BANANA:
		notice.emit("#%02d %s ordered" % [ticket.id, food])
	return ticket


func current() -> Dictionary:
	return {} if orders.is_empty() else orders.front()


func next_to_cook() -> Dictionary:
	for ticket in orders.snapshot():
		if ticket.dish != BANANA and ticket.left > 0.0 and ticket.status in ["Waiting", "Cooking"]:
			return ticket
	return {}


func can_spawn_punch() -> bool:
	return not endless_mode and current_day == 0 and not punch_unlocked


func record_punch_appearance() -> void:
	punch_seen = true
	save_progress()


func banana_order() -> Dictionary:
	if not running or current_day != 0 or punch_unlocked or time_left <= 0.0:
		return {}
	for ticket in orders.snapshot():
		if ticket.dish == BANANA and ticket.status == "Waiting" and ticket.left > 0.0:
			return ticket
	return {}


func pick_up_banana() -> bool:
	var ticket := banana_order()
	var index := _plate_tray.first_empty()
	if ticket.is_empty() or index < 0 or delivery_order != 0 or get_tree().paused:
		return false
	scanner_equipped = false
	selected_slot = index
	_store_ticket(ticket, true, index)
	orders_changed.emit()
	return true


func return_banana() -> bool:
	if not running or delivery_order != 0 or get_tree().paused:
		return false
	var ticket := selected_ticket()
	if ticket.get("dish") != BANANA:
		return false
	ticket.status = "Waiting"
	_remove_plate(ticket.id)
	orders_changed.emit()
	return true


func _mark_next_to_cook() -> void:
	var ticket := next_to_cook()
	if not ticket.is_empty() and ticket.front_since < 0.0:
		ticket.front_since = clock


func tray_full() -> bool:
	return _plate_tray.first_empty() == -1


func carried_plate_count() -> int:
	return _plate_tray.carried_count()


func mark_first_delivery_done() -> void:
	if not first_delivery_done:
		first_delivery_done = true
		save_progress()


func select_slot(index: int) -> bool:
	if (not running or time_left <= 0.0 or delivery_order != 0 or get_tree().paused
			or index < SCANNER_SLOT or index >= TRAY_SIZE):
		return false
	scanner_equipped = index == SCANNER_SLOT
	if index != selected_slot:
		selected_slot = index
		inventory_changed.emit()
	return true


func selected_ticket() -> Dictionary:
	if hand.is_empty():
		return {}
	for ticket in orders.snapshot():
		if (ticket.id == hand.order and ticket.customer == hand.customer
				and ticket.dish == hand.dish and ticket.status == "Ready" and ticket.left > 0.0):
			return ticket
	return {}


func lock_delivery(ticket: Dictionary) -> bool:
	if (delivery_order != 0 or not running or time_left <= 0.0 or get_tree().paused
			or ticket.is_empty() or not is_same(ticket, selected_ticket())):
		return false
	delivery_order = ticket.id
	return true


func unlock_delivery() -> void:
	delivery_order = 0


func can_cook(food: String) -> bool:
	var ticket := next_to_cook()
	return (running and time_left > 0.0 and not get_tree().paused and not tray_full()
		and delivery_order == 0 and not ticket.is_empty() and ticket.dish == food)


func begin(food: String) -> bool:
	if not can_cook(food):
		return false
	next_to_cook().status = "Cooking"
	orders_changed.emit()
	return true


func _process(delta: float) -> void:
	if not running:
		return
	clock += delta
	if not endless_mode:
		time_left = maxf(0.0, time_left - delta)
		if time_left <= 0.0:
			timed_out = true
			running = false
			shift_timed_out.emit()
			return
	var in_rush := rush_active()
	if in_rush and not rush_started:
		rush_started = true
		rush_began.emit()
	elif not in_rush and rush_started:
		rush_started = false
		rush_ended.emit()
	if critical_time():
		var elapsed := CRITICAL_SECONDS - time_left
		var beat := floori(elapsed / WARNING_INTERVAL)
		if beat > _warning_beat:
			_warning_beat = beat
			final_seconds_beat.emit(warning_phase())
	for ticket in orders.snapshot():
		ticket.left -= delta
		if ticket.left <= 0:
			_resolve(ticket, false, "Expired")
	var ticket := next_to_cook()
	if ticket.is_empty() or ticket.status != "Cooking":
		return
	ticket.job.tick(delta)
	if ticket.job.finished:
		_plate_ticket(ticket, ticket.job.quality)


func rush_threshold() -> float:
	return shift_duration * 0.5


func rush_active() -> bool:
	if not running:
		return false
	if endless_mode:
		return (clock >= ENDLESS_RUSH_INTERVAL
			and fposmod(clock - ENDLESS_RUSH_INTERVAL, ENDLESS_RUSH_INTERVAL) < ENDLESS_RUSH_DURATION)
	return time_left > 0.0 and time_left <= rush_threshold()


func rush_banner_active() -> bool:
	if not rush_active():
		return false
	if endless_mode:
		return fposmod(clock - ENDLESS_RUSH_INTERVAL, ENDLESS_RUSH_INTERVAL) < 3.5
	return time_left > rush_threshold() - 3.5


func critical_time() -> bool:
	return not endless_mode and rush_active() and time_left <= CRITICAL_SECONDS


func warning_phase() -> float:
	return fposmod(CRITICAL_SECONDS - time_left, WARNING_INTERVAL) if critical_time() else 0.0


func _plate_ticket(ticket: Dictionary, quality: bool) -> void:
	var index := _plate_tray.first_empty()
	if index == -1 or not running or not is_same(ticket, next_to_cook()):
		return
	var first_plate := carried_plate_count() == 0
	if first_plate and not scanner_equipped:
		selected_slot = index
	_store_ticket(ticket, quality, index)
	plated.emit(ticket.dish, index)
	orders_changed.emit()
	notice.emit("%s plated   •   Deliver ticket #%02d" % [ticket.dish, ticket.id])


func _store_ticket(ticket: Dictionary, quality: bool, index: int) -> void:
	ticket.status = "Ready"
	_plate_tray.store(index, {"order": ticket.id, "customer": ticket.customer, "dish": ticket.dish, "quality": quality})
	_mark_next_to_cook()
	inventory_changed.emit()


# Developer shortcut for the admin command controller.
func can_debug_complete_dish() -> bool:
	return ((OS.is_debug_build() or OS.has_feature("editor")) and running
		and time_left > 0.0 and not get_tree().paused and not tray_full()
		and delivery_order == 0 and not next_to_cook().is_empty())


func debug_complete_dish() -> void:
	if can_debug_complete_dish():
		_plate_ticket(next_to_cook(), true)


func deliver(ticket: Dictionary, puzzle_bonus := false) -> bool:
	if (not running or time_left <= 0.0 or get_tree().paused or ticket.is_empty()
			or delivery_order != ticket.id or not is_same(ticket, selected_ticket())):
		return false
	var happy: bool = hand.quality
	_resolve(ticket, happy, "Served" if happy else "Disappointed", puzzle_bonus)
	return true


func award_points(base_points: int) -> int:
	var multiplier := 2 if rush_active() else 1
	var points := roundi(float(base_points * multiplier * satisfaction) / MAX_SATISFACTION)
	score += points
	return points


func award_cleaning_points(base_points: int) -> int:
	var points := award_points(base_points)
	cleaning_points += points
	return points


func award_early_finish_bonus(all_guests_served: bool) -> int:
	if not all_guests_served or timed_out or time_left <= 0.0 or time_bonus > 0:
		return 0
	var bonus := roundi(time_left * 3.0 * float(satisfaction) / MAX_SATISFACTION)
	if bonus <= 0:
		return 0
	time_bonus = bonus
	score += time_bonus
	stats_changed.emit()
	return time_bonus


func reduce_satisfaction(amount: int) -> void:
	var previous := satisfaction
	satisfaction = clampi(satisfaction - amount, 0, MAX_SATISFACTION)
	if satisfaction != previous:
		stats_changed.emit()
	if endless_mode and running and satisfaction <= 0:
		running = false
		endless_shift_ended.emit()


func record_line_abandon() -> void:
	if not endless_mode or not running:
		return
	endless_expired += 1
	satisfaction = maxi(0, satisfaction - late_order_penalty)
	stats_changed.emit()


func _resolve(ticket: Dictionary, happy: bool, status: String, puzzle_bonus := false) -> void:
	if ticket.status in ["Served", "Disappointed", "Expired"]:
		return
	ticket.status = status
	ticket.complete = happy
	var is_banana: bool = ticket.dish == BANANA
	var archetype: String = String(ticket.get("archetype", ARCHETYPE_REGULAR))
	var had_critic_boost := critic_boost_active
	var commuter_fast_tip := false
	var unlock_punch := is_banana and status == "Served" and not punch_unlocked
	if unlock_punch:
		punch_unlocked = true
		petot += PUNCH_REWARD
		total_petot += PUNCH_REWARD
		_banked_petot += PUNCH_REWARD
		save_progress()
	elif status == "Served" and not is_banana:
		streak += 1
		if endless_mode:
			endless_served += 1
		var deadline: float = SPEED_TIP_TIME.get(ticket.dish, 22.5) + SPEED_TIP_LEVEL_ALLOWANCE[current_day]
		if ticket.dish == Job.CHICKEN:
			var fry_time := 0.0
			for target in ticket.job.fry_targets:
				fry_time += float(target)
			# Give each ticket the same handling time after its required frying.
			deadline += maxf(0.0, fry_time - 4.0)
		var fast := clock - float(ticket.front_since) <= deadline
		var tip_base := speed_tip_bonus * 2 if archetype == ARCHETYPE_COMMUTER else speed_tip_bonus
		var tip := tip_base if fast else 0
		commuter_fast_tip = archetype == ARCHETYPE_COMMUTER and tip > 0
		var combo := (streak - 1) * combo_step_bonus if streak >= 2 else 0
		var trail_bonus := tray_trail_bonus if puzzle_bonus else 0
		var critic_bonus := CRITIC_SERVE_BONUS if archetype == ARCHETYPE_CRITIC else 0
		if archetype == ARCHETYPE_CRITIC:
			satisfaction = MAX_SATISFACTION
		var base_total := score_happy + tip + combo + trail_bonus + critic_bonus
		if had_critic_boost:
			base_total = roundi(float(base_total) * CRITIC_BOOST_MULTIPLIER)
			critic_boost_active = false
		speed_tips += tip
		combo_bonus += combo
		award_points(base_total)
		var extra_petot := (COMMUTER_EXTRA_PETOT if archetype == ARCHETYPE_COMMUTER else 2) if tip > 0 else 0
		petot += petot_happy + extra_petot
		if archetype == ARCHETYPE_CRITIC:
			critic_boost_active = true
	elif status == "Disappointed" and not is_banana:
		streak = 0
		var base_total := score_poor + (tray_trail_bonus if puzzle_bonus else 0)
		if had_critic_boost:
			base_total = roundi(float(base_total) * CRITIC_BOOST_MULTIPLIER)
			critic_boost_active = false
		award_points(base_total)
		petot += petot_poor
	elif status != "Served":
		streak = 0
	if status == "Expired":
		var penalty := late_order_penalty + (CRITIC_EXPIRE_PENALTY if archetype == ARCHETYPE_CRITIC else 0)
		satisfaction = maxi(0, satisfaction - penalty)
		if endless_mode:
			endless_expired += 1
	else:
		satisfaction = MAX_SATISFACTION
	orders.withdraw(ticket)
	_mark_next_to_cook()
	if delivery_order == ticket.id:
		unlock_delivery()
	_remove_plate(ticket.id)
	customer_resolved.emit(ticket.customer, happy)
	stats_changed.emit()
	orders_changed.emit()
	if unlock_punch:
		achievement_unlocked.emit("PUNCH!")
	elif not is_banana:
		if status == "Served" and archetype == ARCHETYPE_CRITIC:
			notice.emit("Ticket #%02d   •   Served  •  Critic +10%% Next Dish" % ticket.id)
		elif status == "Served" and commuter_fast_tip:
			notice.emit("Ticket #%02d   •   Served  •  2× Speed Tip!" % ticket.id)
		else:
			notice.emit("Ticket #%02d   •   %s" % [ticket.id, status])


func _remove_plate(id: int) -> void:
	var index := _plate_tray.remove_order(id)
	if index < 0:
		return
	if selected_slot == index:
		selected_slot = _plate_tray.next_occupied(index)
	inventory_changed.emit()


func stars_for_points(points: int) -> int:
	var stars := 0
	for quota in current_level().quotas:
		if points >= quota:
			stars += 1
	return stars


func next_star_quota() -> int:
	var stars := stars_for_points(score)
	return current_level().quotas[stars] if stars < 3 else 0


func record_shift_result() -> int:
	if endless_mode:
		if result_recorded:
			return 0
		result_recorded = true
		total_petot += petot - _banked_petot
		var improved := score > best_endless_score or endless_served > best_endless_served
		endless_new_best = improved and (score > 0 or endless_served > 0)
		if score > best_endless_score:
			best_endless_score = score
		if endless_served > best_endless_served:
			best_endless_served = endless_served
		save_progress()
		return 0
	var stars := stars_for_points(score)
	if result_recorded:
		return stars
	result_recorded = true
	total_petot += petot - _banked_petot
	level_stars[current_day] = maxi(level_stars[current_day], stars)
	if stars > 0 and current_day + 1 < LEVELS.size():
		unlocked_day = maxi(unlocked_day, current_day + 2)
	save_progress()
	return stars


func mark_tutorial_seen() -> void:
	if not tutorial_seen:
		tutorial_seen = true
		save_progress()


func has_seen_tip(tip_id: String) -> bool:
	return bool(seen_tips.get(tip_id, false))


func mark_tip_seen(tip_id: String) -> bool:
	if has_seen_tip(tip_id):
		return false
	seen_tips[tip_id] = true
	save_progress()
	return true


func chef_progress() -> Dictionary:
	var stars := 0
	for earned in level_stars:
		stars += earned
	return {"day": unlocked_day, "stars": stars, "delivery": int(first_delivery_done), "punch": int(punch_unlocked)}


func claim_chef_reward(id: String) -> bool:
	if not ChefArt.frames(chef_skins.get_skin(id)):
		return false
	var previous := chef_skins.save_state()
	if not chef_skins.claim_reward(id, chef_progress()):
		return false
	# Commit ownership before any presentation, including skip or scene exit.
	if save_progress() != OK:
		chef_skins.restore(previous)
		return false
	stats_changed.emit()
	return true


func mark_skin_seen(id: String) -> bool:
	var previous := chef_skins.save_state()
	if not chef_skins.mark_seen(id):
		return false
	if save_progress() != OK:
		chef_skins.restore(previous)
		return false
	return true


func unlock_chef_skin(id: String) -> bool:
	if chef_skins.get_skin(id).get("method") == "milestone":
		return claim_chef_reward(id)
	if not ChefArt.frames(chef_skins.get_skin(id)):
		return false
	var previous := chef_skins.save_state()
	var balance := chef_skins.unlock(id, total_petot, unlocked_day)
	if balance < 0:
		return false
	var old_balance := total_petot
	total_petot = balance
	if save_progress() != OK:
		total_petot = old_balance
		chef_skins.restore(previous)
		return false
	stats_changed.emit()
	return true


func equip_chef_skin(id: String) -> bool:
	if not ChefArt.frames(chef_skins.get_skin(id)):
		return false
	var previous := chef_skins.save_state()
	if not chef_skins.equip(id):
		return false
	if save_progress() != OK:
		chef_skins.restore(previous)
		return false
	chef_skin_changed.emit()
	return true


func save_progress() -> Error:
	var cfg := _settings_config()
	cfg.set_value("progress", "unlocked_day", unlocked_day)
	cfg.set_value("progress", "level_stars", level_stars)
	cfg.set_value("progress", "total_petot", total_petot)
	cfg.set_value("progress", "chef_skins", chef_skins.save_state())
	cfg.set_value("progress", "best_endless_score", best_endless_score)
	cfg.set_value("progress", "best_endless_served", best_endless_served)
	cfg.set_value("progress", "tutorial_seen", tutorial_seen)
	cfg.set_value("progress", "first_delivery_done", first_delivery_done)
	cfg.set_value("progress", "punch_seen", punch_seen)
	cfg.set_value("progress", "punch_unlocked", punch_unlocked)
	cfg.set_value("progress", "seen_tips", seen_tips)
	return cfg.save(save_path)


func reset_progress() -> Error:
	var cfg := _settings_config()
	var error := cfg.save(save_path)
	if error == OK:
		_read_progress(cfg)
		select_day(0)
	return error


func _settings_config() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "sound_on", sound_on)
	cfg.set_value("settings", "master_volume", master_volume)
	cfg.set_value("settings", "music_volume", music_volume)
	cfg.set_value("settings", "effects_volume", effects_volume)
	cfg.set_value("settings", "screen_shake", screen_shake)
	return cfg


func load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return
	_read_progress(cfg)
	sound_on = bool(cfg.get_value("settings", "sound_on", true))
	master_volume = clampf(float(cfg.get_value("settings", "master_volume", 100.0)), 0.0, 100.0)
	music_volume = clampf(float(cfg.get_value("settings", "music_volume", 65.0)), 0.0, 100.0)
	effects_volume = clampf(float(cfg.get_value("settings", "effects_volume", 100.0)), 0.0, 100.0)
	screen_shake = bool(cfg.get_value("settings", "screen_shake", true))


func _read_progress(cfg: ConfigFile) -> void:
	unlocked_day = clampi(int(cfg.get_value("progress", "unlocked_day", 1)), 1, LEVELS.size())
	var saved_stars = cfg.get_value("progress", "level_stars", [0, 0, 0, 0, 0, 0])
	if saved_stars is Array and saved_stars.size() == LEVELS.size():
		for i in LEVELS.size():
			level_stars[i] = clampi(int(saved_stars[i]), 0, 3)
	total_petot = maxi(0, int(cfg.get_value("progress", "total_petot", 0)))
	chef_skins.restore(cfg.get_value("progress", "chef_skins", {}))
	if not ChefArt.frames(chef_skins.current()):
		chef_skins.equip("default")
	chef_skin_changed.emit()
	best_endless_score = maxi(0, int(cfg.get_value("progress", "best_endless_score", 0)))
	best_endless_served = maxi(0, int(cfg.get_value("progress", "best_endless_served", 0)))
	tutorial_seen = bool(cfg.get_value("progress", "tutorial_seen", false))
	first_delivery_done = bool(cfg.get_value("progress", "first_delivery_done", false))
	punch_unlocked = bool(cfg.get_value("progress", "punch_unlocked", false))
	punch_seen = punch_unlocked or bool(cfg.get_value("progress", "punch_seen", false))
	seen_tips = {}
	var saved_tips = cfg.get_value("progress", "seen_tips", {})
	if saved_tips is Dictionary:
		for tip_id in saved_tips:
			if bool(saved_tips[tip_id]):
				seen_tips[String(tip_id)] = true
	elif saved_tips is PackedStringArray or saved_tips is Array:
		for tip_id in saved_tips:
			seen_tips[String(tip_id)] = true
