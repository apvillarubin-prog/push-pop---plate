extends Node2D

const WORDS := [preload("res://assets/title/push.png"),preload("res://assets/title/pop.png"),
	preload("res://assets/title/plate.png")]
const HOME := [Vector2(411,210),Vector2(411,356),Vector2(411,495)]
const FLY_IN := [Vector2(-385,-145),Vector2(280,-57),Vector2(-80,255)]
const PROMPT := preload("res://assets/title/prompt.png")
const TEAM := preload("res://assets/title/team.png")
const IMPACT := 3.5
var words: Array[Sprite2D] = []
var prompt: Sprite2D
var team: Sprite2D
var clock := 0.0
var pulse := 0.0
var accent := -1


func _sprite(tex: Texture2D, at: Vector2) -> Sprite2D:
	var item := Sprite2D.new()
	item.texture = tex
	item.position = at
	add_child(item)
	var shadow := Sprite2D.new()
	shadow.texture = tex
	shadow.self_modulate = Color(0,0,0,.63)
	shadow.position = Vector2(4,7)
	shadow.show_behind_parent = true
	item.add_child(shadow)
	return item


func _ready() -> void:
	for i in WORDS.size():
		words.append(_sprite(WORDS[i],HOME[i]))
	prompt = _sprite(PROMPT,Vector2(411,968))
	team = _sprite(TEAM,Vector2(1811,987))


func frame(intro: float, exit: float, delta: float, reduced: bool) -> void:
	clock += delta
	accent = -1
	for i in words.size():
		var item := words[i]
		var t := intro - IMPACT - i*.5
		var enter := 1.0 - smoothstep(-.19,.0,t)
		var leave := smoothstep(.24+i*.066,.65+i*.066,exit)
		var hit := sin(maxf(t,0)*24.0) * exp(-maxf(t,0)*10.0)
		item.modulate.a = (1.0 - enter*enter) * (1.0-leave)
		item.position = HOME[i]
		item.scale = Vector2(.974,1)
		if reduced:
			continue
		item.position += FLY_IN[i]*enter + Vector2(-750, (i-1)*148)*leave
		item.rotation = (.11 if i == 1 else -.095) * (enter+leave) + hit*.022
		item.scale *= Vector2(1+hit*.115,1-hit*.13) * (1.0+.54*enter+.11*hit)
		if t >= 0 and t < .26:
			accent = i
			pulse = t/.26
	var appear := smoothstep(5.05,5.47,intro)
	var lockup := smoothstep(5.2,5.79,intro)
	var beat := 0.0 if reduced else sin(clock*PI)
	prompt.position.y = 968 + (1-appear)*28 - 3*beat
	prompt.scale = Vector2(.245,.302)*(1.0+.009*beat+.075*sin(smoothstep(0,.16,exit)*PI))
	prompt.modulate.a = appear*(.94+.06*beat)*(1.0-smoothstep(.12,.35,exit))
	if exit > 0:
		prompt.self_modulate = Color("#ffcc4b")
	team.scale = Vector2.ONE * .437
	team.position.y = 987+28*(1.0-lockup)
	team.modulate.a = lockup*(1.0-smoothstep(.18,.52,exit))
	queue_redraw()


func _draw() -> void:
	if accent < 0:
		return
	for side in [-1,1]:
		for i in 3:
			var dir := Vector2(side,(i-1)*.58)
			var at: Vector2 = HOME[accent] + Vector2(side*230,0) + dir*(12+57*pulse)
			var tip := at + dir*54*(1.0-pulse)
			draw_line(at,tip,Color.BLACK,10*(1.0-pulse),true)
			draw_line(at,tip,Color("#ffefae"),5*(1.0-pulse),true)
