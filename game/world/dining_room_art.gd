extends Node2D

# Floor, grout, upholstery, seat cushion, tabletop, woodwork, and metal trim.
const PALETTES := [
	["#554247", "#6d5650", "#a72e34", "#e24c40", "#fff0cd", "#ac6541", "#8fc3a0"],
	["#825955", "#9c7162", "#34574b", "#60936b", "#ffe7ba", "#a44736", "#eaa46d"],
	["#40494e", "#4d575c", "#297b7c", "#50a8a3", "#d9d7c8", "#505c63", "#e0b353"],
	["#505b61", "#657071", "#364b61", "#4c6885", "#ae7956", "#596d60", "#efb96d"],
	["#423332", "#4e3e3b", "#633657", "#b87b8e", "#a16c50", "#503342", "#d8a768"],
	["#292f3a", "#353d49", "#742737", "#b13e49", "#adb7bc", "#414a56", "#8ce1c9"],
]
const BOOTH_FINISH = preload("res://game/world/booth_finish.gdshader")
# The register worktop, doorway and rear alcove remain visible.
const FLOOR_AREAS := [Rect2(16, 126, 418, 101), Rect2(554, 126, 420, 101),
	Rect2(16, 227, 958, 144), Rect2(16, 371, 766, 10),
	Rect2(16, 381, 296, 149), Rect2(676, 381, 106, 149), Rect2(368, 474, 308, 56)]
const COUNTER_FACE := Rect2(372, 438, 297, 34)
const INK := Color("#2d2328")
const PAINTED_MAT := Rect2(602, 255, 173, 63)
const MAT_COLORS := ["#708264", "#54754e", "#4e7474", "#536575", "#69434f", "#282b33"]

var day := 0
var phase := 0.0
var entrance_phase := -1.0
var palette: Array[Color] = []
var table_lamps: Node2D


func _ready() -> void:
	for hex in PALETTES[day]:
		palette.append(Color(hex))
	if day > 0:
		var booth_art := Sprite2D.new()
		var background := get_parent().get_parent().get_node("Background") as TextureRect
		var texture_size := background.texture.get_size()
		var cover := maxf(background.size.x / texture_size.x, background.size.y / texture_size.y)
		booth_art.texture = background.texture
		booth_art.centered = false
		booth_art.position = background.position + (background.size - texture_size * cover) / 2.0
		booth_art.scale = Vector2.ONE * cover
		booth_art.material = booth_material(day)
		add_child(booth_art)
		if day in [3, 4]:
			table_lamps = Node2D.new()
			add_child(table_lamps)
			table_lamps.draw.connect(_draw_table_lamps)


func entrance_opened() -> void:
	entrance_phase = phase


static func booth_material(level: int) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = BOOTH_FINISH
	material.set_shader_parameter("day", level)
	material.set_shader_parameter("vinyl", Color(PALETTES[level][3]))
	material.set_shader_parameter("tabletop", Color(PALETTES[level][4]))
	material.set_shader_parameter("trim", Color("#bdcbd1") if level == 2 else Color(PALETTES[level][6]))
	return material


func _draw() -> void:
	if day > 0:
		_draw_floor()
		_draw_register_outline()
	_draw_entrance_mat()
	_draw_wainscot()
	_draw_counter()
	match day:
		0:
			_floor_inlay(414, Color("#84645b"), Color("#6f5752"))
			_pie_dome()
		1:
			_pizza_boxes()
		2:
			_order_rail()
		3:
			_rainy_entrance()


func _floor_inlay(seam_y: int, light: Color, dark: Color) -> void:
	for run: Vector2i in [Vector2i(23, 278), Vector2i(688, 77)]:
		for column in range(run.y / 5):
			for row in 2:
				var tile := Rect2(run.x + column * 5, seam_y + row * 2, 5, 2)
				draw_rect(tile, light if (column + row) % 2 == 0 else dark)


func _draw_floor() -> void:
	for area: Rect2 in FLOOR_AREAS:
		_draw_tiles(area)


func _draw_tiles(area: Rect2) -> void:
	var tile_size := Vector2(48, 35) if day in [1, 2] else Vector2(58, 44)
	draw_rect(area, palette[1])
	var first := (area.position / tile_size).floor()
	var last := (area.end / tile_size).ceil()
	for y in range(int(first.y), int(last.y)):
		for x in range(int(first.x), int(last.x)):
			var tile := Rect2(Vector2(x, y) * tile_size + Vector2.ONE, tile_size - Vector2(3, 3))
			var clipped := tile.intersection(area)
			if clipped.has_area():
				var tint := palette[0].lightened(0.012 * posmod(x + 2 * y, 3))
				draw_rect(clipped, tint)


func _draw_entrance_mat() -> void:
	var background := get_parent().get_parent().get_node("Background") as TextureRect
	var texture_size := background.texture.get_size()
	var cover := maxf(background.size.x / texture_size.x, background.size.y / texture_size.y)
	var origin := background.position + (background.size - texture_size * cover) / 2.0
	var painted := Rect2(origin + PAINTED_MAT.position * cover, PAINTED_MAT.size * cover)
	if day == 0:
		# Sample one tile row below at the same x coordinates to preserve the painted grout.
		var floor_region := Rect2(PAINTED_MAT.position + Vector2(0, 86), PAINTED_MAT.size)
		draw_texture_rect_region(background.texture, painted, floor_region, background.modulate)
	else:
		var left := minf(434.0, painted.position.x)
		var right := maxf(554.0, painted.end.x)
		_draw_tiles(Rect2(left, painted.position.y, right - left, 227.0 - painted.position.y))

	draw_set_transform(painted.position, 0.0, Vector2.ONE * cover)
	var mat := Rect2(Vector2.ZERO, Vector2(PAINTED_MAT.size.x, 57.0))
	if day == 3:
		# Keep the rainy café's existing mat bounds.
		mat = Rect2((Vector2(438, 168) - painted.position) / cover, Vector2(114, 46) / cover)
	var fabric := Color(MAT_COLORS[day])
	var stitch := fabric.lightened(0.24)
	draw_rect(Rect2(mat.position.x + 1, mat.end.y, mat.size.x - 2, 1), Color(0.12, 0.09, 0.11, 0.30))
	draw_rect(mat, fabric.darkened(0.22))
	draw_rect(mat.grow(-1), fabric)
	for y in range(7, int(mat.size.y) - 6, 3):
		for x in range(7 + (y % 2) * 3, int(mat.size.x) - 7, 7):
			draw_rect(Rect2(mat.position + Vector2(x, y), Vector2(3, 1)), fabric.lightened(0.045))
	for x in range(4, int(mat.size.x) - 4, 6):
		draw_rect(Rect2(mat.position + Vector2(x, 3), Vector2(3, 1)), stitch)
		draw_rect(Rect2(mat.position + Vector2(x, mat.size.y - 4), Vector2(3, 1)), stitch)
	for y in range(4, int(mat.size.y) - 4, 6):
		draw_rect(Rect2(mat.position + Vector2(3, y), Vector2(1, 3)), stitch)
		draw_rect(Rect2(mat.position + Vector2(mat.size.x - 4, y), Vector2(1, 3)), stitch)
	if day == 5:
		var emblem := mat.get_center().round()
		draw_polyline(PackedVector2Array([emblem + Vector2(-8, 1), emblem + Vector2(-6, -4),
			emblem + Vector2(2, -5), emblem + Vector2(7, -2), emblem + Vector2(4, 3),
			emblem + Vector2(-3, 5), emblem + Vector2(-10, 5), emblem + Vector2(-8, 1)]),
			Color("#9d737b"))
		draw_line(emblem + Vector2(4, -4), emblem + Vector2(8, -8), Color("#778c7d"))
	draw_set_transform(Vector2.ZERO)


func _draw_register_outline() -> void:
	var background := get_parent().get_parent().get_node("Background") as TextureRect
	var texture_size := background.texture.get_size()
	var cover := maxf(background.size.x / texture_size.x, background.size.y / texture_size.y)
	var origin := background.position + (background.size - texture_size * cover) / 2.0
	# Keep the stepped till silhouette over the themed floor without a rectangular patch of old flooring.
	var outline := PackedVector2Array([Vector2(789, 512), Vector2(822, 512), Vector2(822, 524),
		Vector2(844, 524), Vector2(844, 550), Vector2(786, 550), Vector2(786, 518), Vector2(789, 518)])
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for point in outline:
		points.append(origin + point * cover)
		uvs.append(point / texture_size)
	draw_polygon(points, PackedColorArray([background.modulate]), uvs, background.texture)


func _draw_wainscot() -> void:
	for wall: Rect2 in [Rect2(18, 126, 15, 30), Rect2(405, 126, 34, 36),
			Rect2(555, 126, 34, 36), Rect2(950, 126, 21, 30)]:
		draw_rect(wall, INK)
		draw_rect(wall.grow(-2), palette[5])
		for x in range(int(wall.position.x) + 4, int(wall.end.x) - 2, 8):
			draw_rect(Rect2(x, wall.position.y + 4, 2, wall.size.y - 7), palette[5].lightened(0.26))
		draw_rect(Rect2(wall.position, Vector2(wall.size.x, 3)), palette[6])


func _draw_counter() -> void:
	draw_rect(COUNTER_FACE, INK)
	draw_rect(COUNTER_FACE.grow(-3), palette[5])
	match day:
		0:
			draw_rect(Rect2(377, 443, 287, 7), palette[6])
			draw_rect(Rect2(377, 443, 287, 2), palette[6].lightened(0.35))
		1:
			for row in 3:
				for column in 14:
					var x := 377 + column * 20 + (row % 2) * 8
					draw_rect(Rect2(x, 443 + row * 8, minf(17.0, 665.0 - x), 6),
						palette[5].lightened(0.14 * ((column + row * 2) % 3)))
		2:
			for rib in 2:
				var x := 381 + rib * 143
				draw_rect(Rect2(x, 443, 2, 22), Color("#8498a2"))
			draw_rect(Rect2(378, 442, 286, 4), Color("#d8e0dd"))
			draw_rect(Rect2(378, 447, 286, 2), palette[6])
		3:
			for rail in 3:
				draw_rect(Rect2(379, 443 + rail * 8, 284, 2), palette[5].lightened(0.24))
		4:
			_brass_fan(Vector2(519, 468), Vector2(92, 22))
			_brass_fan(Vector2(405, 466), Vector2(19, 14))
			_brass_fan(Vector2(642, 466), Vector2(19, 14))
		5:
			for panel in 3:
				var x := 378 + panel * 96
				draw_rect(Rect2(x, 443, 94, 24), Color("#52606b"))
				for row in 7:
					var offset := (row * 19 + panel * 7) % 23
					draw_rect(Rect2(x + 4 + offset, 447 + row * 2, 59 - offset / 2.0, 1),
						Color("#5c6974"))
			draw_rect(Rect2(378, 443, 286, 1), Color("#7ebbb4"))


func _brass_fan(base: Vector2, extent: Vector2) -> void:
	for ray in range(-2, 3):
		var angle := ray * PI / 7.0
		var tip := base + (Vector2(sin(angle), -cos(angle)) * extent).round()
		draw_line(base, tip, palette[6], 2)
	draw_rect(Rect2(base + Vector2(-5, -2), Vector2(10, 3)), Color("#b28150"))


func _pie_dome() -> void:
	var p := Vector2(629, 402)
	draw_rect(Rect2(p + Vector2(-19, 1), Vector2(38, 4)), Color("#567665"))
	draw_colored_polygon(PackedVector2Array([p + Vector2(-10, 0), p + Vector2(-8, -7),
		p + Vector2(10, -7), p + Vector2(7, 0), p + Vector2(1, -3), p + Vector2(-2, 0)]), Color("#a8623b"))
	draw_arc(p, 16.0, PI, TAU, 12, Color("#90a89c"), 2)
	draw_rect(Rect2(p + Vector2(-2, -19), Vector2(4, 4)), palette[6])
	draw_line(p + Vector2(-12, -8), p + Vector2(-8, -13), Color("#fff7d7"), 2)


func _pizza_boxes() -> void:
	var sill := Vector2(575, 143)
	draw_rect(Rect2(sill + Vector2(-12, 3), Vector2(27, 4)), palette[5])
	draw_rect(Rect2(sill - Vector2(8, 4), Vector2(18, 8)), Color("#b96a4a"))
	for leaf in 4:
		var blade := sill + Vector2(-8 + leaf * 5, -12 - (leaf % 2) * 4)
		draw_rect(Rect2(blade, Vector2(6, 7)), palette[3])
		draw_rect(Rect2(blade + Vector2(2, 5), Vector2(2, 6)), palette[2])
	for i in 3:
		draw_rect(Rect2(631 - i * 2, 407 - i * 5, 30, 6), INK)
		draw_rect(Rect2(632 - i * 2, 407 - i * 5, 28, 4), Color("#f1ca91"))
		draw_rect(Rect2(641 - i * 2, 408 - i * 5, 6, 2), Color("#b65c46"))


func _order_rail() -> void:
	for i in 3:
		var paper := Vector2(617 + i * 14, 391)
		var height: int = [12, 15, 13][i]
		var age := phase - entrance_phase
		var fold := 4 if i == 2 else 0
		if fold > 0 and age < 0.8:
			fold += roundi(sin(age * 15.0) * (1.0 - age))
		var outline := PackedVector2Array([paper, paper + Vector2(11, 0),
			paper + Vector2(11, height - fold)])
		if fold > 0:
			outline.append(paper + Vector2(11 - fold, height))
		outline.append(paper + Vector2(0, height))
		draw_set_transform(Vector2(1, 1))
		draw_colored_polygon(outline, Color(0.23, 0.17, 0.13, 0.27))
		draw_set_transform(Vector2.ZERO)
		draw_colored_polygon(outline, Color("#fff1ce"))
		draw_rect(Rect2(paper + Vector2(2, 4), Vector2(6, 1)), Color("#746258"))
		draw_rect(Rect2(paper + Vector2(2, 7), Vector2(4, 1)), Color("#9d8066"))
		if fold > 0:
			var corner := paper + Vector2(11 - fold, height - fold)
			draw_colored_polygon(PackedVector2Array([corner, corner + Vector2(fold, 0),
				corner + Vector2(0, fold)]), Color("#d9be91"))
	draw_rect(Rect2(614, 389, 44, 4), Color("#48535b"))
	draw_rect(Rect2(615, 389, 42, 1), Color("#e2e7ea"))
	draw_rect(Rect2(615, 390, 42, 1), Color("#aebec5"))


func _rainy_entrance() -> void:
	draw_rect(Rect2(421, 148, 12, 23), INK)
	draw_rect(Rect2(423, 153, 8, 16), palette[5])
	draw_line(Vector2(425, 157), Vector2(421, 137), palette[3], 2)
	draw_line(Vector2(430, 156), Vector2(433, 135), palette[6], 2)
	for x in [689, 890]:
		draw_rect(Rect2(x - 18, 107, 36, 6), Color(1, 0.72, 0.34, 0.16))
		draw_rect(Rect2(x - 9, 108, 18, 2), Color(1, 0.78, 0.42, 0.38))


func _reading_lamp(point: Vector2) -> void:
	for radius in ([20.0, 15.0, 10.0] if day == 3 else []):
		var pool := PackedVector2Array()
		for corner in 12:
			var rim := Vector2.from_angle(corner * TAU / 12.0)
			pool.append(point + Vector2(0, 11) + (rim * Vector2(radius, radius * 0.43)).round())
		table_lamps.draw_colored_polygon(pool, Color(1.0, 0.72, 0.39, 0.065))
	if day == 4:
		table_lamps.draw_rect(Rect2(point + Vector2(-8, 10), Vector2(16, 3)), Color(0.2, 0.11, 0.09, 0.42))
	table_lamps.draw_rect(Rect2(point + Vector2(-6, 9), Vector2(12, 3)), INK)
	table_lamps.draw_rect(Rect2(point + Vector2(-4, 8), Vector2(8, 2)), palette[6])
	table_lamps.draw_rect(Rect2(point + Vector2(-1, -2), Vector2(3, 12)), palette[6])
	var shade := PackedVector2Array([point + Vector2(-6, -9), point + Vector2(6, -9),
		point + Vector2(10, 0), point + Vector2(-10, 0)])
	table_lamps.draw_colored_polygon(shade, INK)
	table_lamps.draw_rect(Rect2(point + Vector2(-5, -7), Vector2(10, 4)), palette[6])
	table_lamps.draw_rect(Rect2(point + Vector2(-8, -3), Vector2(16, 2)), Color("#ffe0a3"))


func _draw_table_lamps() -> void:
	var points := [Vector2(689, 157), Vector2(890, 157)] if day == 3 else [Vector2(308, 142), Vector2(700, 142)]
	for point: Vector2 in points:
		_reading_lamp(point)


func draw_neon_pepper(window: Node2D) -> void:
	var p := Vector2(630, 101)
	var startup := phase < 0.24 and int(phase * 16.0) % 2 == 0
	var light := Color("#a54d67") if startup else Color("#ff537c")
	var outline := PackedVector2Array([Vector2(13, -5), Vector2(7, -8), Vector2(0, -7),
		Vector2(-6, -2), Vector2(-13, 1), Vector2(-22, 0), Vector2(-16, 6),
		Vector2(-6, 9), Vector2(5, 8), Vector2(12, 4), Vector2(15, -1), Vector2(13, -5)])
	var stem := PackedVector2Array([Vector2(13, -5), Vector2(15, -11),
		Vector2(20, -14), Vector2(24, -13)])
	window.draw_rect(Rect2(599, 98, 3, 19), Color(light, 0.18))
	window.draw_rect(Rect2(606, 121, 37, 2), Color(light, 0.13))
	window.draw_set_transform(p)
	window.draw_colored_polygon(outline, Color(light, 0.16))
	window.draw_polyline(outline, Color(light, 0.22), 7)
	window.draw_polyline(outline, light, 3)
	window.draw_polyline(PackedVector2Array([Vector2(-2, -5), Vector2(5, -6), Vector2(10, -4)]),
		Color("#ffb6bf"), 1)
	window.draw_polyline(stem, Color("#8cda8a"), 2)
	window.draw_set_transform(Vector2.ZERO)
