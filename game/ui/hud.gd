extends Control

const UI = preload("res://game/ui/style.gd")
var cards: Array[Panel] = []
var tickets: Array = []
var guide: Label
var hand_label: Label
var hand_icon: TextureRect
var prompt: Label
var prompt_bg: Panel
var banner: Label
var banner_time := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 3:
		var card := UI.panel(self, Rect2(12+i*148, 7, 142, 55), UI.DARK, UI.AMBER if i == 0 else UI.TEAL)
		cards.append(card)
		UI.texture(card, null, Rect2(4,8,36,38)).name = "Icon"
		UI.label(card,"",Rect2(42,2,95,19),12,UI.AMBER).name = "Time"
		UI.label(card,"",Rect2(42,21,98,22),14).name = "Dish"
		var bar := ProgressBar.new()
		bar.name = "Patience"
		bar.show_percentage = false
		UI.place(bar,card,Rect2(5,45,132,6))
	var strip := UI.panel(self,Rect2(12,66,561,28),UI.DARK,UI.TEAL)
	guide = UI.label(strip,"",Rect2(9,0,545,28),14)
	var hand := UI.panel(self,Rect2(775,8,204,56),UI.DARK,UI.TEAL)
	hand_label = UI.label(hand,"",Rect2(9,2,144,51),15)
	hand_icon = UI.texture(hand,null,Rect2(151,7,46,40))
	prompt_bg = UI.panel(self,Rect2(0,0,240,34),UI.DARK,UI.AMBER)
	prompt = UI.label(prompt_bg,"",Rect2(8,0,224,34),15)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner = UI.label(self,"",Rect2(459,8,310,52),15,UI.CREAM)
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_constant_override("outline_size",5)
	Session.orders_changed.connect(sync)
	Session.notice.connect(announce)
	sync()

func sync() -> void:
	tickets = Session.orders.snapshot()
	for i in cards.size():
		cards[i].visible = i < tickets.size()
		if cards[i].visible:
			cards[i].get_node("Dish").text = tickets[i].dish
			cards[i].get_node("Icon").texture = UI.dish_icon(tickets[i].dish)
	hand_label.text = "Hands empty"
	hand_icon.texture = null
	if not Session.hand.is_empty():
		hand_label.text = "%s\n#%02d  %s" % ["Carrying" if Session.hand.quality else "Poor quality", Session.hand.order, Session.hand.dish]
		hand_icon.texture = UI.dish_icon(Session.hand.dish)

func _process(delta: float) -> void:
	for i in mini(tickets.size(),cards.size()):
		var ticket: Dictionary = tickets[i]
		var urgent: bool = ticket.left <= Session.patience_seconds * 0.25
		cards[i].get_node("Time").text = "%s#%02d  %ds" % ["! " if urgent else "",ticket.id,ceili(ticket.left)]
		var bar: ProgressBar = cards[i].get_node("Patience")
		bar.value = 100.0*ticket.left/Session.patience_seconds
		bar.modulate = Color.SALMON if urgent else UI.MUTED
	banner_time = maxf(0,banner_time-delta)
	banner.modulate.a = minf(1,banner_time*3)

func update_guide(diner, in_kitchen: bool, cooking: bool, touch: bool) -> void:
	var action := "USE" if touch else "E"
	guide.text = "Goal: %d/%d correct    |    %d/%d customers finished" % [diner.correct,diner.TARGET,diner.resolved_count(),diner.MENU.size()]
	if diner.resolved_count() == 0:
		if Session.current().is_empty():
			guide.text = "First burger: wait at the till and press %s to take the order." % action
		elif not Session.hand.is_empty():
			guide.text = "Carry the burger through the north doorway." if in_kitchen else "Find customer #01 by the counter and press %s to serve." % action
		elif in_kitchen:
			guide.text = "Walk to the upper-left grill and press %s." % action
		else:
			guide.text = "Stand on the glowing strip at the bottom of the diner."
	guide.get_parent().visible = Session.running and not cooking

func show_results(diner, retry: Callable) -> void:
	var veil := ColorRect.new()
	veil.color = Color("#14211fe6")
	UI.place(veil,self,Display.FRAME)
	veil.modulate.a = 0
	veil.create_tween().tween_property(veil,"modulate:a",1.0,0.65)
	var paper := UI.panel(veil,Rect2(Display.FRAME.size/2-Vector2(184,143),Vector2(368,286)),UI.PAPER,UI.AMBER)
	UI.label(paper,"Shift complete",Rect2(24,14,320,40),27,UI.INK)
	UI.label(paper,"Goal reached!" if diner.correct >= diner.TARGET else "Goal: serve five correctly",Rect2(25,58,320,30),18,UI.INK)
	var totals := ["Correct orders     %d" % diner.correct,"Poor quality          %d" % diner.poor,"Expired                 %d" % diner.expired]
	for i in totals.size():
		UI.label(paper,totals[i],Rect2(25,99+i*32,320,30),18,UI.INK)
	UI.button(paper,"Retry Shift",Rect2(25,216,318,46),retry).grab_focus()

func hint(value: String, point: Vector2) -> void:
	prompt_bg.visible = not value.is_empty()
	if value.is_empty():
		return
	prompt.text = value
	var width := prompt.get_theme_font("font").get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+26
	prompt_bg.size.x = width
	prompt.size.x = width-16
	prompt_bg.position = Vector2(clampf(point.x-width/2,7,983-width),clampf(point.y-130,40,494))

func announce(message: String) -> void:
	banner.text = message
	banner_time = 3.5
	UI.appear(banner)
