extends Node2D

signal snapped

const SNAP_SECONDS := .63
const SNAP_ANGLE := Vector4(-.17,-.08,.46,-.066)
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
const PINCH := Rect2(870,940,150,200)
var time := 0.0
var snap_age := SNAP_SECONDS
var snap_weight := 0.0
var angles := Vector4.ZERO
var from_angles := Vector4.ZERO
var burst := 0.0
var breath := 0.0
var ink := false
var hand := Vector2.ZERO
var outline_strength := 1.0


func snap() -> void:
	from_angles = angles
	snap_age = 0.0


func frame(delta: float, reduced: bool) -> void:
	if reduced:
		return
	time += delta
	breath = sin(time*2.37)*5.5 + sin(time*3.48)*1.2
	burst = maxf(0,burst-delta*3.7)
	var rest := Vector4(0,.033*sin(time*1.9),.057*sin(time*1.9-.6),.017*sin(time*1.43))
	if snap_age < SNAP_SECONDS:
		var previous_age := snap_age
		snap_age = minf(SNAP_SECONDS,snap_age+delta)
		var progress := snap_age/SNAP_SECONDS
		var windup := smoothstep(0,.24,progress)
		snap_weight = windup * (1.0-smoothstep(.76,1.0,progress))
		var flick := smoothstep(.22,.30,progress)
		var target := SNAP_ANGLE
		target.y += lerpf(-.22,.19,flick)
		target.z += lerpf(-.72,.32,flick)
		target.w += .116*exp(-pow((progress-.33)*12,2))
		angles = from_angles.lerp(rest,windup).lerp(target,snap_weight)
		if previous_age < SNAP_SECONDS*.28 and snap_age >= SNAP_SECONDS*.28:
			burst = 1.0
			snapped.emit()
	else:
		angles = rest
	queue_redraw()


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
	if burst > 0:
		draw_set_transform(hand-FOOT+Vector2(107,-112))
		for i in 3:
			var d := Vector2.RIGHT.rotated((i-1)*.74-.58)
			var start := d*(32.0+(1.0-burst)*74)
			draw_line(start,start+d*(65*burst),INK,18*burst,true)
			draw_line(start,start+d*(59*burst),Color.WHITE,9*burst,true)


func _draw_hand(elbow: Vector2) -> void:
	_part(CUFF,ELBOW-Vector2(1490,586),elbow,angles.y)
	if snap_weight > .42 and snap_age < SNAP_SECONDS*.27:
		_part(PINCH,Vector2(61,151),hand,angles.z)
	else:
		_part(FINGERS,WRIST-Vector2(1560,460),hand,angles.z)
