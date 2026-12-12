extends Node2D

signal snapped

enum Pose { REST, SNAP, HIPS, SCARF, WATCH, SERVE, DOUGH, KISS }
const ATLAS := preload("res://assets/title/chef.png")
const GOLD := Color("#f9ca4b")
const INK := Color("#080607")
const FOOT := Vector2(1270,1490)
const NECK := Vector2(1340,592)
const SHOULDER := Vector2(1444,673)
const ELBOW := Vector2(1561,778)
const WRIST := Vector2(1617,629)
# The two halves of the atlas carry identical silhouettes, with and without
# an eight-pixel ink expansion. Drawing all ink before all fills joins the limbs.
const HEAD := Rect2(0,0,560,620)
const LEGS := Rect2(560,0,396,680)
const TUNIC := Rect2(0,620,490,470)
const SLEEVE := Rect2(490,680,240,260)
const CUFF := Rect2(730,680,200,260)
const FINGERS := Rect2(490,940,180,210)
const PALM := Rect2(670,940,200,160)
const PINCH := Rect2(870,940,150,200)
const WEIGHTS := [0,23,16,13,9,14,10,15]
# Absolute angles of upper arm, forearm, hand and head in the drawing.
const ANGLES := [
	Vector4.ZERO, Vector4(-.17,-.08,.46,-.066), Vector4(-.12,-3.04,-2.6,.105),
	Vector4(.25,-1.38,-.72,.115), Vector4(.36,-1.83,-1.48,.18),
	Vector4(-.13,.42,.06,.055), Vector4(-.29,.24,.05,-.10),
	Vector4(.05,-1.08,-.87,.09)
]
var rng := RandomNumberGenerator.new()
var pose := Pose.REST
var time := 0.0
var age := 0.0
var duration := 1.0
var wait := 3.0
var weight := 0.0
var confirm := false
var angles := Vector4.ZERO
var from_angles := Vector4.ZERO
var previous_pose := Pose.REST
var burst := 0.0
var breath := 0.0
var ink := false
var hand := Vector2.ZERO
var outline_strength := 1.0


func celebrate() -> void:
	confirm = true
	_start(Pose.SNAP,.63)


func _start(next: Pose, length: float) -> void:
	previous_pose = pose
	pose = next
	from_angles = angles
	age = 0.0
	duration = length


func frame(delta: float, idle: bool, reduced: bool) -> void:
	if reduced:
		return
	time += delta
	breath = sin(time*2.37)*5.5 + sin(time*3.48)*1.2
	burst = maxf(0,burst-delta*3.7)
	if idle and pose == Pose.REST:
		wait -= delta
		if wait <= 0:
			var next := rng.rand_weighted(WEIGHTS) as Pose
			if next == previous_pose:
				next = Pose.KISS if next != Pose.KISS else Pose.SNAP
			_start(next,1.25 if next == Pose.SNAP else rng.randf_range(2.1,3.1))
	if pose == Pose.REST:
		angles = Vector4(0,.033*sin(time*1.9),.057*sin(time*1.9-.6),.017*sin(time*1.43))
	else:
		var last := age
		age = minf(duration,age+delta)
		var p := age/duration
		weight = smoothstep(0,.24,p) * (1.0-smoothstep(.76,1.0,p))
		var target: Vector4 = ANGLES[pose]
		if pose == Pose.SNAP:
			var flick := smoothstep(.22,.30,p)
			target.y += lerpf(-.22,.19,flick)
			target.z += lerpf(-.72,.32,flick)
			target.w += .116*exp(-pow((p-.33)*12,2))
			if last < duration*.28 and age >= duration*.28:
				burst = 1.0
				snapped.emit()
		elif pose == Pose.KISS:
			var release := smoothstep(.4,.63,p)
			target = target.lerp(Vector4(-.26,.20,.06,-.13), release)
			if last < duration*.59 and age >= duration*.59:
				burst = 1.0
		elif pose == Pose.DOUGH:
			target.x += .14*cos(_toss()*TAU)
			target.z -= .12*sin(_toss()*TAU)
		elif pose == Pose.SCARF:
			target.y += .1*sin(p*PI*8)
		angles = from_angles.lerp(Vector4.ZERO,smoothstep(0,.24,p)).lerp(target,weight)
		if age >= duration:
			previous_pose = pose
			pose = Pose.REST
			wait = rng.randf_range(3.6,7.8)
	queue_redraw()


func _toss() -> float:
	return smoothstep(.23,.77,age/duration)


func _part(region: Rect2, pivot: Vector2, at: Vector2, angle := 0.0) -> void:
	draw_set_transform(at-FOOT,angle)
	if not ink:
		region.position.x += 1024
	draw_texture_rect_region(ATLAS,Rect2(-pivot,region.size),region,Color(INK,outline_strength) if ink else GOLD)


func _draw() -> void:
	draw_set_transform(Vector2(-16,-19),-.13,Vector2(1,.17))
	draw_circle(Vector2.ZERO,165,Color(0,0,0,.32),true,-1,true)
	var bob := Vector2(breath*.44,breath)
	var elbow := SHOULDER + bob + (ELBOW-SHOULDER).rotated(angles.x)
	hand = elbow + (WRIST-ELBOW).rotated(angles.y)
	outline_strength = 1.0
	for outline in [true,false]:
		ink = outline
		_part(LEGS,FOOT-Vector2(1120,845),FOOT)
		_part(TUNIC,Vector2(312,362),Vector2(1340,900)+bob)
		_part(HEAD,NECK-Vector2(1080,20),NECK+bob*1.3,angles.w)
		_part(SLEEVE,SHOULDER-Vector2(1370,594),SHOULDER+bob,angles.x)
		_draw_hand(elbow)
	# Reveal the cuff contour when a gesture crosses the gold jacket.
	outline_strength = smoothstep(.53,1.05,-angles.y)
	if outline_strength > 0:
		ink = true
		_draw_hand(elbow)
		ink = false
		_draw_hand(elbow)
	_draw_prop()
	if burst > 0:
		draw_set_transform(hand-FOOT+Vector2(107,-112))
		for i in 3:
			var d := Vector2.RIGHT.rotated((i-1)*.74-.58)
			var start := d*(32.0+(1.0-burst)*74)
			draw_line(start,start+d*(65*burst),INK,18*burst,true)
			draw_line(start,start+d*(59*burst),Color.WHITE,9*burst,true)


func _draw_hand(elbow: Vector2) -> void:
	_part(CUFF,ELBOW-Vector2(1490,586),elbow,angles.y)
	var spread := pose in [Pose.SERVE,Pose.DOUGH] or (pose == Pose.KISS and age > .51*duration)
	if weight > .42 and spread:
		_part(PALM,Vector2(36,102),hand,angles.z)
	elif weight > .42 and (pose != Pose.SNAP or age < duration*.27):
		_part(PINCH,Vector2(61,151),hand,angles.z)
	else:
		_part(FINGERS,WRIST-Vector2(1560,460),hand,angles.z)


func _draw_prop() -> void:
	if weight < .45:
		return
	var grow := smoothstep(.45,.95,weight)
	if pose == Pose.WATCH:
		draw_set_transform(hand-FOOT,angles.y,Vector2.ONE*grow)
		draw_circle(Vector2(-12,24),25,INK,true,-1,true)
		draw_circle(Vector2(-12,24),18,GOLD,true,-1,true)
		draw_polyline(PackedVector2Array([Vector2(-12,10),Vector2(-12,24),Vector2(-2,28)]),INK,4,true)
	elif pose == Pose.SCARF:
		draw_set_transform(hand-FOOT,angles.z,Vector2.ONE*grow)
		draw_colored_polygon(PackedVector2Array([Vector2(0,-83),Vector2(106,-109),Vector2(72,-71)]),INK)
		draw_colored_polygon(PackedVector2Array([Vector2(15,-84),Vector2(88,-101),Vector2(65,-78)]),GOLD)
	elif pose == Pose.SERVE or pose == Pose.DOUGH:
		var spin := _toss() if pose == Pose.DOUGH else 0.0
		var lift := 4*spin*(1-spin)
		var p := hand-FOOT+Vector2(94,-50-288*lift)
		if pose == Pose.SERVE:
			draw_set_transform(p,0,Vector2.ONE*grow)
			draw_circle(Vector2(0,-107),18,INK,true,-1,true)
			draw_arc(Vector2.ZERO,91,PI,TAU,42,INK,32,true)
			draw_arc(Vector2.ZERO,52,PI,TAU,42,GOLD,94,true)
			draw_line(Vector2(-132,0),Vector2(132,0),INK,25,true)
			draw_line(Vector2(-126,0),Vector2(126,0),GOLD,11,true)
		else:
			draw_set_transform(p,sin(spin*TAU*2)*.34,Vector2(1,.15+absf(sin(spin*TAU*2))*.24)*grow)
			draw_circle(Vector2.ZERO,132,INK,true,-1,true)
			draw_circle(Vector2.ZERO,117,GOLD,true,-1,true)

