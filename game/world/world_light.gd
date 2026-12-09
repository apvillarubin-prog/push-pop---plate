extends Node2D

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

var day: int
var in_kitchen: bool
var phase := 0.0
var next_frame := 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not Session.running:
		return
	phase += delta
	if phase >= next_frame:
		next_frame = phase + 0.10
		queue_redraw()


func _draw() -> void:
	if in_kitchen:
		_draw_kitchen()
		var current := Session.next_to_cook()
		if not current.is_empty() and current.status == "Cooking":
			if current.dish == CookingJob.PIZZA and current.job.oven_left > 0:
				_oven_sparks()
			if current.dish == CookingJob.CHICKEN and not current.job.baskets.is_empty():
				_fryer_bubbles()
	else:
		_draw_windows()
		_window_air()
		_draw_diner_details()
		_booth_finishes()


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
	for p in [Vector2(290, 154), Vector2(890, 158), Vector2(94, 304)]:
		draw_rect(Rect2(p - Vector2(7, 2), Vector2(14, 9)), INK)
		draw_rect(Rect2(p - Vector2(5, 1), Vector2(10, 6)), Color("#9d9387"))
		draw_rect(Rect2(p - Vector2(3, 0), Vector2(6, 2)), Color("#fff4db"))
	draw_rect(Rect2(608, 383, 13, 7), Color("#b98a64"))
	draw_rect(Rect2(608, 382, 12, 6), Color("#fff0ca"))
	draw_rect(Rect2(610, 384, 7, 1), Color("#997d6c"))
	draw_rect(Rect2(610, 386, 5, 1), Color("#997d6c"))


func _oven_sparks() -> void:
	for i in 4:
		var t := fposmod(phase * (0.7 + i * 0.06) + i * 0.27, 1.0)
		var p := Vector2(477 + i * 9 + roundf(sin(t * 4.0) * 2.0), 168 - roundf(t * 17.0))
		draw_rect(Rect2(p, Vector2(2, 2)), Color(1.0, 0.66 + i * 0.07, 0.29, sin(t * PI) * 0.64))


func _fryer_bubbles() -> void:
	for i in 4:
		var t := fposmod(phase * 1.75 + i * 0.26, 1.0)
		var p := Vector2(739 + i * 8, 115 - roundf(t * 10.0))
		draw_rect(Rect2(p, Vector2(3, 3)), Color(1.0, 0.78, 0.49, sin(t * PI) * 0.70), false)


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
				var fleck := o + Vector2(16 + i * 55, 25 + (i * 7 + pane_index * 9) % 20)
				draw_rect(Rect2(fleck, Vector2(2, 2) if day == 5 else Vector2(24, 3)),
					Color("#d3c8da") if day == 5 else Color(SKY[day].lightened(0.27), 0.76))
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
					draw_rect(Rect2(building + Vector2(stripe * 6, height - 15), Vector2(6, 9)),
						Color("#bd5548") if stripe % 2 == 0 else Color("#ffe0b2"))
		draw_rect(Rect2(o + Vector2(0, 86), Vector2(pane.size.x, 4)), STREET[day].lightened(0.23))
		draw_rect(Rect2(o + Vector2(0, 90), Vector2(pane.size.x, 19)), STREET[day])
		for dash in 4:
			draw_rect(Rect2(o + Vector2(7 + dash * 41, 102), Vector2(13, 2)),
				Color(STREET[day].lightened(0.38), 0.72))
		if day == 3:
			_rain(pane, pane_index)
		if day == 4:
			_passersby(pane, pane_index)
		if day == 5 and pane_index == 2:
			_pepper_sign(o + Vector2(28, 66))
		draw_rect(Rect2(o, Vector2(pane.size.x, 2)), Color("#37313b"))
		draw_rect(Rect2(o + Vector2(0, 107), Vector2(pane.size.x, 2)), Color("#37313b"))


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


func _pepper_sign(origin: Vector2) -> void:
	var points := PackedVector2Array([Vector2(2, 6), Vector2(6, 3), Vector2(16, 3),
		Vector2(20, 6), Vector2(20, 15), Vector2(16, 20), Vector2(5, 20), Vector2(2, 16), Vector2(2, 6)])
	for i in points.size():
		points[i] += origin
	draw_rect(Rect2(origin - Vector2(5, 4), Vector2(31, 30)), Color(0.94, 0.17, 0.36, 0.22))
	draw_polyline(points, Color("#ff6b8c"), 2.0)
	draw_line(origin + Vector2(10, 4), origin + Vector2(14, -3), Color("#aaf28c"), 3)
	draw_rect(Rect2(origin + Vector2(6, 9), Vector2(2, 5)), Color("#ffd4b4"))
	for i in 3:
		draw_rect(Rect2(origin + Vector2(0 - i * 2, 24 + i * 3), Vector2(22 + i * 3, 1)),
			Color(0.98, 0.35, 0.63, 0.4 - i * 0.09))


func _draw_diner_details() -> void:
	match day:
		0:
			_planter(Vector2(578, 128), false)
		1:
			_planter(Vector2(578, 128), true)
			_planter(Vector2(779, 133), true)
			_checkcloth(Vector2(689, 151))
			_checkcloth(Vector2(889, 151))
		2:
			_pickup_shelf(Vector2(583, 153))
		3:
			_lamp(Vector2(689, 143), 52)
			_lamp(Vector2(889, 143), 52)
		4:
			for x in [100, 290, 689, 889]:
				_booth_lamp(Vector2(x, 161))
		5:
			_booth_lamp(Vector2(578, 135))
			_booth_lamp(Vector2(889, 161))


func _planter(o: Vector2, basil: bool) -> void:
	draw_rect(Rect2(o - Vector2(18, 1), Vector2(36, 12)), INK)
	draw_rect(Rect2(o - Vector2(16, 0), Vector2(32, 9)), Color("#b86b51"))
	draw_rect(Rect2(o - Vector2(16, 0), Vector2(32, 3)), Color("#e3966c"))
	for i in (5 if basil else 3):
		var stem := o + Vector2(-12 + i * (6 if basil else 10), 0)
		draw_rect(Rect2(stem - Vector2(0, 12 + i % 3 * 4), Vector2(2, 12 + i % 3 * 4)), Color("#345b4b"))
		draw_rect(Rect2(stem - Vector2(4, 10 + i % 3 * 4), Vector2(8, 5)), Color("#75a45c"))
		draw_rect(Rect2(stem - Vector2(-1, 16 + i % 3 * 4), Vector2(7, 5)), Color("#94bd70"))


func _checkcloth(o: Vector2) -> void:
	draw_rect(Rect2(o - Vector2(17, 0), Vector2(34, 12)), Color("#ffe2b5"))
	for row in 2:
		for col in 6:
			if (row + col) % 2 == 0:
				draw_rect(Rect2(o + Vector2(-15 + col * 5, row * 5), Vector2(5, 5)), Color("#c86b62"))


func _pickup_shelf(o: Vector2) -> void:
	draw_rect(Rect2(o - Vector2(25, 19), Vector2(50, 22)), INK)
	draw_rect(Rect2(o - Vector2(23, 18), Vector2(46, 18)), Color("#716553"))
	for i in 3:
		var bag := o + Vector2(-19 + i * 13, -14)
		draw_rect(Rect2(bag, Vector2(10, 12)), Color("#e3b67f"))
		draw_rect(Rect2(bag + Vector2(2, -3), Vector2(5, 3)), Color("#d69862"))
		draw_rect(Rect2(bag + Vector2(3, 4), Vector2(4, 3)), Color("#bf6750"))
	draw_rect(Rect2(o, Vector2(25, 2)), Color("#b88e68"))


func _lamp(o: Vector2, width: float) -> void:
	draw_colored_polygon(PackedVector2Array([o + Vector2(-9, 0), o + Vector2(9, 0),
		o + Vector2(width, 38), o + Vector2(-width, 38)]), Color(1.0, 0.7, 0.36, 0.17))
	draw_rect(Rect2(o - Vector2(1, 10), Vector2(2, 8)), INK)
	draw_rect(Rect2(o - Vector2(10, 4), Vector2(20, 5)), INK)
	draw_rect(Rect2(o - Vector2(7, 1), Vector2(14, 2)), CREAM)


func _booth_lamp(o: Vector2) -> void:
	draw_rect(Rect2(o - Vector2(5, 9), Vector2(10, 16)), Color(1.0, 0.72, 0.31, 0.21))
	draw_rect(Rect2(o + Vector2(-1, 0), Vector2(2, 6)), Color("#725a49"))
	draw_rect(Rect2(o - Vector2(5, 7), Vector2(10, 8)), Color("#ffcd76"))
	draw_rect(Rect2(o - Vector2(3, 8), Vector2(6, 2)), CREAM)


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
			for x in [308, 495, 752]:
				_lamp(Vector2(x, 151), 56)
			_steam(Vector2(490, 184))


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
