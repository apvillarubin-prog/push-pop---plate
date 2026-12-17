extends Node2D

const DINING_ROOM = preload("res://game/world/dining_room_art.gd")
const PANES := [Rect2(40, 13, 166, 109), Rect2(225, 13, 164, 109),
	Rect2(603, 13, 164, 109), Rect2(788, 13, 166, 109)]
const SKY := [Color("#f2ca91"), Color("#99cbd4"), Color("#a8dce3"),
	Color("#84949c"), Color("#b983be"), Color("#283252")]
const FAR := [Color("#bf9290"), Color("#85999b"), Color("#7da1af"),
	Color("#65757d"), Color("#785a80"), Color("#43436e")]
const BUILDINGS := [Color("#b88872"), Color("#b67663"), Color("#729698"),
	Color("#4e636c"), Color("#63445f"), Color("#252a49")]
const STREET := [Color("#826e68"), Color("#a79783"), Color("#81918d"),
	Color("#53646f"), Color("#6b516c"), Color("#1b243a")]
const INK := Color("#292324")
const CREAM := Color("#ffdf9e")
# The small fixtures have the same footprint in the drawing and collision layout.
const DINER_FIXTURES := [
	[[Vector2(52, 260), "shelf"], [Vector2(239, 500), "cart"]],
	[[Vector2(935, 260), "shelf"], [Vector2(219, 492), "planter"]],
	[[Vector2(55, 404), "planter"], [Vector2(950, 255), "cart"]],
	[[Vector2(49, 263), "cart"], [Vector2(288, 494), "shelf"]],
	[[Vector2(242, 503), "shelf"], [Vector2(947, 262), "planter"]],
	[[Vector2(56, 258), "planter"], [Vector2(278, 496), "cart"]],
]
const KITCHEN_FIXTURES := [
	[[Vector2(131, 410), "cart"], [Vector2(758, 390), "shelf"]],
	[[Vector2(139, 365), "shelf"], [Vector2(702, 449), "cart"]],
	[[Vector2(189, 462), "cart"], [Vector2(754, 385), "planter"]],
	[[Vector2(135, 413), "planter"], [Vector2(698, 405), "shelf"]],
	[[Vector2(201, 447), "shelf"], [Vector2(748, 387), "cart"]],
	[[Vector2(138, 398), "cart"], [Vector2(732, 443), "shelf"]],
]
const FIXTURE_SIZE := Vector2(32, 22)
const OVEN_CENTER_X := 529.0
const FRYER_WELLS := [710, 775]
const FAN_BLADES := [
	[Vector2(0, -9), Vector2(4, -8)],
	[Vector2(4, -8), Vector2(7, -5)],
	[Vector2(8, -5), Vector2(9, -1)],
]
const BASKET_LIFT_TIME := 0.55

var day: int
var in_kitchen: bool
var phase := 0.0
var dining_room: Node2D
var next_frame := 0.0
var panel_open := false
var grill_busy := false
var oven_baking := false
var oven_flare := 0.0
var active_well := -1
var pan_motion := 0.0
var basket_lifts := KitchenQueue.new()
var lift_well := -1
var lift_left := 0.0
var appliance_audio: Array[AudioStreamPlayer] = []
var fryer_start: AudioStreamPlayer
var oven_start: AudioStreamPlayer
var active_basket := -1
var active_fryer_ticket := -1


func _ready() -> void:
	if in_kitchen:
		for sound in ["fry", "oven_loop", "fryer_loop"]:
			var player := Audio.station_ambience(self, sound)
			player.volume_db = -26.0
			appliance_audio.append(player)
		fryer_start = AudioStreamPlayer.new()
		fryer_start.stream = preload("res://assets/audio/fry.wav")
		fryer_start.bus = &"Effects"
		fryer_start.volume_db = -15.0
		fryer_start.pitch_scale = 1.12
		add_child(fryer_start)
		oven_start = AudioStreamPlayer.new()
		oven_start.stream = preload("res://assets/audio/effects/oven_door.wav")
		oven_start.bus = &"Effects"
		oven_start.volume_db = 4.0
		add_child(oven_start)
		visibility_changed.connect(_stop_hidden_audio)
	else:
		dining_room = DINING_ROOM.new()
		dining_room.day = day
		dining_room.show_behind_parent = true
		dining_room.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(dining_room)
		var room := get_parent()
		var entrance := room.get_node("OpenDoor") as CanvasItem
		entrance.visibility_changed.connect(func():
			if entrance.is_visible_in_tree():
				dining_room.entrance_opened())


func _stop_hidden_audio() -> void:
	if not is_visible_in_tree():
		_sync_appliance_audio(-1)
		fryer_start.stop()
		oven_start.stop()


func swing_pan() -> void:
	pan_motion = 1.0


func stoke_oven() -> void:
	oven_flare = 0.45
	if is_visible_in_tree() and Session.sound_on:
		oven_start.play()


func queue_basket_lift(piece: int) -> void:
	basket_lifts.enqueue(piece % FRYER_WELLS.size())


func _sync_appliance_audio(active: int) -> void:
	for index in appliance_audio.size():
		var player := appliance_audio[index]
		if index == active and Session.sound_on:
			if not player.playing:
				player.play()
		elif player.playing:
			player.stop()


func _update_appliances(delta: float) -> void:
	var ticket := Session.next_to_cook()
	var dish: String = ticket.dish if ticket.get("status") == "Cooking" else ""
	grill_busy = dish == CookingJob.BURGER
	oven_baking = dish == CookingJob.PIZZA and ticket.job.oven_left > 0.0
	active_well = -1
	var basket := -1
	if dish == CookingJob.CHICKEN and not ticket.job.baskets.is_empty():
		var front: Dictionary = ticket.job.baskets.front()
		if front.since >= 0.0:
			active_well = int(front.piece) % FRYER_WELLS.size()
			basket = int(front.number)
	if basket >= 0 and (basket != active_basket or int(ticket.id) != active_fryer_ticket):
		active_fryer_ticket = int(ticket.id)
		if Session.sound_on:
			fryer_start.play()
	active_basket = basket
	var sound := -1
	if grill_busy:
		sound = 0
	elif oven_baking:
		sound = 1
	elif active_well >= 0:
		sound = 2
	appliance_audio[1].volume_db = lerpf(5.0, 12.0, oven_flare / 0.45)
	appliance_audio[2].volume_db = -18.0
	_sync_appliance_audio(sound)
	oven_flare = maxf(0.0, oven_flare - delta)
	pan_motion = maxf(0.0, pan_motion - delta)
	# Play each lift once when the appliance is visible again.
	if not panel_open:
		lift_left = maxf(0.0, lift_left - delta)
		if lift_left <= 0.0 and not basket_lifts.is_empty():
			lift_well = basket_lifts.dequeue()
			lift_left = BASKET_LIFT_TIME


func install_fixtures(solids: StaticBody2D) -> void:
	for fixture in _fixtures():
		var shape := RectangleShape2D.new()
		shape.size = FIXTURE_SIZE
		var collider := CollisionShape2D.new()
		collider.shape = shape
		collider.position = fixture[0]
		solids.add_child(collider)


func _fixtures() -> Array:
	return KITCHEN_FIXTURES[day] if in_kitchen else DINER_FIXTURES[day]


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not Session.running:
		_sync_appliance_audio(-1)
		if fryer_start and fryer_start.playing:
			fryer_start.stop()
		if oven_start and oven_start.playing:
			oven_start.stop()
		return
	if in_kitchen:
		_update_appliances(delta)
	phase += delta
	if phase >= next_frame:
		next_frame = phase + 0.05
		queue_redraw()
		if dining_room:
			dining_room.phase = phase
			dining_room.queue_redraw()


func _draw() -> void:
	if in_kitchen:
		_draw_kitchen()
		_kitchen_worktops()
		_grill_heat(grill_busy)
		_oven_fire(oven_baking)
		_fryer_oil()
		_hanging_pan(Vector2(211, 24))
	else:
		_draw_windows()
		_window_air()
		if day == 5 and dining_room != null:
			dining_room.draw_neon_pepper(self)
		if day == 0:
			_booth_finishes()
		_diner_ambience()
		_wall_decor()
		_floor_planter(Vector2(414, 218), Color("#ef947e"))
		_floor_planter(Vector2(776, 218), Color("#ffc36b"))
		for x in [228, 495, 762]:
			_chandelier(Vector2(x, 0))
	for fixture in _fixtures():
		_draw_fixture(fixture[0], fixture[1])


func _window_air() -> void:
	if day <= 2:
		for window in [Vector2(199, 121), Vector2(744, 121)]:
			draw_colored_polygon(PackedVector2Array([window + Vector2(-23, 0), window + Vector2(14, 0),
				window + Vector2(45, 56), window + Vector2(12, 56)]), Color(1.0, 0.87, 0.64, 0.065))
			for i in 4:
				var t := fposmod(phase * (0.14 + i * 0.025) + i * 0.24, 1.0)
				var p: Vector2 = window + Vector2(roundf(t * 35 + i * 4) - 20, 6 + i * 11 + roundf(t * 9))
				draw_rect(Rect2(p, Vector2(2, 2)), Color(1.0, 0.91, 0.65, sin(t * PI) * 0.42))
	elif day == 5:
		var sweep := fposmod(phase + 1.7, 9.5)
		if sweep < 2.4:
			for pane in [PANES[2], PANES[3]]:
				var left := maxf(0.0, sweep * 96.0 - 52)
				var right := minf(pane.size.x - 2, left + 43)
				if right > left:
					var light := Color(1.0, 0.85, 0.58, 0.22 * sin(sweep * PI / 2.4))
					draw_rect(Rect2(pane.position + Vector2(left, 96), Vector2(right - left, 6)), light)
					draw_rect(Rect2(pane.position + Vector2(left, 94), Vector2((right - left) * 0.20, 2)), light.lightened(0.25))


func _booth_finishes() -> void:
	var tabletops := [Vector2(96, 195), Vector2(290, 195), Vector2(689, 195), Vector2(889, 195),
		Vector2(95, 342), Vector2(889, 342), Vector2(95, 488)]
	for p in tabletops:
		draw_rect(Rect2(p + Vector2(-21, 22), Vector2(42, 5)), Color(0.13, 0.08, 0.08, 0.17))
		draw_rect(Rect2(p + Vector2(-26, 1), Vector2(52, 2)), Color("#a87952"))
		for side in [-1, 1]:
			for stitch in 5:
				draw_rect(Rect2(p + Vector2(side * 40 - 8 + stitch * 4, 8), Vector2(2, 1)), Color("#df8768"))
	for p in [Vector2(890, 158), Vector2(94, 304)]:
		draw_rect(Rect2(p - Vector2(7, 2), Vector2(14, 9)), INK)
		draw_rect(Rect2(p - Vector2(5, 1), Vector2(10, 6)), Color("#9d9387"))
		draw_rect(Rect2(p - Vector2(3, 0), Vector2(6, 2)), Color("#fff4db"))
	draw_rect(Rect2(608, 383, 13, 7), Color("#b98a64"))
	draw_rect(Rect2(608, 382, 12, 6), Color("#fff0ca"))
	draw_rect(Rect2(610, 384, 7, 1), Color("#997d6c"))
	draw_rect(Rect2(610, 386, 5, 1), Color("#997d6c"))


func _grill_heat(active: bool) -> void:
	for i in 11:
		var shimmer := 0.5 + 0.5 * sin(phase * 2.7 + i * 0.8)
		var color := Color(1.0, 0.32 + shimmer * 0.24, 0.10, (0.30 if active else 0.11) + shimmer * 0.17)
		draw_rect(Rect2(236 + i * 13, 115, 8, 3), color)
	for i in (3 if active else 1):
		var cycle := fposmod(phase * (0.39 + i * 0.055) + i * 0.34, 1.0)
		if cycle > 0.77:
			continue
		var age := cycle / 0.77
		var origin := Vector2(264 + i * 43, 102 - (i % 2) * 8)
		for fragment in 4:
			var rise := age - fragment * 0.12
			if rise < 0.0 or rise > 0.95:
				continue
			var bend := sin(rise * 8.0 + i) * rise * 8.0
			var p := origin + Vector2(roundf(bend), -roundf(rise * 41.0))
			var alpha := sin(rise * PI) * (0.67 if active else 0.32)
			var length := 4.0 if rise < 0.64 else 2.0
			draw_rect(Rect2(p, Vector2(2, length)), Color(0.85, 0.80, 0.73, alpha))
			draw_rect(Rect2(p + Vector2(-1, -1), Vector2(2, 2)), Color(0.90, 0.84, 0.76, alpha * 0.6))
	var spark := fposmod(phase + 0.6, 3.1)
	if active and spark < 0.22:
		var p := Vector2(311 + roundf(spark * 29.0), 108 - roundf(spark * 66.0))
		draw_rect(Rect2(p, Vector2(2, 2)), Color(CREAM, 1.0 - spark / 0.22))


func _oven_fire(active: bool) -> void:
	var base := Vector2(OVEN_CENTER_X - 29.0, 111)
	var flare := oven_flare / 0.45
	var coal_wave := pow(maxf(0.0, sin(phase * 2.4)), 7.0)
	var lip_glow := 0.16 + 0.10 * sin(phase * 5.6) + 0.10 * float(active) + flare * 0.30
	draw_rect(Rect2(OVEN_CENTER_X - 31.0, 115, 62, 3), Color(1.0, 0.55, 0.25, lip_glow))
	draw_rect(Rect2(OVEN_CENTER_X - 35.0, 118, 70, 2), Color(1.0, 0.49, 0.18, lip_glow * 0.46))
	draw_rect(Rect2(base, Vector2(59, 4)), Color("#ad4934").lightened(coal_wave * 0.20 + flare * 0.23))
	for i in 8:
		var wave := 0.5 + 0.5 * sin(phase * (6.7 + i * 0.31) + i * 1.42)
		var height := roundf(4.0 + wave * 8.0 + (3.0 if active else 0.0) + 5.0 * flare)
		var foot := base + Vector2(2 + i * 7, 1)
		var lean := roundf(sin(phase * 4.2 + i) * 2.0)
		draw_rect(Rect2(foot - Vector2(2, height * 0.55), Vector2(7, height * 0.55)), Color("#dc5832"))
		draw_rect(Rect2(foot + Vector2(lean, -height), Vector2(3, height)), Color("#fa8b44"))
		draw_rect(Rect2(foot - Vector2(1, 4), Vector2(4, 4)), Color("#ffd16a").lightened(flare * 0.20))
		var rise := fposmod(phase * (1.11 + i * 0.07) + i * 0.26, 1.0)
		var ember := foot + Vector2(roundf(sin(rise * 5.0 + i) * 2.0), -roundf(4.0 + rise * 19.0))
		draw_rect(Rect2(ember, Vector2(2, 2)), Color(CREAM, sin(rise * PI) * 0.60))


func _fryer_oil() -> void:
	for well in FRYER_WELLS.size():
		var left: int = FRYER_WELLS[well]
		draw_rect(Rect2(left, 81, 31, 29), Color("#815031"))
		draw_rect(Rect2(left + 1, 83, 29, 25), Color("#b47c3f"))
		draw_rect(Rect2(left + 3, 85, 22, 2), Color("#d29a54"))
		var busy := well == active_well
		for i in (15 if busy else 6):
			var cluster := i / 3
			var age := fposmod(phase * (1.12 + cluster * 0.13) + i * 0.14 + well * 0.37, 1.0)
			if age > 0.82:
				continue
			var size := 1 + int(age * 5.0)
			var p := Vector2(left + 4 + (cluster * 9 + i % 3 * 3) % 21, 89 + (cluster * 5 + i % 3 * 2) % 13)
			var sheen := Color(1.0, 0.89, 0.62, sin(age * PI) * (0.97 if busy else 0.64))
			draw_rect(Rect2(p, Vector2(size, size)), sheen, false)
		if well == lift_well and lift_left > 0.0 and not panel_open:
			_draw_lifted_basket(left)


func _draw_lifted_basket(left: int) -> void:
	var age := 1.0 - lift_left / BASKET_LIFT_TIME
	var rise := roundf(sin(age * PI) * 12.0)
	var basket := Vector2(left + 3, 94 - rise)
	draw_rect(Rect2(basket, Vector2(25, 12)), Color("#4b494a"))
	draw_rect(Rect2(basket + Vector2(1, 1), Vector2(23, 1)), Color("#c0b7a1"))
	for slot in 6:
		draw_rect(Rect2(basket + Vector2(2 + slot * 4, 3), Vector2(1, 7)), Color("#92928a"))
	draw_rect(Rect2(basket + Vector2(11, 10), Vector2(3, 7)), INK)
	for i in 2:
		var fall := clampf((age - 0.21 - i * 0.13) * 2.35, 0.0, 1.0)
		if fall > 0.0 and fall < 1.0:
			var p := Vector2(left + 8 + i * 13, lerpf(97.0, 108.0, fall * fall))
			draw_rect(Rect2(p.round(), Vector2(2, 3)), Color("#f5cb75"))


func _hanging_pan(anchor: Vector2) -> void:
	var sway := roundf(sin((1.0 - pan_motion) * TAU * 2.1) * pan_motion * 3.0)
	var bowl := anchor + Vector2(sway, 24)
	draw_rect(Rect2(anchor - Vector2(5, 5), Vector2(10, 5)), Color("#704c3b"))
	draw_line(anchor, bowl, INK, 4)
	draw_line(anchor, bowl, Color("#b69673"), 2)
	draw_circle(bowl, 10, INK)
	draw_circle(bowl - Vector2(0, 1), 8, Color("#c27f58"))
	draw_rect(Rect2(bowl - Vector2(5, 5), Vector2(8, 2)), Color("#eeaa7a"))



func _draw_fixture(origin: Vector2, kind: String) -> void:
	var top := origin - FIXTURE_SIZE / 2.0
	draw_rect(Rect2(top + Vector2(2, 5), FIXTURE_SIZE), Color(0.14, 0.09, 0.09, 0.42))
	draw_rect(Rect2(top, FIXTURE_SIZE), INK)
	draw_rect(Rect2(top + Vector2(2, 2), FIXTURE_SIZE - Vector2(4, 5)), Color("#5b8271"))
	draw_rect(Rect2(top + Vector2(2, 2), Vector2(28, 9)), Color("#e2b385"))
	if kind == "planter":
		_flower_pot(origin - Vector2(0, 6), Color("#f0aa88"))
	elif kind == "shelf":
		for i in 3:
			draw_rect(Rect2(top + Vector2(5 + i * 8, 4 - i % 2 * 2), Vector2(5, 5)), CREAM)
		draw_rect(Rect2(top + Vector2(5, 15), Vector2(22, 2)), Color("#a4bc93"))
	else:
		draw_rect(Rect2(top + Vector2(5, 3), Vector2(12, 5)), Color("#ae634b"))
		draw_rect(Rect2(top + Vector2(19, 3), Vector2(7, 6)), CREAM)
		for x in [4, 25]:
			draw_rect(Rect2(top + Vector2(x, 20), Vector2(4, 4)), INK)


func _draw_windows() -> void:
	for pane_index in PANES.size():
		var pane: Rect2 = PANES[pane_index]
		var o := pane.position
		draw_rect(pane, SKY[day])
		if day == 0 or day == 4:
			var sun := o + Vector2(126, 37 if day == 0 else 54)
			draw_rect(Rect2(sun - Vector2(9, 4), Vector2(18, 8)), CREAM)
			draw_rect(Rect2(sun - Vector2(5, 8), Vector2(10, 16)), CREAM)
		else:
			for i in 3:
				var drift := 0.0 if day == 5 else roundf(sin(phase * 0.37 + i) * 6.0)
				var fleck := o + Vector2(16 + i * 55 + drift, 25 + (i * 7 + pane_index * 9) % 20)
				draw_rect(Rect2(fleck, Vector2(2, 2) if day == 5 else Vector2(24, 3)),
					Color(Color("#d3c8da"), 0.55 + 0.38 * sin(phase * 1.8 + i + pane_index)) if day == 5
					else Color(SKY[day].lightened(0.27), 0.76))
		for block in 4:
			var x := block * 40 + 3
			var rise := 18 + (block * 13 + pane_index * 7 + day * 11) % (48 if day == 5 else 35)
			draw_rect(Rect2(o + Vector2(x, 77 - rise), Vector2(25, rise)), FAR[day])
		for block in 3:
			var x := 9 + block * 52
			var height := 27 + (block * 11 + pane_index * 8 + day * 5) % 22
			var building := o + Vector2(x, 87 - height)
			draw_rect(Rect2(building, Vector2(43, height)), BUILDINGS[day])
			draw_rect(Rect2(building - Vector2(2, 3), Vector2(46, 4)), BUILDINGS[day].darkened(0.16))
			for column in 3:
				var light := Color("#edd29a") if day in [0, 2, 5] else Color("#c3abb1")
				draw_rect(Rect2(building + Vector2(6 + column * 12, 9), Vector2(5, 7)), light)
			if day == 1:
				for stripe in 7:
					var lift := roundf(maxf(0.0, sin(phase * 1.8 + pane_index)) * 3.0) if stripe == 6 else 0.0
					draw_rect(Rect2(building + Vector2(stripe * 6, height - 15 - lift), Vector2(6, 9)),
						Color("#bd5548") if stripe % 2 == 0 else Color("#ffe0b2"))
		draw_rect(Rect2(o + Vector2(0, 86), Vector2(pane.size.x, 4)), STREET[day].lightened(0.23))
		draw_rect(Rect2(o + Vector2(0, 90), Vector2(pane.size.x, 19)), STREET[day])
		for dash in 4:
			draw_rect(Rect2(o + Vector2(7 + dash * 41, 102), Vector2(13, 2)),
				Color(STREET[day].lightened(0.38), 0.72))
		_street_traffic(pane)
		if day == 3:
			_rain(pane, pane_index)
		if day == 4:
			_passersby(pane, pane_index)
		draw_rect(Rect2(o, Vector2(pane.size.x, 2)), Color("#37313b"))
		draw_rect(Rect2(o + Vector2(0, 107), Vector2(pane.size.x, 2)), Color("#37313b"))


func _street_traffic(pane: Rect2) -> void:
	for lane in 2:
		var travel := fposmod(phase * (65.0 + lane * 15.0) + lane * 513.0, 1420.0)
		var x := roundf(travel - 120.0 if lane == 0 else 1110.0 - travel)
		var y := pane.position.y + 90 + 6 * lane
		var vehicle := Color("#bd7261") if lane == 0 else Color("#84b9b3")
		_window_rect(pane, Rect2(x + 5, y - 6, 25, 7), vehicle.darkened(0.22))
		_window_rect(pane, Rect2(x + 9, y - 4, 16, 3), Color(SKY[day].lightened(0.28), 0.9))
		_window_rect(pane, Rect2(x, y, 37, 5), vehicle)
		_window_rect(pane, Rect2(x + 5, y + 4, 6, 3), INK)
		_window_rect(pane, Rect2(x + 26, y + 4, 6, 3), INK)
		_window_rect(pane, Rect2(x + (32 if lane == 0 else 0), y + 1, 5, 2), CREAM)
		if day >= 3:
			_window_rect(pane, Rect2(x + (37 if lane == 0 else -14), y + 1, 14, 2), Color(CREAM, 0.36))


func _window_rect(pane: Rect2, detail: Rect2, color: Color) -> void:
	var clipped := pane.intersection(detail)
	if clipped.has_area():
		draw_rect(clipped, color)


func _diner_ambience() -> void:
	for i in 16:
		var rise := fposmod(phase * (0.10 + (i % 4) * 0.013) + i * 0.23, 1.0)
		var x := 54.0 + fposmod(i * 151.0, 890.0) + sin(rise * TAU + i) * 9.0
		var y := 250.0 + (i * 43) % 183 - rise * 50.0
		draw_rect(Rect2(Vector2(x, y).round(), Vector2(2, 2)), Color(CREAM, sin(rise * PI) * 0.34))

	for origin: Vector2 in [Vector2(678, 162), Vector2(869, 313)]:
		draw_rect(Rect2(origin + Vector2(-6, 1), Vector2(13, 4)), Color(0.18, 0.12, 0.10, 0.32))
		draw_rect(Rect2(origin + Vector2(3, -5), Vector2(5, 5)), INK)
		draw_rect(Rect2(origin + Vector2(4, -4), Vector2(2, 2)), CREAM)
		draw_rect(Rect2(origin - Vector2(4, 6), Vector2(8, 8)), Color("#fff0ca"))
		draw_rect(Rect2(origin - Vector2(3, 5), Vector2(6, 2)), Color("#895739"))
		for i in 3:
			var rise := fposmod(phase * 0.55 + i / 3.0 + origin.x * 0.01, 1.0)
			var puff := origin + Vector2(roundf(sin(rise * 6.0 + i) * 3.0), -7 - roundf(rise * 18.0))
			draw_rect(Rect2(puff, Vector2(2 + int(rise * 3), 3)), Color(CREAM, sin(rise * PI) * 0.48))

	var pulse := 0.5 + 0.5 * sin(phase * 3.0)
	draw_rect(Rect2(581, 373, 8, 3), Color("#2b4438"))
	draw_rect(Rect2(582, 373, 6, 2), Color(0.65, 0.97, 0.58, 0.45 + pulse * 0.5))


func _rain(pane: Rect2, index: int) -> void:
	for i in 14:
		var x := 4 + (i * 23 + index * 17) % 155
		var y := 3 + fposmod(i * 19 + phase * (21 + i % 5), 77)
		draw_line(pane.position + Vector2(x, y), pane.position + Vector2(x - 3, y + 9),
			Color(0.87, 0.91, 1.0, 0.34), 1.0)
	for i in 5:
		var x := 10 + i * 30
		draw_rect(Rect2(pane.position + Vector2(x, 93 + i % 3 * 4), Vector2(16 - i % 2 * 4, 2)),
			Color(1.0, 0.77, 0.43, 0.29))


func _passersby(pane: Rect2, index: int) -> void:
	for i in 2:
		var x := fposmod(phase * (6 + i) + i * 71 + index * 22, 152.0)
		var person := pane.position + Vector2(x, 72 + i * 4)
		var mist := Color("#534158")
		draw_rect(Rect2(person + Vector2(3, 0), Vector2(6, 6)), mist)
		draw_rect(Rect2(person + Vector2(1, 6), Vector2(10, 10)), mist)
		draw_rect(Rect2(person + Vector2(2, 15), Vector2(3, 5)), mist)
		draw_rect(Rect2(person + Vector2(7, 15), Vector2(3, 5)), mist)


func _floor_planter(origin: Vector2, petals: Color) -> void:
	draw_rect(Rect2(origin + Vector2(-13, 16), Vector2(29, 6)), Color(0.14, 0.11, 0.12, 0.4))
	draw_rect(Rect2(origin + Vector2(-10, 9), Vector2(20, 10)), INK)
	draw_rect(Rect2(origin + Vector2(-7, 9), Vector2(14, 8)), Color("#8a6652"))
	_flower_pot(origin, petals)


func _chandelier(anchor: Vector2) -> void:
	var beat := phase * 1.22 + anchor.x * 0.017
	var hub := anchor + Vector2(roundf(sin(beat) * 4.0), 23)
	var gold := Color("#d3a362")
	var gilt := Color("#ffe3a2")
	draw_rect(Rect2(anchor + Vector2(-10, 0), Vector2(20, 4)), INK)
	draw_rect(Rect2(anchor + Vector2(-8, 1), Vector2(16, 2)), gold)
	draw_line(anchor + Vector2(0, 4), hub, INK, 4)
	draw_line(anchor + Vector2(0, 4), hub, gold, 2)
	for side in [-1, 1]:
		for tier in 2:
			var reach := 52.0 - tier * 19.0
			var curve := PackedVector2Array([hub + Vector2(0, tier * 5),
				hub + Vector2(side * reach * 0.37, 9 + tier * 3),
				hub + Vector2(side * reach * 0.76, 7 + tier * 3),
				hub + Vector2(side * reach, tier * 5)])
			draw_polyline(curve, INK, 5)
			draw_polyline(curve, gold, 3)
			draw_polyline(curve, gilt, 1)
		var tip := hub + Vector2(side * 52.0, -2)
		draw_rect(Rect2(tip - Vector2(4, 2), Vector2(8, 4)), gold)
		draw_rect(Rect2(tip - Vector2(2, -7), Vector2(4, 5)), Color("#fff2c1"))
		draw_rect(Rect2(tip - Vector2(1, -10), Vector2(2, 4)), Color("#fff7dd"))
	draw_rect(Rect2(hub - Vector2(7, 4), Vector2(14, 15)), INK)
	draw_rect(Rect2(hub - Vector2(5, 3), Vector2(10, 12)), gold)
	draw_rect(Rect2(hub - Vector2(2, 2), Vector2(4, 9)), gilt)
	for i in 7:
		var distance := absf(i - 3.0)
		var start := hub + Vector2((i - 3) * 13.0, 9 - distance * 1.4)
		var drop := start + Vector2(roundf(sin(beat + i * 0.42) * 2.0), 12 - distance * 1.7)
		draw_line(start, drop, gold, 1)
		draw_colored_polygon(PackedVector2Array([drop - Vector2(0, 3), drop + Vector2(3, 0),
			drop + Vector2(0, 5), drop - Vector2(3, 0)]), Color("#a9d2d5"))
		draw_rect(Rect2(drop - Vector2(1, 2), Vector2(2, 4)), Color("#fff7dd"))
	for i in 8:
		var age := fposmod(phase * (0.24 + (i % 3) * 0.05) + i * 0.19 + anchor.x * 0.013, 1.0)
		var p := hub + Vector2(-43 + i * 12 + roundf(sin(age * TAU + i) * 8.0), 6 + roundf(age * 35.0))
		var spark := Color(gilt, sin(age * PI) * 0.75)
		draw_rect(Rect2(p, Vector2(2, 2)), spark)
		if i % 3 == 0:
			draw_rect(Rect2(p - Vector2(2, 0), Vector2(6, 1)), spark)
			draw_rect(Rect2(p - Vector2(0, 2), Vector2(1, 6)), spark)



func _flower_pot(origin: Vector2, petals: Color) -> void:
	var breeze := phase * 1.6 + origin.x * 0.02
	for i in 3:
		var foot := origin + Vector2(i * 5 - 5, -3)
		var sway := sin(breeze + i * 0.65) * 3.0
		var bloom := foot + Vector2(roundf(sway) + (i - 1) * 4.0, -18 + abs(i - 1) * 4)
		draw_line(foot, bloom, Color("#44785c"), 2)
		var leaf := foot.lerp(bloom, 0.44).round()
		draw_rect(Rect2(leaf + Vector2(-5, -2), Vector2(6, 3)), Color("#8bb368"))
		draw_rect(Rect2(leaf + Vector2(1, -5), Vector2(5, 3)), Color("#6e9d67"))
		draw_rect(Rect2(bloom + Vector2(-4, -2), Vector2(9, 5)), petals)
		draw_rect(Rect2(bloom + Vector2(-2, -4), Vector2(5, 9)), petals)
		draw_rect(Rect2(bloom - Vector2.ONE, Vector2(3, 3)), CREAM)
	draw_rect(Rect2(origin + Vector2(-12, -4), Vector2(24, 5)), INK)
	draw_colored_polygon(PackedVector2Array([origin + Vector2(-10, 0), origin + Vector2(10, 0),
		origin + Vector2(7, 11), origin + Vector2(-7, 11)]), Color("#aa5946"))
	draw_rect(Rect2(origin + Vector2(-10, -3), Vector2(20, 4)), Color("#e59b71"))
	var drift := fposmod(phase * 0.19 + origin.x * 0.01, 1.0)
	var petal := origin + Vector2(roundf(drift * 17.0 + sin(drift * TAU) * 3.0), -25 + roundf(drift * 28.0))
	draw_rect(Rect2(petal, Vector2(2, 3)), Color(petals, sin(drift * PI) * 0.78))


func _wall_decor() -> void:
	var clock := Vector2(414, 67)
	draw_circle(clock, 15, INK)
	draw_circle(clock, 12, Color("#f8ddb4"))
	for tick in 4:
		var mark := clock + (Vector2.UP.rotated(tick * PI / 2.0) * 9.0).round()
		draw_rect(Rect2(mark - Vector2.ONE, Vector2(2, 2)), Color("#926e55"))
	draw_line(clock, clock + Vector2(-4, 4), INK, 2)
	var hand := Vector2.UP.rotated(floorf(phase) * TAU / 60.0)
	draw_line(clock, clock + (hand * 9.0).round(), Color("#c1584c"), 1)
	draw_rect(Rect2(clock - Vector2.ONE, Vector2(3, 3)), INK)

	var pin := Vector2(565, 56)
	draw_set_transform(pin, sin(phase * 1.35) * 0.035)
	draw_rect(Rect2(-15, 3, 34, 50), Color(0.16, 0.12, 0.11, 0.30))
	draw_rect(Rect2(-17, 0, 34, 49), INK)
	draw_rect(Rect2(-15, 2, 30, 45), Color("#ffe1a8"))
	draw_rect(Rect2(-12, 6, 24, 31), Color("#ad554a"))
	draw_rect(Rect2(-7, 14, 14, 2), Color("#efb465"))
	draw_rect(Rect2(-10, 16, 20, 6), Color("#efb465"))
	draw_rect(Rect2(-10, 22, 20, 2), Color("#a1ba70"))
	draw_rect(Rect2(-9, 24, 18, 4), Color("#754538"))
	draw_rect(Rect2(-10, 28, 20, 4), Color("#efb465"))
	draw_rect(Rect2(-8, 41, 16, 2), Color("#ad554a"))
	draw_rect(Rect2(-1, 0, 3, 3), CREAM)
	draw_set_transform(Vector2.ZERO)


func _lamp(o: Vector2, width: float) -> void:
	draw_colored_polygon(PackedVector2Array([o + Vector2(-9, 0), o + Vector2(9, 0),
		o + Vector2(width, 38), o + Vector2(-width, 38)]), Color(1.0, 0.7, 0.36, 0.17))
	draw_rect(Rect2(o - Vector2(1, 10), Vector2(2, 8)), INK)
	draw_rect(Rect2(o - Vector2(10, 4), Vector2(20, 5)), INK)
	draw_rect(Rect2(o - Vector2(7, 1), Vector2(14, 2)), CREAM)


func _draw_kitchen() -> void:
	match day:
		0:
			draw_colored_polygon(PackedVector2Array([Vector2(610, 242), Vector2(667, 242),
				Vector2(737, 284), Vector2(665, 284)]), Color(1.0, 0.85, 0.58, 0.31))
			draw_line(Vector2(617, 246), Vector2(673, 280), Color(1.0, 0.94, 0.75, 0.54), 2)
		1:
			_peels(Vector2(567, 196))
		2:
			_fry_cartons(Vector2(817, 163))
		3:
			_lamp(Vector2(748, 151), 57)
			_steam(Vector2(756, 156))
		4:
			_plate_stacks(Vector2(675, 271))
		5:
			for x in [308, 525, 752]:
				_lamp(Vector2(x, 151), 56)
			_steam(Vector2(OVEN_CENTER_X - 12.0, 154))


func _kitchen_worktops() -> void:
	# Flat mats and counter props stay on the room-art layer.
	for rect: Rect2 in [Rect2(263, 208, 90, 19), Rect2(483, 208, 83, 19),
			Rect2(714, 208, 79, 19), Rect2(609, 361, 197, 23)]:
		draw_rect(rect, Color("#393238"))
		draw_rect(rect.grow(-2), Color("#66494a"))
		for rib in int((rect.size.x - 9) / 5):
			draw_rect(Rect2(rect.position + Vector2(5 + rib * 5, 5), Vector2(2, rect.size.y - 10)), Color("#815956"))

	_vent_fan(Vector2(139, 98))
	_mixing_station(Vector2(634, 260))
	_wash_basin(Vector2(864, 105))
	_prep_board(Vector2(749, 258))
	for i in 4:
		var point := Vector2(801 + i * 10, 445 + (i % 2) * 2)
		draw_rect(Rect2(point - Vector2(1, 5), Vector2(8, 12)), Color("#493b3a"))
		draw_rect(Rect2(point, Vector2(6, 6)), Color("#bf6058") if i % 2 == 0 else Color("#79a486"))
		draw_rect(Rect2(point + Vector2(2, -5), Vector2(2, 4)), CREAM)
	_steam(Vector2(844, 444))


func _vent_fan(center: Vector2) -> void:
	draw_rect(Rect2(center - Vector2(17, 15), Vector2(34, 30)), INK)
	draw_rect(Rect2(center - Vector2(15, 13), Vector2(30, 26)), Color("#777979"))
	draw_circle(center, 11, Color("#43494d"))
	var pose: Array = FAN_BLADES[int(phase * 11.0) % FAN_BLADES.size()]
	for blade in 4:
		var quarter_turn := blade * PI / 2.0
		var leading: Vector2 = pose[0]
		var trailing: Vector2 = pose[1]
		draw_colored_polygon(PackedVector2Array([center, center + leading.rotated(quarter_turn).round(),
			center + trailing.rotated(quarter_turn).round(),
			center + (trailing * 0.47).rotated(quarter_turn).round()]), Color("#afa9a2"))
	draw_rect(Rect2(center - Vector2(2, 2), Vector2(4, 4)), INK)
	draw_rect(Rect2(center + Vector2(-13, 11), Vector2(3, 2)), Color("#a0d38a"))


func _mixing_station(center: Vector2) -> void:
	draw_rect(Rect2(center + Vector2(-20, 9), Vector2(42, 5)), Color(0.23, 0.16, 0.17, 0.32))
	draw_rect(Rect2(center + Vector2(-19, -14), Vector2(7, 25)), Color("#3f434b"))
	draw_rect(Rect2(center + Vector2(-17, -12), Vector2(4, 23)), Color("#aeb1a8"))
	draw_rect(Rect2(center + Vector2(-17, -17), Vector2(25, 8)), Color("#475e58"))
	draw_rect(Rect2(center + Vector2(-15, -16), Vector2(19, 3)), Color("#8daa89"))
	draw_rect(Rect2(center + Vector2(-9, 0), Vector2(25, 11)), Color("#616974"))
	draw_rect(Rect2(center + Vector2(-11, -1), Vector2(29, 5)), Color("#b8bec1"))
	draw_rect(Rect2(center + Vector2(-7, 0), Vector2(21, 3)), Color("#e3c795"))
	var whisk := roundf(sin(phase * 11.0) * 2.0)
	draw_line(center + Vector2(4, -10), center + Vector2(4 + whisk, 2), INK, 2)
	for i in 3:
		var t := fposmod(phase * 0.85 + i * 0.33, 1.0)
		var puff := center + Vector2(roundf((i - 1) * 6 + t * 9.0), -roundf(t * 8.0))
		draw_rect(Rect2(puff, Vector2(2, 2)), Color(CREAM, sin(t * PI) * 0.82))


func _wash_basin(origin: Vector2) -> void:
	draw_rect(Rect2(origin - Vector2(21, 9), Vector2(44, 24)), Color("#7a787b"))
	draw_rect(Rect2(origin - Vector2(18, 6), Vector2(38, 18)), Color("#46575c"))
	draw_rect(Rect2(origin - Vector2(15, 1), Vector2(32, 10)), Color("#648c90"))
	draw_rect(Rect2(origin + Vector2(-2, -13), Vector2(5, 10)), Color("#a3a8a7"))
	draw_rect(Rect2(origin + Vector2(1, -13), Vector2(8, 3)), Color("#d1cdba"))
	for i in 4:
		var fall := fposmod(phase * 2.0 + i * 0.25, 1.0)
		var drop := origin + Vector2(7, -8 + roundf(fall * 15.0))
		draw_rect(Rect2(drop, Vector2(2, 3)), Color(0.72, 0.92, 0.93, 0.58))
	var width := roundf(fposmod(phase * 17.0, 13.0))
	draw_rect(Rect2(origin + Vector2(7 - width / 2.0, 7), Vector2(width, 1)),
		Color(0.71, 0.92, 0.93, 0.76 * (1.0 - width / 14.0)))


func _prep_board(origin: Vector2) -> void:
	for i in 5:
		var x := (i * 7) % 24
		var y := ((i * 5) % 12) - 3
		draw_rect(Rect2(origin + Vector2(x - 17, y), Vector2(4, 3)), Color("#af5650") if i % 2 == 0 else Color("#749358"))
	var blade := origin + Vector2(-2, -6)
	draw_rect(Rect2(blade, Vector2(21, 4)), Color("#dcd8c4"))
	draw_rect(Rect2(blade + Vector2(0, 3), Vector2(17, 1)), Color("#858589"))
	draw_rect(Rect2(blade + Vector2(16, 0), Vector2(10, 4)), INK)
	var glint := fposmod(phase * 0.42, 1.0)
	if glint < 0.38:
		draw_rect(Rect2(blade + Vector2(roundf(glint * 37.0), 1), Vector2(3, 1)), Color("#fff8ec"))


func _peels(o: Vector2) -> void:
	for i in 2:
		var p := o + Vector2(i * 15, -i * 9)
		draw_rect(Rect2(p - Vector2(7, 19), Vector2(14, 15)), INK)
		draw_rect(Rect2(p - Vector2(6, 18), Vector2(12, 13)), Color("#bf9166"))
		draw_rect(Rect2(p - Vector2(2, 4), Vector2(4, 25)), Color("#855d46"))
		for dust in 4:
			draw_rect(Rect2(p + Vector2(-5 + dust * 3, -16 + (dust * 4) % 8), Vector2(2, 1)), CREAM)


func _fry_cartons(o: Vector2) -> void:
	for i in 4:
		var p := o + Vector2(i * 8, -i * 3)
		draw_colored_polygon(PackedVector2Array([p, p + Vector2(14, 0),
			p + Vector2(11, 16), p + Vector2(3, 16)]), INK)
		draw_colored_polygon(PackedVector2Array([p + Vector2(2, 2), p + Vector2(12, 2),
			p + Vector2(10, 14), p + Vector2(4, 14)]), Color("#e6c38e"))
		draw_rect(Rect2(p + Vector2(4, 6), Vector2(6, 3)), Color("#c65d47"))


func _plate_stacks(o: Vector2) -> void:
	for column in 2:
		for plate in 3 + column:
			var p := o + Vector2(column * 30, -plate * 3)
			draw_rect(Rect2(p - Vector2(12, 3), Vector2(24, 6)), INK)
			draw_rect(Rect2(p - Vector2(10, 2), Vector2(20, 4)), Color("#e0d9c9"))
			draw_rect(Rect2(p - Vector2(7, 2), Vector2(14, 2)), Color("#fff3df"))


func _steam(o: Vector2) -> void:
	for i in 4:
		var age := fposmod(phase * 0.72 + i * 0.24, 1.0)
		var p := o + Vector2(i * 8 + roundf(sin(age * 5.0 + i) * 4.0), -roundf(age * 26.0))
		draw_rect(Rect2(p, Vector2(4, 5)), Color(1.0, 0.9, 0.69, sin(age * PI) * 0.28))
