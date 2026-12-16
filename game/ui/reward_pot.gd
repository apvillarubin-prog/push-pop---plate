extends Node2D

# One bounded, pixel-snapped drawing pass. The origin is the center of the rim.
const INK := Color("#261e27")
const RED := Color("#eb4930")
const SHADE := Color("#a32731")
const LIGHT := Color("#ff8653")
const BRASS := Color("#f6a53e")
const CREAM := Color("#fff0c6")
const OPEN := 1.65
const END := 2.8

signal finished

var rarity := "Common"
var accent := Color.WHITE
var elapsed := 0.0
var clock := Timer.new()
var revealing := false
var reduced := false
var chef := AnimatedSprite2D.new()


func _ready() -> void:
	add_child(chef)
	chef.scale = Vector2.ONE * 3
	chef.z_index = 1
	chef.hide()
	add_child(clock)
	clock.timeout.connect(_tick)


func simmer(quiet: bool) -> void:
	reduced = quiet
	revealing = false
	elapsed = 0
	chef.stop()
	chef.hide()
	clock.stop()
	if not reduced:
		clock.start(1.0 / 15.0)
	queue_redraw()


func reveal(skin: Dictionary, color: Color) -> void:
	revealing = true
	rarity = skin.rarity
	accent = color
	elapsed = 0
	Session.ChefArt.apply(chef, skin)
	chef.play("idle")
	if reduced:
		skip()
	else:
		clock.start(1.0 / 24.0)
		Audio.cue("basket_clink", 0.86)
		queue_redraw()


func skip() -> void:
	if revealing and elapsed < END:
		elapsed = END
		_finish()


func _finish() -> void:
	clock.stop()
	chef.show()
	chef.modulate.a = 1.0
	chef.position = Vector2(0, -186)
	queue_redraw()
	Audio.cue("shift_reward")
	finished.emit()


func _tick() -> void:
	var before := elapsed
	elapsed += clock.wait_time
	if revealing:
		if before < 0.5 and elapsed >= 0.5:
			Audio.cue("basket_clink", 1.13)
		if before < 0.85 and elapsed >= 0.85:
			Audio.cue("golden_sizzle", 1.28)
		if before < OPEN and elapsed >= OPEN:
			Audio.cue("basket_lift", 1.2)
		if elapsed >= OPEN + 0.22:
			chef.show()
			var rise := smoothstep(OPEN + 0.22, END - 0.22, elapsed)
			chef.position = Vector2(0, roundf(-120 - 66 * rise))
			chef.modulate.a = rise
		if elapsed >= END:
			_finish()
			return
	queue_redraw()


func _block(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x * 8, y * 8, w * 8, h * 8), color)


func _draw() -> void:
	var opened := revealing and elapsed >= OPEN
	var jitter := 0.0
	if revealing and not opened:
		jitter = roundf(sin(elapsed * 29) * (3 + elapsed * 5))
	if opened:
		_burst()
	else:
		_steam()
	# Gas ring and burner feet.
	_block(-31, 22, 62, 3, Color("#19152180"))
	_block(-25, 19, 50, 5, INK)
	_block(-24, 20, 48, 2, Color("#64535a"))
	for i in range(-19, 20, 4):
		var flicker := roundi(sin(elapsed * 9 + i))
		_block(i, 16 + flicker, 3, 5 - flicker, Color("#3aa8b7"))
		_block(i + 1, 17 + flicker, 1, 4 - flicker, Color("#94f7ea"))
	draw_set_transform(Vector2(jitter, 0))
	_body()
	if not opened:
		var lift := 0.0 if reduced else roundf(maxf(0, sin(elapsed * 6)) * (9 if revealing else 4))
		draw_set_transform(Vector2(jitter, -lift))
		_lid()
	elif elapsed < OPEN + 0.52:
		var flight := (elapsed - OPEN) / 0.52
		draw_set_transform(Vector2(540 * flight, -620 * flight), flight * 1.4)
		_lid()
	draw_set_transform(Vector2.ZERO)


func _body() -> void:
	# Squared loop handles, enamel shell, rim and rivets.
	for side in [-1, 1]:
		var x: int = -33 if side < 0 else 20
		_block(x, 2, 13, 7, INK)
		_block(x + 1, 3, 11, 5, BRASS)
		_block(x + 2, 3, 9, 1, CREAM)
		_block(x + 3, 5, 7, 2, INK)
	_block(-24, 0, 48, 14, INK)
	_block(-22, 14, 44, 3, INK)
	_block(-19, 17, 38, 2, INK)
	_block(-22, 1, 44, 12, SHADE)
	_block(-20, 12, 40, 4, SHADE)
	_block(-17, 16, 34, 1, SHADE)
	_block(-21, 2, 39, 10, RED)
	_block(-18, 11, 34, 3, RED)
	_block(-20, 4, 2, 7, LIGHT)
	_block(-17, 4, 1, 4, LIGHT)
	_block(-20, 4, 2, 2, CREAM)
	_block(-26, -2, 52, 5, INK)
	_block(-25, -1, 50, 3, BRASS)
	_block(-24, -1, 48, 1, CREAM)
	_block(-22, -1, 44, 1, Color("#662338"))
	for x in [-15, 14]:
		_block(x, 5, 2, 2, SHADE)
		_block(x, 5, 1, 1, BRASS)
	# Chef's toque insignia.
	_block(-5, 6, 10, 5, INK)
	_block(-3, 4, 6, 10, INK)
	_block(-4, 7, 8, 3, CREAM)
	_block(-2, 5, 4, 8, CREAM)
	_block(-2, 11, 4, 1, BRASS)


func _lid() -> void:
	_block(-6, -14, 12, 6, INK)
	_block(-5, -13, 10, 3, BRASS)
	_block(-4, -13, 7, 1, CREAM)
	_block(-13, -10, 26, 2, INK)
	_block(-19, -8, 38, 2, INK)
	_block(-23, -6, 46, 2, INK)
	_block(-26, -4, 52, 3, INK)
	_block(-12, -9, 24, 6, SHADE)
	_block(-18, -7, 36, 4, SHADE)
	_block(-22, -5, 44, 2, SHADE)
	_block(-12, -9, 20, 5, RED)
	_block(-17, -7, 31, 3, RED)
	_block(-21, -5, 39, 2, RED)
	_block(-11, -8, 8, 1, CREAM)
	_block(-16, -6, 4, 1, LIGHT)
	_block(-25, -3, 50, 1, LIGHT)


func _steam() -> void:
	var tone := CREAM
	if revealing:
		tone = CREAM.lerp(accent, smoothstep(0.62, 1.25, elapsed))
	for i in 12:
		var t := fposmod(elapsed * (0.72 if revealing else 0.36) + i / 12.0, 1.0)
		var x := roundi((-17 + (i % 3) * 17) + 3 * sin(t * TAU + i))
		var y := -9 - roundi(34 * t)
		var r := 1 + roundi(t * 3)
		var color := Color(tone, sin(t * PI) * (0.83 if revealing else 0.40))
		_block(x - r, y - r + 1, 2 * r + 1, 2 * r - 1, color)
		_block(x - r + 1, y - r, 2 * r - 1, 1, color)
		_block(x - r + 1, y + r, 2 * r - 1, 1, color)


func _burst() -> void:
	var t := clampf((elapsed - OPEN) / (END - OPEN), 0, 1)
	var center := Vector2(0, -112)
	var color := accent.lightened(0.35) if rarity == "Common" else accent
	if rarity == "Legendary":
		for i in 16:
			var axis := Vector2.RIGHT.rotated(i * TAU / 16 + 0.25 * t)
			var edge := center + axis * (230 + 120 * t)
			var width := axis.orthogonal() * 24
			draw_colored_polygon(PackedVector2Array([center, edge - width, edge + width]), Color(color, 0.18))
	for i in (14 if rarity == "Common" else 32):
		var angle := PI + PI * (i + 0.5) / (14 if rarity == "Common" else 32)
		var radius := (168 + (i * 47) % 228) * (1 - pow(1 - t, 3))
		var p := (center + Vector2.RIGHT.rotated(angle) * radius + Vector2(0, 74 * t * t)).snapped(Vector2.ONE * 6)
		if rarity == "Legendary" and i % 3 == 0:
			_star(p, color)
			continue
		var r := 6 if i % 3 else 10
		if rarity == "Epic":
			for n in [4, 3, 2]:
				draw_rect(Rect2(p - Vector2.ONE * r * n, Vector2.ONE * r * n * 2), Color(color, 0.09))
		draw_rect(Rect2(p - Vector2.ONE * r, Vector2.ONE * r * 2), Color(color, 0.72))
		if rarity != "Common" and i % 2 == 0:
			draw_rect(Rect2(p - Vector2(2*r, 3), Vector2(4*r, 6)), CREAM)
			draw_rect(Rect2(p - Vector2(3, 2*r), Vector2(6, 4*r)), CREAM)


func _star(center: Vector2, color: Color) -> void:
	# Seven pixel rows, with a highlight and split lower points.
	for y in 5:
		var width: int = [1, 3, 7, 5, 3][y]
		draw_rect(Rect2(center + Vector2(-3 * width, 6 * (y - 3)), Vector2(6 * width, 6)), color)
	draw_rect(Rect2(center - Vector2(3, 6), Vector2(6, 12)), CREAM)
	for side in [-1, 1]:
		draw_rect(Rect2(center + Vector2(side * 9 - 6, 12), Vector2(12, 6)), color)
		draw_rect(Rect2(center + Vector2(side * 12 - 3, 18), Vector2(6, 6)), color)
