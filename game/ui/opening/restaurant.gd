extends Node2D

# Work in the original painting's coordinates. The camera only moves this
# branch, leaving type and the illustrator's framing independent of the lens.
const ROOM := preload("res://assets/title/restaurant.jpg")
const CUSTOMER_ART := preload("res://game/world/customer_art.gd")
const CENTER := Vector2(1360, 765)
const FIXTURES := [Vector2(1690, 359), Vector2(1614, 333), Vector2(1410, 273),
	Vector2(2045, 252), Vector2(2254, 78), Vector2(553, 442), Vector2(465, 18)]
const WINDOW_LEFT := [0,467, 426,456, 573,900, 0,1170]
const WINDOW_RIGHT := [549,452, 950,439, 985,725, 978,779, 752,865, 674,902]
const ENTRANCE_GLASS := [1134,627, 1204,604, 1216,709, 1154,739]
const HEADLIGHT_START := Vector2(-400, 1125)
const HEADLIGHT_STOP := Vector2(1196, 686)
const CAR_SECONDS := 2.6
const WALK_START := Vector2(1060, 647)
const WALK_END := Vector2(-150, 991)
const WALK_SECONDS := 8.5
const WALK_ANIMATION := &"walk_left"
var clock := 0.0
var car := -1.0
var walker := -.55
var still := false
var rng := RandomNumberGenerator.new()
var lights: Array[Sprite2D] = []
var glow: GradientTexture2D
var counter: Polygon2D
var seat: Polygon2D
var signboard: Polygon2D
var plant: Polygon2D
var street: Node2D
var details: Node2D
var passerby: AnimatedSprite2D
var passerby_cast: Array
var passerby_atlas: Texture2D
var passerby_frame_height := 1.0


func _ready() -> void:
	var painting := Sprite2D.new()
	painting.texture = ROOM
	painting.centered = false
	add_child(painting)
	glow = GradientTexture2D.new()
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1, 0.5)
	glow.width = 128
	glow.height = 128
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0, 0.35, 1])
	glow.gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0.45), Color.TRANSPARENT])
	street = _masked([WINDOW_LEFT, WINDOW_RIGHT, ENTRANCE_GLASS], _draw_street)
	passerby = AnimatedSprite2D.new()
	passerby.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	passerby.self_modulate = Color(.57, .58, .69)
	passerby.hide()
	street.add_child(passerby)
	# Thin overlaps along the black ink hide the limited travel of the cutouts.
	plant = _cut([2054,519, 2090,456, 2102,420, 2130,439, 2180,402, 2157,441,
		2210,463, 2164,461, 2185,511], Vector2(2128,515))
	signboard = _cut([1892,466, 1897,369, 2111,339, 2100,447], Vector2(2001,352))
	seat = _cut([677,1530, 844,1385, 936,1424, 972,1401, 957,1240, 977,1164,
		1012,1144, 1329,1247, 1357,1530], Vector2(1050,1530))
	counter = _cut([1844,1530, 1862,735, 1896,734, 1900,698, 1928,691, 1940,735,
		1964,705, 1999,736, 2023,737, 2216,1156, 2720,1244, 2720,1530], Vector2(2720,1530))
	details = Node2D.new()
	add_child(details)
	details.draw.connect(_draw_details)
	for point in FIXTURES:
		var light := Sprite2D.new()
		light.position = point
		light.texture = glow
		light.scale = Vector2(2.4,1.3) * (0.6 if point.x > 1500 and point.x < 2200 else 1.5)
		add_child(light)
		lights.append(light)


func _cut(coords: Array, anchor: Vector2) -> Polygon2D:
	var layer := Polygon2D.new()
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in range(0, coords.size(), 2):
		var point := Vector2(coords[i], coords[i+1])
		uv.append(point)
		points.append(point - anchor)
	layer.texture = ROOM
	layer.uv = uv
	layer.polygon = points
	layer.position = anchor
	add_child(layer)
	return layer


func _masked(shapes: Array, paint: Callable) -> Node2D:
	var mask := Node2D.new()
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	add_child(mask)
	mask.draw.connect(func():
		for shape in shapes:
			var points := PackedVector2Array()
			for i in range(0, shape.size(), 2):
				points.append(Vector2(shape[i],shape[i+1]))
			mask.draw_colored_polygon(points, Color.WHITE)
	)
	var layer := Node2D.new()
	mask.add_child(layer)
	layer.draw.connect(paint)
	return layer


func _cycle(time: float, delta: float, duration: float) -> float:
	time += delta
	return time if time < duration else -rng.randf_range(2.5,8.0)


func frame(intro: float, travel: float, delta: float, reduced: bool) -> void:
	still = reduced
	if not still:
		clock += delta
		car = _cycle(car,delta,CAR_SECONDS)
		walker = _cycle(walker,delta,WALK_SECONDS)
	_update_passerby()
	var power := smoothstep(0.18,1.0,intro)
	var lens := 1.013
	var focus := CENTER
	var bank := 0.0
	if not still:
		var glide := smoothstep(0.5,2.97,intro)
		var ease_out := pow(1.0 - glide, 1.35)
		var arc := sin(glide * PI)
		lens += 1.12 * ease_out + 0.46 * travel
		focus += Vector2(158,-310) * ease_out + Vector2(174,93) * arc
		focus += Vector2(370,135) * travel
		focus += Vector2(7 * sin(clock*0.46), 5 * sin(clock*0.69))
		bank = -0.115 * ease_out + 0.044 * arc - travel*0.045
		var depth := 1.0 + 0.028 * ease_out + 0.024 * travel
		seat.scale = Vector2.ONE * (depth + 0.004 * (1.0+sin(clock*.46)))
		counter.scale = Vector2.ONE * (depth + 0.003 * (1.0+cos(clock*.46)))
		signboard.rotation = .012*sin(clock*1.83) + .004*sin(clock*3.14)
		plant.skew = .022*sin(clock*1.26) + .01*cos(clock*2.47)
	scale = Vector2.ONE * lens * 1920.0 / ROOM.get_width()
	rotation = bank
	position = Vector2(960,540) - (focus * scale).rotated(bank)
	var warmth := (.016 + .984*power) * (1.0 + .009 * sin(clock*1.9))
	modulate = Color(warmth, warmth * (.76+.24*power), warmth * (.63+.37*power))
	for i in lights.size():
		var on := smoothstep(i*.107,i*.107+.18,intro)
		var glow_level := .15 + .027*sin(clock*(1.4+i*.17)+i)
		# Let fixtures wake ahead of the rest of the room.
		var gain := 1.0 + (1-power)*.69/warmth
		lights[i].self_modulate = Color(gain,.83*gain,.5*gain,on * (glow_level+.47*(1-power)))
	if not still:
		street.queue_redraw()
		details.queue_redraw()


func _update_passerby() -> void:
	if still or walker < 0.0:
		passerby.hide()
		return
	if not passerby.visible:
		if passerby_cast.is_empty():
			passerby_cast = CUSTOMER_ART.regular_cast()
			if passerby_cast.back() == passerby_atlas:
				passerby_cast.push_front(passerby_cast.pop_back())
		passerby_atlas = passerby_cast.pop_back()
		passerby.sprite_frames = CUSTOMER_ART.animations(passerby_atlas)
		passerby.animation = WALK_ANIMATION
		passerby_frame_height = passerby.sprite_frames.get_frame_texture(WALK_ANIMATION, 0).get_height()
		passerby.offset.y = -passerby_frame_height * .5
		passerby.show()

	var progress := walker / WALK_SECONDS
	passerby.position = WALK_START.lerp(WALK_END, progress)
	passerby.scale = Vector2.ONE * lerpf(108.0, 185.0, progress) / passerby_frame_height
	# Use the same clock for walking and movement so both pause with the opening.
	var walk_frame := int(walker * passerby.sprite_frames.get_animation_speed(WALK_ANIMATION))
	passerby.frame = walk_frame % passerby.sprite_frames.get_frame_count(WALK_ANIMATION)


func _draw_street() -> void:
	if car > 0.0:
		_draw_headlights()
	if passerby.visible:
		var shadow_size := Vector2(64, 17) * lerpf(.65, 1.0, walker / WALK_SECONDS)
		street.draw_texture_rect(glow, Rect2(passerby.position - shadow_size * .5, shadow_size),
			false, Color(.03, .02, .06, .42))


func _draw_headlights() -> void:
	if still or car <= 0.0:
		return
	var progress := car / CAR_SECONDS
	var intensity := smoothstep(0.0, .14, progress) * (1.0 - smoothstep(.86, 1.0, progress))
	for offset_y in [-11.0, 11.0]:
		var offset := Vector2(0, offset_y)
		var origin := HEADLIGHT_START.lerp(HEADLIGHT_STOP, progress) + offset
		var target := HEADLIGHT_STOP + offset
		var beam := target - origin
		var reach := minf(beam.length(), 430.0)
		# Project the light along the road and shorten it as it approaches the glass.
		street.draw_set_transform(origin, beam.angle())
		street.draw_texture_rect(glow, Rect2(0, -45, reach, 90), false,
			Color(1.0, .82, .54, .32 * intensity))
		street.draw_texture_rect(glow, Rect2(-22, -11, 44, 22), false,
			Color(1.0, .91, .71, .48 * intensity))
	street.draw_set_transform(Vector2.ZERO)


func _draw_details() -> void:
	if still:
		return
	# Register and sheen share the counter's local transform.
	details.draw_set_transform_matrix(counter.transform)
	for i in 4:
		var p := Vector2(1907+i*4,715-i*1.55) - counter.position
		var h := 2.0 + fposmod(floor(clock*1.7)+i*3,5.0)
		details.draw_line(p,p-Vector2(0,h),Color("#926336"),2.0)
	var shine := Vector2(2115,1250)-counter.position
	details.draw_texture_rect(glow,Rect2(shine-Vector2(250,130),Vector2(500,260)),false,
		Color(1,.95,.77,.08+.075*sin(clock*1.04)))
	details.draw_set_transform(Vector2.ZERO)
	for i in 5:
		var phase := fposmod(clock*.37 + i*.21,1.0)
		var p := Vector2(2425 + sin(clock*2+i)*12,586-117*phase)
		var size := Vector2(23,32)*(1.0+phase)
		details.draw_texture_rect(glow,Rect2(p-size*.5,size),false,Color(1,.94,.81,.24*sin(phase*PI)))
