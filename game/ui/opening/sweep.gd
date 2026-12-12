extends Node2D

const TEAM := preload("res://assets/title/team.png")
var step := 0.0
var reduced := false


func seek(progress: float) -> void:
	step = progress
	queue_redraw()


func _draw() -> void:
	if reduced:
		draw_rect(Rect2(0,0,1920,1080),Color(.04,.02,.02,1-absf(step-1)))
		return
	# The cut to Title happens at step 1, with both edges offscreen.
	var x := 960.0 + (step-1.0)*2860.0
	draw_set_transform(Vector2(x,540),-.135)
	for stripe in [[1550,Color("#0c0808")],[1490,Color("#00bb00")],
			[1390,Color("#0c0808")],[1350,Color("#fac94d")],
			[1260,Color("#0c0808")],[1210,Color("#cc3b27")]]:
		var w: float = stripe[0]
		draw_rect(Rect2(-w,-1050,w*2,2100),stripe[1])
	for i in 18:
		var y := -645.0+i*75
		var length := 330+posmod(i*371,470)
		for side in [-1,1]:
			var p := Vector2(side*1220,y)
			draw_colored_polygon(PackedVector2Array([p,p+Vector2(-side*length,-28),p+Vector2(0,54)]),
				Color("#ad2b20"))
	draw_set_transform(Vector2(x,540),-.09+(step-1)*.46)
	draw_texture_rect(TEAM,Rect2(-178,-169,366,363),false,Color.BLACK)
	draw_texture_rect(TEAM,Rect2(-183,-181,366,363),false,Color("#ffcf50"))
