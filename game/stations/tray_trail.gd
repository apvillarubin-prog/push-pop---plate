extends Control

signal closed
signal completed

const UI = preload("res://game/ui/style.gd")
const MENU_THEME = preload("res://game/ui/main_menu_theme.tres")
const BOLD = preload("res://assets/fonts/PixelifySans-Bold.ttf")
const FLOOR = preload("res://assets/sprites/ui/tray_floor.png")
const TABLE = preload("res://assets/furniture/table_l1.png")
const CLOSE = preload("res://assets/sprites/ui/icon_close.svg")
const CELL := 128
const BOARD_SIZE := Vector2(512, 512)
const RAIL := Color("#4a4246")
const PATH_EDGE := Color("#2d3630")
const PATH_FILL := Color("#81c5a4")
const ACTIVE_GLOW := Color("#ffd9663d")
const ACTIVE_BORDER := Color("#ffe07d")
const ACTIVE_HALO := Color("#ffe07d55")
const ACTIVE_EDGE := Color("#2f5745")
const ACTIVE_FILL := Color("#9cf5c8")
const ACTIVE_ARROW := Color("#fff4b8")
const NO_CELL := Vector2i(-1, -1)

var puzzle := NativeTrayTrail.new()
var ticket: Dictionary
var still_current: Callable
var chef_tint := Color.WHITE
var chef_art: Texture2D
var guest_art: Texture2D
var food_art: Texture2D
var board: Control
var patience: Label
var plate: TextureRect
var tiles: Array
var slide_tween: Tween
var delivery_tween: Tween
var moving_id := -1
var slide_offset := Vector2.ZERO
var drag_cell := NO_CELL
var drag_finger := -1
var busy := false
var active := true


func setup(order: Dictionary, chef_sprite: AnimatedSprite2D, guest_sprite: AnimatedSprite2D,
		validate: Callable, first_delivery: bool) -> bool:
	ticket = order
	still_current = validate
	chef_tint = chef_sprite.modulate
	chef_art = chef_sprite.sprite_frames.get_frame_texture(&"idle", 0)
	guest_art = guest_sprite.sprite_frames.get_frame_texture(&"idle", 0)
	food_art = UI.dish_icon(ticket.dish)
	var layout := int(ticket.id) - 1
	if Session.current_day == 5 and first_delivery:
		layout &= ~3 # Use the four-slide preset, even if an earlier ticket expired.
	return puzzle.setup(layout, Session.current_day)


func _ready() -> void:
	scale = Vector2.ONE / Display.ART_SCALE
	size = Display.DESIGN_SIZE
	theme = MENU_THEME
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var veil := ColorRect.new()
	veil.color = Color("#211a1db8")
	UI.place(veil, self, Rect2(Vector2.ZERO, size))

	var shadow := Panel.new()
	shadow.theme_type_variation = &"MarqueeShadow"
	UI.place(shadow, self, Rect2(524, 102, 880, 872))
	var frame := Panel.new()
	frame.theme_type_variation = &"MarqueePanel"
	UI.place(frame, self, Rect2(520, 94, 880, 872))

	var header := UI.panel(frame, Rect2(20, 20, 840, 124), RAIL, UI.INK)
	var title := UI.label(header, "Tray Trail", Rect2(26, 9, 480, 62), 48)
	title.add_theme_font_override("font", BOLD)
	UI.label(header, "Slide tiles to link an arrow path from the chef to the table.",
		Rect2(28, 72, 700, 36), 24)
	var timer := UI.panel(header, Rect2(533, 18, 216, 48), UI.CREAM, UI.INK)
	patience = UI.apply_numeral_font(UI.label(timer, "", Rect2(0, 0, 216, 48), 22, UI.INK))
	patience.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var close := Button.new()
	close.theme_type_variation = &"SecondaryButton"
	close.tooltip_text = "Close (Esc)"
	close.accessibility_name = "Close Tray Trail"
	close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close.pressed.connect(dismiss)
	UI.place(close, header, Rect2(766, 18, 54, 54))
	UI.texture(close, CLOSE, Rect2(12, 12, 30, 30))

	UI.panel(frame, Rect2(168, 171, 544, 544), RAIL, UI.INK)
	board = Control.new()
	board.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	board.draw.connect(_draw_board)
	board.gui_input.connect(_board_input)
	tiles = puzzle.tiles()
	UI.place(board, frame, Rect2(Vector2(184, 187), BOARD_SIZE))

	var footer := UI.panel(frame, Rect2(168, 744, 544, 76), UI.PAPER, UI.INK)
	UI.texture(footer, food_art, Rect2(18, 10, 56, 56))
	UI.apply_numeral_font(UI.label(footer, "#%02d   •   %s" % [ticket.id, ticket.dish], Rect2(92, 0, 426, 76), 28, UI.INK))
	plate = UI.texture(board, food_art, Rect2(0, 0, 52, 52))
	plate.hide()
	_process(0.0)
	UI.appear(self)


func _process(_delta: float) -> void:
	if not active:
		return
	if not still_current.call():
		dismiss()
		return
	patience.text = "PATIENCE %ds" % ceili(float(ticket.left))
	patience.add_theme_color_override("font_color", Color("#b33336") if ticket.left < 10 else UI.INK)


func _input(event: InputEvent) -> void:
	if active and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		dismiss()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		dismiss()


func dismiss() -> void:
	if not active:
		return
	active = false
	if slide_tween:
		slide_tween.kill()
	if delivery_tween:
		delivery_tween.kill()
	hide()
	closed.emit()
	queue_free()


func _board_input(event: InputEvent) -> void:
	if busy or not active:
		return
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin_drag(event.position)
		else:
			_end_drag()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_drag_toward_hole(event.position)
	elif event is InputEventScreenTouch:
		if event.pressed and drag_finger == -1:
			drag_finger = event.index
			_begin_drag(event.position)
		elif not event.pressed and event.index == drag_finger:
			drag_finger = -1
			if event.canceled:
				drag_cell = NO_CELL
			else:
				_end_drag()
	elif event is InputEventScreenDrag and event.index == drag_finger:
		_drag_toward_hole(event.position)


func _begin_drag(point: Vector2) -> void:
	var cell := Vector2i((point / CELL).floor())
	drag_cell = cell if cell.distance_squared_to(puzzle.empty_cell()) == 1 else NO_CELL


func _end_drag() -> void:
	var cell := drag_cell
	drag_cell = NO_CELL
	if cell != NO_CELL:
		_slide(cell)


func _drag_toward_hole(point: Vector2) -> void:
	if drag_cell != NO_CELL and Rect2(Vector2(puzzle.empty_cell()) * CELL, Vector2.ONE * CELL).has_point(point):
		drag_finger = -1
		_end_drag()


func _slide(cell: Vector2i) -> void:
	var destination := puzzle.empty_cell()
	if not puzzle.slide(cell):
		return
	busy = true
	Audio.cue("tile_slide")
	tiles = puzzle.tiles()
	for tile in tiles:
		if tile.cell == destination:
			moving_id = tile.id
			break
	_slide_frame(Vector2(cell) - Vector2(destination))
	slide_tween = create_tween()
	slide_tween.tween_method(_slide_frame, Vector2(cell) - Vector2(destination), Vector2.ZERO, 0.15)
	slide_tween.finished.connect(_slide_finished)


func _slide_frame(offset: Vector2) -> void:
	slide_offset = (offset * CELL).round()
	board.queue_redraw()


func _slide_finished() -> void:
	Audio.cue("tile_settle")
	moving_id = -1
	board.queue_redraw()
	var route := puzzle.solved_route()
	if route.is_empty():
		busy = false
		return
	plate.position = _plate_position(route[0])
	plate.show()
	delivery_tween = create_tween()
	for i in range(1, route.size()):
		delivery_tween.tween_property(plate, "position", _plate_position(route[i]), 0.16)
	delivery_tween.finished.connect(finish_delivery)


func _plate_position(cell: Vector2) -> Vector2:
	return cell * CELL + Vector2.ONE * CELL / 2.0 - plate.size / 2.0


func finish_delivery() -> void:
	if active and still_current.call():
		completed.emit()
	else:
		dismiss()


func _draw_board() -> void:
	board.draw_rect(Rect2(Vector2.ZERO, BOARD_SIZE), UI.INK)
	var hole := Vector2(puzzle.empty_cell()) * CELL
	board.draw_rect(Rect2(hole + Vector2(8, 8), Vector2(112, 112)), RAIL, false, 4)
	var connected: Dictionary = {}
	for cell in puzzle.connected_cells():
		connected[Vector2i(cell)] = true
	var moving_tile: Dictionary = {}
	for tile in tiles:
		if tile.id == moving_id:
			moving_tile = tile
		else:
			_draw_tile(tile, Vector2.ZERO, connected.has(tile.cell))
	if not moving_tile.is_empty():
		_draw_tile(moving_tile, slide_offset, connected.has(moving_tile.cell))


func _draw_tile(tile: Dictionary, offset: Vector2, is_connected: bool) -> void:
	var origin := Vector2(tile.cell) * CELL + offset
	var center := origin + Vector2.ONE * CELL / 2.0
	board.draw_texture_rect(FLOOR, Rect2(origin, Vector2.ONE * CELL), false)
	if is_connected:
		board.draw_rect(Rect2(origin + Vector2(3, 3), Vector2.ONE * (CELL - 6)), ACTIVE_GLOW)
		board.draw_rect(Rect2(origin + Vector2(3, 3), Vector2.ONE * (CELL - 6)), ACTIVE_BORDER, false, 4)
	var incoming := Vector2(tile.incoming)
	var outgoing := Vector2(tile.outgoing)
	if is_connected:
		for direction in [incoming, outgoing]:
			if direction != Vector2.ZERO:
				_draw_path_leg(center, direction, 34, ACTIVE_HALO)
	var edge_color := ACTIVE_EDGE if is_connected else PATH_EDGE
	var fill_color := ACTIVE_FILL if is_connected else PATH_FILL
	for direction in [incoming, outgoing]:
		if direction != Vector2.ZERO:
			_draw_path_leg(center, direction, 28, edge_color)
	for direction in [incoming, outgoing]:
		if direction != Vector2.ZERO:
			_draw_path_leg(center, direction, 16, fill_color)
	if outgoing != Vector2.ZERO:
		var arrow := center + outgoing * 48
		var across := outgoing.orthogonal()
		var arrow_color := ACTIVE_ARROW if is_connected else UI.CREAM
		for pixel in range(3):
			var middle := arrow + outgoing * pixel * 4
			var extent := Vector2.ONE * 2 + across.abs() * (2 - pixel) * 4
			board.draw_rect(Rect2(middle - extent, extent * 2), arrow_color)
	match tile.kind:
		"chef":
			_draw_actor(chef_art, center, 88, chef_tint)
		"customer":
			_draw_actor(TABLE, center + Vector2(0, 11), 90)
			_draw_actor(guest_art, center - Vector2(0, 18), 84)


func _draw_path_leg(center: Vector2, direction: Vector2, width: int, color: Color) -> void:
	var half := direction.orthogonal().abs() * width / 2.0
	var tail := center - direction * width / 2.0
	var edge := center + direction * CELL / 2.0
	board.draw_rect(Rect2(tail - half, edge - tail + half * 2).abs(), color)


func _draw_actor(texture: Texture2D, center: Vector2, span: float, tint := Color.WHITE) -> void:
	var dimensions := texture.get_size()
	var fit := dimensions * span / maxf(dimensions.x, dimensions.y)
	board.draw_texture_rect(texture, Rect2(center - fit / 2.0, fit), false, tint)
