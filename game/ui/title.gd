extends Control

const LEVEL_SELECT_SCENE := "res://game/ui/LevelSelect.tscn"
const SETTINGS_SCENE := "res://game/ui/SettingsScreen.tscn"
const CREDITS_SCENE := "res://game/ui/CreditsScreen.tscn"
const FADE_DURATION := 0.18

const COLOR_BG_DARK := Color("#211a1d")
const TITLE_DINER = preload("res://game/ui/title_diner.gd")
const UI = preload("res://game/ui/style.gd")
const SPARK_COLORS := [Color("#ffd36e"), Color("#fff0ca"), Color("#ef9167")]

@onready var play_button: Button = $MarqueePanel/ButtonStack/PlayButton
@onready var wardrobe_button: Button = $MarqueePanel/ButtonStack/WardrobeButton
@onready var pot_button: Button = $MarqueePanel/ButtonStack/PotButton
@onready var settings_button: Button = $MarqueePanel/ButtonStack/SettingsButton
@onready var credits_button: Button = $MarqueePanel/ButtonStack/CreditsButton
@onready var quit_button: Button = $MarqueePanel/ButtonStack/QuitButton
@onready var reset_button: Button = $ResetButton
@onready var reset_modal: Control = $ModalHost
@onready var fade_overlay: ColorRect = $FadeOverlay

var buttons: Array[Button] = []
var starting := false
var from_opening := false
var reduced_opening := false
var motion_time := 0.0
var effects := Node2D.new()
var dust: Array[Vector2] = []
var sparks: Array[Dictionary] = []
var reset_cancel: Button
var reset_message: Label

@onready var accent: ColorRect = $MarqueePanel/TitleBanner/AccentStripe


func _ready() -> void:
	Session.running = false
	# Compensate for Display autoload's legacy 990x540 transform so this 1920x1080
	# Main Menu renders 1:1 without changing global viewport settings.
	position = Display.FRAME.position
	scale = Vector2.ONE / Display.ART_SCALE
	Audio.play_title_music()
	var vignette := TITLE_DINER.new()
	add_child(vignette)
	move_child(vignette, $DimOverlay.get_index())

	add_child(effects)
	move_child(effects, fade_overlay.get_index())
	effects.draw.connect(_draw_effects)
	for index in 28:
		dust.append(Vector2(randf_range(780.0, 1890.0), randf_range(60.0, 1040.0)))

	buttons = [play_button, wardrobe_button, pot_button, settings_button, credits_button, quit_button]
	for button in buttons:
		button.modulate.a = 0.0
		button.mouse_entered.connect(_emit_sparks.bind(button, 4))
		button.button_down.connect(_emit_sparks.bind(button, 9))

	play_button.pressed.connect(_navigate_to.bind(LEVEL_SELECT_SCENE))
	wardrobe_button.pressed.connect(_navigate_to.bind("res://game/ui/Wardrobe.tscn"))
	pot_button.pressed.connect(_navigate_to.bind("res://game/ui/MysteryPot.tscn"))
	settings_button.pressed.connect(_navigate_to.bind(SETTINGS_SCENE))
	credits_button.pressed.connect(_navigate_to.bind(CREDITS_SCENE))
	quit_button.pressed.connect(_on_quit_pressed)
	reset_button.pressed.connect(_open_reset)
	_build_reset_dialog()

	if from_opening:
		_reveal_menu()
	else:
		play_button.grab_focus()
		_fade_in()


func _reveal_menu() -> void:
	var sweep := preload("res://game/ui/opening/sweep.gd").new()
	sweep.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sweep.reduced = reduced_opening
	add_child(sweep)
	sweep.seek(1.0)
	fade_overlay.color.a = 0
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var reveal := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	reveal.tween_method(sweep.seek,1.0,2.0,.46)
	await reveal.finished
	sweep.queue_free()
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_button.grab_focus()


func _fade_in() -> void:
	fade_overlay.color = Color(COLOR_BG_DARK.r, COLOR_BG_DARK.g, COLOR_BG_DARK.b, 1.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(fade_overlay, "color:a", 0.0, FADE_DURATION)



func _process(delta: float) -> void:
	motion_time += delta
	var blend := 1.0 - exp(-19.0 * delta)
	for index in buttons.size():
		var button := buttons[index]
		var entry := clampf((motion_time - 0.045 * index) / 0.28, 0.0, 1.0)
		var settle := 1.0 - pow(1.0 - entry, 3.0)
		var wave := sin(motion_time * 2.25 - index * 0.8)
		var active := not starting and (button.is_hovered() or button.has_focus())
		var pressed := button.button_pressed
		var target := Vector2(1.016, 1.055) if active else Vector2.ONE
		if pressed:
			target = Vector2(0.98, 0.92)
		button.pivot_offset = button.size * 0.5
		button.scale = button.scale.lerp(target * (0.94 + 0.06 * settle), blend)
		button.rotation = lerpf(button.rotation, wave * (0.009 if active else 0.004), blend)
		button.modulate.a = settle
		var highlight := button.get_node("HoverHighlight") as ColorRect
		var glow := 0.0 if pressed or not active else 0.73 + 0.17 * wave
		highlight.modulate.a = lerpf(highlight.modulate.a, glow, blend)

	accent.size.x = roundf(74.0 + sin(motion_time * 2.0) * 12.0)
	for index in range(sparks.size() - 1, -1, -1):
		var spark := sparks[index]
		spark.remaining -= delta
		if spark.remaining <= 0.0:
			sparks.remove_at(index)
			continue
		spark.position += spark.velocity * delta
		spark.velocity.y += 85.0 * delta
	effects.queue_redraw()


func _emit_sparks(button: Button, count: int) -> void:
	if starting or button.disabled:
		return
	var button_to_effects := effects.global_transform.affine_inverse() * button.get_global_transform()
	for index in count:
		var side := -1.0 if index % 2 == 0 else 1.0
		var edge := Vector2(0.0 if side < 0.0 else button.size.x, randf_range(14.0, button.size.y - 14.0))
		var lifetime := randf_range(0.22, 0.46)
		sparks.append({
			"position": button_to_effects * edge,
			"velocity": Vector2(side * randf_range(30.0, 100.0), randf_range(-68.0, 28.0)),
			"remaining": lifetime,
			"lifetime": lifetime,
			"color": SPARK_COLORS[index % SPARK_COLORS.size()],
		})


func _draw_effects() -> void:
	for index in dust.size():
		var point := dust[index]
		point.x += sin(motion_time * 0.6 + index * 1.7) * 14.0
		point.y = 60.0 + fposmod(point.y - 60.0 - motion_time * (7.0 + index % 5), 980.0)
		var pulse := 0.5 + 0.5 * sin(motion_time * 1.35 + index * 2.4)
		var fade := minf(1.0, minf(point.y - 60.0, 1040.0 - point.y) / 40.0)
		var color := Color(SPARK_COLORS[index % SPARK_COLORS.size()], pulse * fade * 0.36)
		var pixel := point.snapped(Vector2(3, 3))
		effects.draw_rect(Rect2(pixel, Vector2(3, 3)), color)
		if index % 6 == 0:
			effects.draw_rect(Rect2(pixel + Vector2(-3, 0), Vector2(9, 3)), color)
			effects.draw_rect(Rect2(pixel + Vector2(0, -3), Vector2(3, 9)), color)

	for spark in sparks:
		var pixel: Vector2 = spark.position.snapped(Vector2(3, 3))
		var color := Color(spark.color, spark.remaining / spark.lifetime)
		effects.draw_rect(Rect2(pixel, Vector2(6, 6)), color)


func _navigate_to(scene_path: String) -> void:
	if starting or reset_modal.visible:
		return
	starting = true
	Audio.cue("tap")
	for button in buttons:
		button.disabled = true
	reset_button.disabled = true
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(fade_overlay, "color:a", 1.0, FADE_DURATION)
	await tween.finished
	get_tree().change_scene_to_file(scene_path)


func _on_quit_pressed() -> void:
	if starting or reset_modal.visible:
		return
	starting = true
	$MenuExit.finish()
	Audio.cue("tap")


func _build_reset_dialog() -> void:
	var shade := ColorRect.new()
	shade.color = Color("#211a1db8")
	UI.place(shade, reset_modal, Rect2(Vector2.ZERO, Display.DESIGN_SIZE))
	var panel := UI.panel(reset_modal, Rect2(605, 394, 710, 292), UI.CREAM, UI.INK)
	var heading := UI.label(panel, "Reset progress?", Rect2(32, 23, 646, 55), 42, UI.INK)
	heading.theme_type_variation = &"H2Label"
	reset_message = UI.label(panel, "", Rect2(32, 92, 646, 83), 28, UI.INK)
	reset_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reset_cancel = UI.button(panel, "Cancel", Rect2(32, 205, 310, 58), _close_reset)
	reset_cancel.name = "CancelReset"
	reset_cancel.add_theme_font_size_override("font_size", 26)
	var confirm := UI.button(panel, "Reset progress", Rect2(368, 205, 310, 58), _confirm_reset)
	confirm.name = "ConfirmReset"
	confirm.add_theme_font_size_override("font_size", 26)


func _open_reset() -> void:
	if starting or reset_modal.visible:
		return
	Audio.cue("tap")
	for button in buttons:
		button.disabled = true
	reset_button.disabled = true
	reset_message.text = "Clear unlocked levels, stars, Petot, skins, and achievements?"
	reset_modal.show()
	reset_cancel.grab_focus()


func _close_reset() -> void:
	Audio.cue("tap")
	reset_modal.hide()
	for button in buttons:
		button.disabled = false
	reset_button.disabled = false
	reset_button.grab_focus()


func _confirm_reset() -> void:
	if not reset_modal.visible:
		return
	if Session.reset_progress() == OK:
		_close_reset()
	else:
		reset_message.text = "The game couldn't save the reset. Your progress is still here."


func _unhandled_input(event: InputEvent) -> void:
	if reset_modal.visible and event.is_action_pressed("ui_cancel"):
		_close_reset()
		get_viewport().set_input_as_handled()
