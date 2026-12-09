extends Node

signal orders_changed
signal stats_changed
signal customer_resolved(customer_id: int, happy: bool)
signal notice(message: String)
signal plated(dish: String)
signal shift_timed_out

const Job = preload("res://game/model/cooking_job.gd")
const SAVE_PATH := "user://save_data.cfg"

const LEVELS := [
	{
		"day": "DAY 1",
		"name": "Cozy Diner",
		"menu": [Job.BURGER, Job.CHICKEN, Job.PIZZA, Job.CHICKEN, Job.PIZZA, Job.BURGER],
		"target": 5,
		"duration": 180.0,
		"patience": 165.0,
		"spawn_interval": 8.0,
	},
	{
		"day": "DAY 2",
		"name": "Pizza Bistro",
		"menu": [Job.PIZZA, Job.BURGER, Job.PIZZA, Job.CHICKEN, Job.PIZZA, Job.BURGER],
		"target": 5,
		"duration": 175.0,
		"patience": 150.0,
		"spawn_interval": 7.5,
	},
	{
		"day": "DAY 3",
		"name": "Chicken Rush",
		"menu": [Job.CHICKEN, Job.BURGER, Job.CHICKEN, Job.PIZZA, Job.CHICKEN, Job.BURGER, Job.PIZZA],
		"target": 5,
		"duration": 185.0,
		"patience": 145.0,
		"spawn_interval": 7.0,
	},
	{
		"day": "DAY 4",
		"name": "Fryer Frenzy",
		"menu": [Job.CHICKEN, Job.PIZZA, Job.BURGER, Job.CHICKEN, Job.PIZZA, Job.CHICKEN, Job.BURGER],
		"target": 6,
		"duration": 180.0,
		"patience": 135.0,
		"spawn_interval": 6.5,
	},
	{
		"day": "DAY 5",
		"name": "Dinner Crowd",
		"menu": [Job.BURGER, Job.PIZZA, Job.CHICKEN, Job.BURGER, Job.PIZZA, Job.CHICKEN, Job.BURGER, Job.PIZZA],
		"target": 6,
		"duration": 195.0,
		"patience": 125.0,
		"spawn_interval": 6.0,
	},
	{
		"day": "DAY 6",
		"name": "Final Shift",
		"menu": [Job.PIZZA, Job.CHICKEN, Job.BURGER, Job.PIZZA, Job.CHICKEN, Job.BURGER, Job.CHICKEN, Job.PIZZA],
		"target": 7,
		"duration": 190.0,
		"patience": 115.0,
		"spawn_interval": 5.5,
	},
]

@export var spawn_interval := 8.0
@export var patience_seconds := 165.0
@export var fry_seconds := 4.0
@export var golden_window := 4.5
@export var bake_seconds := 2.5
@export_range(2, 5) var chicken_batches := 3
@export_range(3, 4) var burger_layers := 3
@export var score_happy := 250
@export var score_poor := 50
@export var speed_tip_bonus := 50
@export var combo_step_bonus := 25
@export var petot_happy := 5
@export var petot_poor := 1

var orders := KitchenQueue.new()
var hand: Dictionary = {}
var next_id := 1
var clock := 0.0
var shift_duration := 180.0
var time_left := 180.0
var timed_out := false
var score := 0
var petot := 0
var speed_tips := 0
var combo_bonus := 0
var streak := 0
var running := false

# Persisted progression & settings
var current_day := 0
var unlocked_day := 1
var level_stars: Array[int] = [0, 0, 0, 0, 0, 0]
var total_petot := 0
var tutorial_seen := false
var sound_on := true
var master_volume := 100.0
var music_volume := 65.0
var screen_shake := true


func _ready() -> void:
	load_progress()


func current_level() -> Dictionary:
	return LEVELS[clampi(current_day, 0, LEVELS.size() - 1)]


func select_day(day_index: int) -> void:
	current_day = clampi(day_index, 0, LEVELS.size() - 1)
	var cfg := current_level()
	patience_seconds = float(cfg.patience)
	spawn_interval = float(cfg.spawn_interval)
	shift_duration = float(cfg.duration)


func new_shift() -> void:
	var cfg := current_level()
	patience_seconds = float(cfg.patience)
	spawn_interval = float(cfg.spawn_interval)
	shift_duration = float(cfg.duration)
	time_left = shift_duration
	timed_out = false
	orders = KitchenQueue.new()
	hand.clear()
	clock = 0.0
	score = 0
	petot = 0
	speed_tips = 0
	combo_bonus = 0
	streak = 0
	next_id = 1
	running = true
	stats_changed.emit()


func take_order(customer: int, food: String, remaining := -1.0) -> Dictionary:
	var job := Job.new(food, chicken_batches, fry_seconds, golden_window, bake_seconds, burger_layers, randi_range(0, 2))
	var ticket := {
		"id": next_id,
		"customer": customer,
		"dish": food,
		"left": patience_seconds if remaining < 0 else remaining,
		"status": "Waiting",
		"complete": false,
		"job": job,
	}
	next_id += 1
	orders.enqueue(ticket)
	orders_changed.emit()
	notice.emit("Ticket #%02d   •   %s" % [ticket.id, food])
	return ticket


func current() -> Dictionary:
	return {} if orders.is_empty() else orders.front()


func begin(food: String) -> bool:
	if orders.is_empty() or not hand.is_empty() or current().dish != food:
		return false
	current().status = "Cooking"
	orders_changed.emit()
	return true


func _process(delta: float) -> void:
	if not running:
		return
	clock += delta
	time_left = maxf(0.0, time_left - delta)
	if time_left <= 0.0:
		timed_out = true
		running = false
		shift_timed_out.emit()
		return
	for ticket in orders.snapshot():
		ticket.left -= delta
		if ticket.left <= 0:
			_resolve(ticket, false, "Expired")
	var ticket := current()
	if ticket.is_empty() or ticket.status != "Cooking":
		return
	ticket.job.tick(delta)
	if ticket.job.finished:
		ticket.status = "Ready"
		hand = {"order": ticket.id, "dish": ticket.dish, "quality": ticket.job.quality}
		plated.emit(ticket.dish)
		orders_changed.emit()
		notice.emit("%s plated   •   Deliver ticket #%02d" % [ticket.dish, ticket.id])


func deliver(customer: int) -> bool:
	var ticket := current()
	if ticket.is_empty() or hand.is_empty() or ticket.customer != customer:
		return false
	var happy: bool = hand.order == ticket.id and hand.dish == ticket.dish and hand.quality and ticket.left > 0
	_resolve(ticket, happy, "Served" if happy else "Disappointed")
	return true


func _resolve(ticket: Dictionary, happy: bool, status: String) -> void:
	ticket.status = status
	ticket.complete = happy
	if status == "Served":
		streak += 1
		var tip := speed_tip_bonus if float(ticket.left) >= patience_seconds * 0.50 else 0
		var combo := (streak - 1) * combo_step_bonus if streak >= 2 else 0
		speed_tips += tip
		combo_bonus += combo
		score += score_happy + tip + combo
		petot += petot_happy + (2 if tip > 0 else 0)
	elif status == "Disappointed":
		streak = 0
		score += score_poor
		petot += petot_poor
	else:
		streak = 0
	if not hand.is_empty() and hand.order == ticket.id:
		hand.clear()
	if ticket == current():
		orders.dequeue()
	else:
		orders.withdraw(ticket)
	customer_resolved.emit(ticket.customer, happy)
	stats_changed.emit()
	orders_changed.emit()
	notice.emit("Ticket #%02d   •   %s" % [ticket.id, status])


func record_shift_result(correct: int, total: int, target: int) -> int:
	total_petot += petot
	var passed := correct >= target and not timed_out
	var stars := 0
	if passed:
		stars = 3 if correct >= total else 2
		level_stars[current_day] = maxi(level_stars[current_day], stars)
		if current_day + 2 > unlocked_day and current_day + 1 < LEVELS.size():
			unlocked_day = current_day + 2
	save_progress()
	return stars


func mark_tutorial_seen() -> void:
	if not tutorial_seen:
		tutorial_seen = true
		save_progress()


func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "unlocked_day", unlocked_day)
	cfg.set_value("progress", "level_stars", level_stars)
	cfg.set_value("progress", "total_petot", total_petot)
	cfg.set_value("progress", "tutorial_seen", tutorial_seen)
	cfg.set_value("settings", "sound_on", sound_on)
	cfg.set_value("settings", "master_volume", master_volume)
	cfg.set_value("settings", "music_volume", music_volume)
	cfg.set_value("settings", "screen_shake", screen_shake)
	cfg.save(SAVE_PATH)


func load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	unlocked_day = clampi(int(cfg.get_value("progress", "unlocked_day", 1)), 1, LEVELS.size())
	var saved_stars = cfg.get_value("progress", "level_stars", [0, 0, 0, 0, 0, 0])
	if saved_stars is Array and saved_stars.size() == LEVELS.size():
		for i in LEVELS.size():
			level_stars[i] = clampi(int(saved_stars[i]), 0, 3)
	total_petot = maxi(0, int(cfg.get_value("progress", "total_petot", 0)))
	tutorial_seen = bool(cfg.get_value("progress", "tutorial_seen", false))
	sound_on = bool(cfg.get_value("settings", "sound_on", true))
	master_volume = clampf(float(cfg.get_value("settings", "master_volume", 100.0)), 0.0, 100.0)
	music_volume = clampf(float(cfg.get_value("settings", "music_volume", 65.0)), 0.0, 100.0)
	screen_shake = bool(cfg.get_value("settings", "screen_shake", true))
