extends Node2D

const BURGER = preload("res://game/stations/Burger.tscn")
const CHICKEN = preload("res://game/stations/Chicken.tscn")
const PIZZA = preload("res://game/stations/Pizza.tscn")
const CLEANING = preload("res://game/world/cleaning.gd")
const PIXEL_FX = preload("res://game/world/pixel_fx.gd")
const TRAY_TRAIL = preload("res://game/stations/tray_trail.gd")
const ADMIN_COMMANDS = preload("res://game/ui/admin_commands.gd")
const RUSH_OVERLAY = preload("res://game/ui/rush_overlay.gd")
const SERVICE_DOOR = preload("res://game/world/service_door.gd")
const WORLD_LIGHT = preload("res://game/world/world_light.gd")
const STATION_MARKER = preload("res://game/world/station_marker.gd")
const STATIONS := {"Burger": ["Burger",BURGER], "Fried Chicken": ["FriedChicken",CHICKEN], "Pizza": ["Pizza",PIZZA]}
const STATION_NAMES := {"Burger": "grill", "Fried Chicken": "fryer", "Pizza": "oven"}
const STATION_REACH := 84.0
const BANANA_REACH := 55.0
const BANANA_PICKUP_HINT := "E   Pick up Banana"

@export_range(0.05, 1.0, 0.01) var kitchen_entry_delay := 0.07
@export var smart_tray_pacing := true
@onready var diner_pad: CollisionShape2D = $Diner/Passage/Shape
@onready var diner := $Diner
@onready var kitchen := $Kitchen
@onready var banana: Sprite2D = $Kitchen/Banana
@onready var chef := $Diner/Chef
@onready var hud := $Interface/HUD
@onready var cleaning := CLEANING.new()
var in_kitchen := false
var transitioning := false
var station: Control
var admin_commands: ADMIN_COMMANDS
var kitchen_lighting: Node2D
var rush_overlay: CanvasLayer
var touch_controls: Node2D
var pad_time := 0.0
var pad_armed := true
var results_shown := false
var doors: Array[Node2D] = []
var door_urgency: Node2D
var _urgency_pulse_time := 0.0
var station_markers: Dictionary = {}
var banana_marker: Node2D

const DAY_LIGHTS := [Color("#fff2dc"), Color("#ffe5d9"), Color("#f4fbff"),
	Color("#ffe2bc"), Color("#ecdfeb"), Color("#d2dfff")]

func _ready() -> void:
	hud.guests = diner.guests
	Session.new_shift()
	cleaning.z_index = -1
	cleaning.chef = chef
	cleaning.spill_spawned.connect(_on_spill_spawned)
	diner.add_child(cleaning)
	Audio.play_shift_music(Session.current_day)
	Session.rush_began.connect(_start_rush)
	Session.rush_ended.connect(_end_rush)
	rush_overlay = RUSH_OVERLAY.new()
	add_child(rush_overlay)
	hud.sync()
	hud.tray_belt.can_select = _can_interact
	hud.tray_belt.scan_requested.connect(_scan_from_belt)
	hud.tray_belt.bell_requested.connect(_ring_bell_from_hud)
	hud.tray_belt.interact_requested.connect(_interact)
	hud.tray_belt.set_bell_bonus(diner.BELL_BONUS)
	diner.shift_finished.connect(_finish_shift)
	diner.delivery_requested.connect(_open_delivery)
	Session.shift_timed_out.connect(_finish_shift)
	Session.endless_shift_ended.connect(_finish_shift)
	Session.customer_resolved.connect(_on_customer_resolved)
	if OS.has_feature("mobile") or "--touch-controls" in OS.get_cmdline_user_args():
		touch_controls = preload("res://game/ui/touch_controls.gd").new()
		$Interface.add_child(touch_controls)
		hud.tray_belt.set_touch_mode(true)
	$Interface/Fade.color.a = 1.0
	var intro_fade := create_tween()
	intro_fade.tween_property($Interface/Fade,"color:a",0.0,0.24)
	chef.position = diner.get_node("Spawn").position
	kitchen.hide()
	kitchen.get_node("Solids").collision_layer = 0
	for room in [diner, kitchen]:
		room.get_node("PortalGlow").hide()
		room.get_node("Background").modulate = DAY_LIGHTS[Session.current_day]
		var lighting := WORLD_LIGHT.new()
		lighting.day = Session.current_day
		lighting.in_kitchen = room == kitchen
		lighting.z_index = -4
		room.add_child(lighting)
		lighting.install_fixtures(room.get_node("Solids"))
		var door := SERVICE_DOOR.new()
		door.position = room.get_node("Passage/Shape").position
		door.scale.x = -1 if room == kitchen else 1
		door.z_index = -3
		room.add_child(door)
		if room == kitchen:
			kitchen_lighting = lighting
			door.opened.connect(lighting.swing_pan)
			door_urgency = _build_door_urgency(door.position)
			kitchen.add_child(door_urgency)
		doors.append(door)
	for dish in STATIONS:
		var marker := STATION_MARKER.new()
		marker.icon = DinerUI.dish_icon(dish)
		marker.dish = dish
		marker.position = kitchen.get_node(STATIONS[dish][0]).position + Vector2(0, -42)
		marker.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		kitchen.add_child(marker)
		station_markers[dish] = marker
	banana_marker = STATION_MARKER.new()
	banana_marker.icon = banana.texture
	banana_marker.position = banana.position + Vector2(0, -32)
	banana_marker.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	banana_marker.hide()
	kitchen.add_child(banana_marker)
	if Session.endless_mode:
		hud.announce("ENDLESS NIGHT SHIFT  •  Survive the rush! 3 expired orders end the shift")
	else:
		hud.announce("%s  •  First star at %d points" % [Session.current_level().day, Session.next_star_quota()])
	if OS.is_debug_build() or OS.has_feature("editor"):
		admin_commands = ADMIN_COMMANDS.new()
		admin_commands.name = "AdminCommands"
		admin_commands.finish_requested.connect(_dev_finish_level)
		add_child(admin_commands)
	if Session.current_day == 0 and not Session.tutorial_seen:
		intro_fade.finished.connect(hud.open_tutorial)


func _on_customer_resolved(_id: int, happy: bool) -> void:
	if Session.screen_shake:
		_shake(3.0 if happy else 7.0)


func _shake(strength: float) -> void:
	var t := create_tween()
	t.tween_property(self, "position", Vector2(strength, -strength * 0.5), 0.04)
	t.tween_property(self, "position", Vector2(-strength * 0.7, strength * 0.5), 0.04)
	t.tween_property(self, "position", Vector2.ZERO, 0.06)

func _physics_process(delta: float) -> void:
	if not Session.running or transitioning or station:
		return
	var pad: CollisionShape2D = kitchen.get_node("Passage/Shape") if in_kitchen else diner_pad
	var feet_center := pad.to_local(chef.global_position)
	var moving_into_door := Input.get_action_strength("move_down") > 0.2
	if not moving_into_door:
		pad_armed = true
	if not pad.shape.get_rect().has_point(feet_center) or not moving_into_door:
		pad_time = 0.0
	elif pad_armed:
		pad_time += delta
		if pad_time + 0.000001 >= kitchen_entry_delay:
			_start_transition()

func _start_transition() -> void:
	transitioning = true
	pad_time = 0.0
	pad_armed = false
	chef.controls_enabled = false
	doors[int(in_kitchen)].open()
	Audio.cue("service_door")
	_transition.call_deferred()

func _transition() -> void:
	var fade: ColorRect = $Interface/Fade
	var tween := create_tween()
	tween.tween_interval(0.06)
	tween.tween_property(fade, "color:a", 1.0, 0.10)
	await tween.finished
	if not Session.running:
		fade.color.a = 0.0
		transitioning = false
		return
	in_kitchen = not in_kitchen
	hud.tray_belt.set_kitchen(in_kitchen)
	diner.visible = not in_kitchen
	kitchen.visible = in_kitchen
	diner.get_node("Solids").collision_layer = 0 if in_kitchen else 1
	kitchen.get_node("Solids").collision_layer = 1 if in_kitchen else 0
	var room: Node2D = kitchen if in_kitchen else diner
	chef.set_collision_mask_value(3, not in_kitchen)
	chef.reparent(room,false)
	chef.position = room.get_node("Spawn" if in_kitchen else "ReturnSpawn").position
	chef.ignore_south_until_released = Input.is_action_pressed("move_down")
	doors[int(in_kitchen)].open()
	var reveal := create_tween()
	reveal.tween_property(fade, "color:a", 0.0, 0.11)
	await reveal.finished
	transitioning = false
	chef.controls_enabled = Session.running

func nearby_station() -> String:
	for dish in STATIONS:
		if chef.position.distance_to(kitchen.get_node(STATIONS[dish][0]).position) <= STATION_REACH:
			return dish
	return ""

func _near_available_banana() -> bool:
	return chef.position.distance_to(banana.position) <= BANANA_REACH and diner.can_pick_up_banana()

func _can_interact() -> bool:
	return (Session.running and not transitioning and not is_instance_valid(station)
		and not hud.tutorial_overlay.visible and not get_tree().paused)

func _process(delta: float) -> void:
	_update_door_urgency(delta)
	rush_overlay.show_station_stats = is_instance_valid(station)
	rush_overlay.has_active_spills = cleaning.tree != null
	hud.update_guide(is_instance_valid(station), touch_controls != null)
	if touch_controls:
		touch_controls.visible = Session.running and not transitioning and not is_instance_valid(station)
	var can_interact := _can_interact()
	var order_prompt: bool = diner.update_order_prompt(chef.position, can_interact and not in_kitchen,
		touch_controls != null)
	hud.tray_belt.set_bell_status(_bell_block_reason())
	if not can_interact:
		return
	cleaning.tick(delta, in_kitchen)
	diner.tint_table_lips(cleaning.SCAN_DIM.a if cleaning.scan_left > 0.0 else 0.0)
	var hint := ""
	if in_kitchen:
		var dish := nearby_station()
		var ticket := Session.next_to_cook()
		var banana_available: bool = diner.can_pick_up_banana()
		banana_marker.visible = banana_available
		if banana_available:
			banana_marker.update_marker(false, true, delta)
		for key in station_markers:
			station_markers[key].update_marker(key == dish, Session.can_cook(key), delta)
		if banana_available and chef.position.distance_to(banana.position) <= BANANA_REACH and not Session.tray_full():
			hint = BANANA_PICKUP_HINT
		elif Session.tray_full():
			hint = "Tray full — deliver a dish first"
		elif not dish.is_empty() and Session.can_cook(dish):
			hint = "E   Cook %s #%02d" % [dish, ticket.id]
		elif banana_available:
			hint = "Pick up the Banana at the upper-left ingredient bins."
		elif not ticket.is_empty():
			var needed: String = ticket.dish
			hint = "Next order: %s — head to the %s." % [needed, STATION_NAMES[needed]]
		elif not Session.hand.is_empty():
			hint = "Take plate #%02d through the south service door." % Session.hand.order
		elif Session.carried_plate_count() > 0:
			hint = "Choose a dish from the tray belt."
		else:
			hint = "Approach the next customer in the diner."
	else:
		hint = diner.prompt_at(chef.position)
		if order_prompt:
			hint = ""
		elif not hint.begins_with("E   ") and not hint.begins_with("This plate belongs") and not Session.hand.is_empty():
			hint = "Bring plate #%02d to customer #%02d." % [Session.hand.order, Session.hand.customer]
		elif hint.is_empty() and not Session.next_to_cook().is_empty():
			hint = "Enter the kitchen through the south service door"
		elif hint.is_empty() and Session.carried_plate_count() > 0:
			hint = "Choose a dish from the tray belt."
		elif hint.is_empty():
			hint = "Approach the next customer."
	var cleaning_hint := cleaning.hint_at(chef.position, in_kitchen, touch_controls != null)
	if hint != BANANA_PICKUP_HINT:
		if cleaning.message_left > 0.0:
			hint = cleaning_hint
		elif (not order_prompt and not cleaning_hint.is_empty() and not hint.begins_with("E   Serve")
				and (cleaning_hint.begins_with("E   ") or not hint.begins_with("E   "))):
			hint = cleaning_hint
	if (Session.hand.get("dish") == Session.BANANA and cleaning_hint.is_empty()
			and not hint.begins_with("E   ") and not hint.begins_with("This plate belongs")):
		hint = "Deliver the Banana"
		if not touch_controls:
			hint += "  •  Q returns it to the kitchen"
	hud.hint(hint.replace("E   ", "USE   ") if touch_controls else hint)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if ((event.keycode == KEY_Q or event.physical_keycode == KEY_Q) and Session.running and not station and not transitioning
				and not get_tree().paused and not hud.tutorial_overlay.visible):
			if Session.return_banana():
				get_viewport().set_input_as_handled()
				return
			if Session.selected_slot == Session.SCANNER_SLOT:
				cleaning.scan(in_kitchen)
				get_viewport().set_input_as_handled()
				return
		var index := [KEY_1, KEY_2, KEY_3, KEY_4].find(event.keycode)
		if index == -1:
			index = [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4].find(event.keycode)
		if index != -1:
			if not transitioning and not station:
				Session.select_slot(index - 1)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("pause_shift") or event.is_action_pressed("pause"):
		if Session.running and not transitioning and (event.is_action_pressed("pause_shift") or not is_instance_valid(station)):
			hud.toggle_pause()
			get_viewport().set_input_as_handled()
		return
	if not (event.is_action_pressed("interact") or event.is_action_pressed("interact_push")):
		return
	_interact()
	get_viewport().set_input_as_handled()

func _scan_from_belt() -> void:
	if _can_interact():
		cleaning.scan(in_kitchen)

func _bell_block_reason() -> String:
	if in_kitchen:
		return "Available in the diner"
	if not _can_interact():
		return "Bell unavailable"
	return diner.bell_block_reason(chef.position)

func _ring_bell_from_hud() -> void:
	if _can_interact() and not in_kitchen:
		diner.ring_bell(chef.position)
	hud.tray_belt.set_bell_status(_bell_block_reason())

func _interact() -> void:
	if not _can_interact():
		return
	if in_kitchen:
		if _near_available_banana() and Session.pick_up_banana():
			Audio.cue("tap")
			return
		var dish := nearby_station()
		if dish == "":
			return
		if Session.begin(dish):
			station = STATIONS[dish][1].instantiate()
			_show_station()
			_show_station_tip(dish)
		elif Session.tray_full():
			hud.announce("Tray full — deliver a dish first")
		elif Session.next_to_cook().is_empty():
			hud.announce("Approach the next customer in the diner.")
		else:
			hud.announce("Next ticket needs the %s station." % Session.next_to_cook().dish)
	else:
		if not diner.interact_at(chef.position) and not cleaning.interact(chef.position):
			var hint: String = diner.prompt_at(chef.position)
			if hint.begins_with("This plate belongs"):
				Session.notice.emit(hint)
			elif Session.selected_slot == Session.SCANNER_SLOT:
				cleaning.scan(in_kitchen)

func _use_smart_tray_pacing() -> bool:
	return smart_tray_pacing and not Session.always_open_tray_trail


func _should_open_tray_trail() -> bool:
	if not _use_smart_tray_pacing():
		return true
	return (not Session.first_delivery_done or Session.rush_active()
		or Session.carried_plate_count() >= 2 or cleaning.tree != null)


func _open_delivery(ticket: Dictionary, guest: Node) -> void:
	if station or not diner.can_deliver(ticket, guest):
		return
	if ticket.dish == Session.BANANA:
		if Session.lock_delivery(ticket):
			diner.finish_delivery(ticket, guest)
			Session.unlock_delivery()
		return
	if not _should_open_tray_trail():
		if Session.lock_delivery(ticket):
			PIXEL_FX.attach(diner, guest.position + Vector2(0, -18), "glint")
			Audio.cue("handoff")
			diner.finish_delivery(ticket, guest)
			Session.unlock_delivery()
		return
	var puzzle := TRAY_TRAIL.new()
	if not puzzle.setup(ticket, chef.sprite, guest.sprite, diner.can_deliver.bind(ticket, guest), diner.correct == 0):
		puzzle.free()
		return
	if not Session.lock_delivery(ticket):
		puzzle.free()
		return
	puzzle.completed.connect(_complete_delivery.bind(ticket, guest), CONNECT_ONE_SHOT)
	station = puzzle
	_show_station()

func _on_spill_spawned() -> void:
	hud.show_tip_once("diner_spill", "Tap Slot [1] or press [Q] to scan! Clean outer leaf spills before the source")


func _show_station_tip(dish: String) -> void:
	match dish:
		"Burger":
			hud.show_tip_once("station_burger", "Stack smaller layers onto wider ones — leave spare ingredients off your finished tray")
		"Fried Chicken":
			hud.show_tip_once("station_fryer", "Coat & Load baskets in order, then Lift Front when the cursor enters GOLD")
		"Pizza":
			if Session.current_day >= 4 and hud.show_tip_once("pizza_day5_swap", "New Rule: Highlighted topping bins swap positions!"):
				return
			if Session.current_day >= 2 and hud.show_tip_once("pizza_day3_reset", "New Rule: Wrong toppings reset the current dough!"):
				return
			hud.show_tip_once("station_pizza", "Toggle toppings to match the front dough, then Bake while prepping the next")


func _show_station() -> void:
	chef.controls_enabled = false
	if in_kitchen:
		kitchen_lighting.panel_open = true
		if station.has_signal("bake_started"):
			station.connect("bake_started", kitchen_lighting.stoke_oven)
		if station.has_signal("golden_piece_lifted"):
			station.connect("golden_piece_lifted", kitchen_lighting.queue_basket_lift)
	station.closed.connect(_closed)
	if admin_commands:
		admin_commands.station = station
	$Interface.add_child(station)

func _complete_delivery(ticket: Dictionary, guest: Node) -> void:
	var puzzle_bonus := _use_smart_tray_pacing()
	if puzzle_bonus:
		Session.mark_first_delivery_done()
	diner.finish_delivery(ticket, guest, puzzle_bonus)
	station.dismiss()

func _closed() -> void:
	kitchen_lighting.panel_open = false
	Session.unlock_delivery()
	station = null
	if admin_commands:
		admin_commands.station = null
	chef.controls_enabled = Session.running

func _finish_shift() -> void:
	if results_shown:
		return
	results_shown = true
	cleaning.hide()
	Session.running = false
	Audio.stop_music()
	rush_overlay.clear()
	if hud.is_paused():
		hud.close_pause()
	if is_instance_valid(station):
		station.dismiss()
	chef.controls_enabled = false
	hud.show_results(diner, func(): get_tree().reload_current_scene())


# Developer finish shortcut. Scoring and progression use the normal results flow.
func _dev_finish_level() -> void:
	if not (OS.is_debug_build() or OS.has_feature("editor")) or not Session.running or get_tree().paused:
		return
	if not Session.endless_mode:
		Session.score = maxi(Session.score, int(Session.current_level().quotas[0]))
		Session.stats_changed.emit()
	_finish_shift()


func _start_rush() -> void:
	Audio.start_rush(Session.current_day)


func _end_rush() -> void:
	Audio.end_rush(Session.current_day)


func _build_door_urgency(door_pos: Vector2) -> Node2D:
	var root := Node2D.new()
	root.position = door_pos
	root.z_index = -2
	root.visible = false
	var glow := Polygon2D.new()
	glow.polygon = PackedVector2Array([
		Vector2(-38, -18),
		Vector2(38, -18),
		Vector2(48, -44),
		Vector2(-48, -44),
	])
	glow.color = Color(0.902, 0.224, 0.275, 0.35)
	root.add_child(glow)
	var badge := ColorRect.new()
	badge.position = Vector2(-9, -37)
	badge.size = Vector2(18, 16)
	badge.color = Color("#e63946")
	root.add_child(badge)
	var mark := Label.new()
	mark.text = "!"
	mark.position = Vector2(-9, -39)
	mark.size = Vector2(18, 18)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.add_theme_font_size_override("font_size", 13)
	mark.add_theme_color_override("font_color", Color("#fff8eb"))
	root.add_child(mark)
	return root


func _has_critical_order() -> bool:
	for ticket in Session.orders.snapshot():
		var max_patience := maxf(0.001, float(ticket.get("max_patience", Session.patience_seconds)))
		if float(ticket.left) <= max_patience * 0.25:
			return true
	return false


func _update_door_urgency(delta: float) -> void:
	if not is_instance_valid(door_urgency):
		return
	var urgent := in_kitchen and Session.running and _has_critical_order()
	door_urgency.visible = urgent
	if urgent:
		_urgency_pulse_time += delta
		door_urgency.modulate.a = lerpf(0.35, 0.9, 0.5 + 0.5 * sin(_urgency_pulse_time * 6.0))
	else:
		_urgency_pulse_time = 0.0


func _exit_tree() -> void:
	Audio.stop_music()
