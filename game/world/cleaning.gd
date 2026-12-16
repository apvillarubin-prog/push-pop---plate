extends Node2D

signal spill_spawned

const ALERT := "The restaurant is starting to get dirty! Equip your scanner [1] and press [Q] to find the source."
const COLORS := [Color("#ff626e"), Color("#ffc45f"), Color("#62e9ff")]
# Visible spill, interaction point, and optional bend from the center aisle.
const AISLE := Vector2(495, 267)
const RETRY_DELAY := 5.0
const SPOT_POINTS := 25
const COMPLETION_BONUS := 75
const CLEAN_REACH := 52.0
const MIN_SPOTS := 3
const MAX_SPOTS_BY_DAY := [3, 3, 4, 5, 6, 6]
const PARENT_LAYOUTS := [
	[[-1, 0, 0]],
	[[-1, 0, 0, 1], [-1, 0, 0, 0]],
	[[-1, 0, 0, 1, 2], [-1, 0, 0, 0, 1]],
	[[-1, 0, 0, 1, 1, 2], [-1, 0, 0, 0, 2, 3], [-1, 0, 0, 1, 2, 2]],
]
const SCAN_DIM := Color(0.02, 0.04, 0.09, 0.72)
const RESIDUE_OPACITY := 0.22

@export_range(0.0, 60.0) var mess_grace_seconds := 10.0
@export_range(0.1, 30.0) var mess_drain_interval := 3.0
@export_range(1, 100) var mess_drain_points := 1
const LOCATIONS := [
	[Vector2(675, 186), Vector2(675, 244)],
	[Vector2(885, 186), Vector2(885, 244)],
	[Vector2(885, 330), Vector2(790, 330)],
	[Vector2(99, 332), Vector2(196, 332), Vector2(196, 267)],
	[Vector2(587, 374), Vector2(588, 326)],
	[Vector2(294, 268), Vector2(294, 268)],
	[Vector2(765, 262), Vector2(765, 262)],
	[Vector2(752, 425), Vector2(752, 425), Vector2(752, 267)],
	[Vector2(244, 423), Vector2(244, 423), Vector2(244, 267)],
	[Vector2(384, 311), Vector2(384, 311)],
]

var chef: CharacterBody2D
var tree: NativeCleaningTree
var spots: Array = []
var parents: Array = []
var event_in := randf_range(22.0, 38.0)
var scan_left := 0.0
var until_drain := 0.0
var message := ""
var message_left := 0.0
var wipe_left := 0.0
var wipe_position := Vector2.ZERO


func tick(delta: float, in_kitchen := false) -> void:
	Session.scanner_cooldown = maxf(0.0, Session.scanner_cooldown - delta)
	message_left = maxf(0.0, message_left - delta)
	scan_left = maxf(0.0, scan_left - delta)
	wipe_left = maxf(0.0, wipe_left - delta)
	if tree != null:
		until_drain -= delta
		if until_drain <= 0.0:
			var intervals := 1 + floori(-until_drain / mess_drain_interval)
			until_drain += intervals * mess_drain_interval
			Session.reduce_satisfaction(intervals * mess_drain_points)
	elif Session.next_id > 1:
		event_in -= delta
		if event_in <= 0.0 and not in_kitchen:
			_start_event()
	queue_redraw()


func _start_event() -> void:
	var choices := LOCATIONS.filter(location_reachable)

	var limit := mini(choices.size(), MAX_SPOTS_BY_DAY[Session.current_day])
	if limit < MIN_SPOTS:
		event_in = RETRY_DELAY
		return
	choices.shuffle()
	var count := randi_range(MIN_SPOTS, limit)
	parents = PARENT_LAYOUTS[count - MIN_SPOTS].pick_random()
	spots = choices.slice(0, count)
	tree = NativeCleaningTree.new()
	until_drain = mess_grace_seconds + mess_drain_interval
	for parent in parents:
		tree.add_spot(parent)
	_show(ALERT, 7.0)
	spill_spawned.emit()


func route_to(location: Array) -> PackedVector2Array:
	var diner := get_parent() as Node2D
	var route := PackedVector2Array([diner.get_node("Entrance").position, AISLE])
	if location.size() > 2:
		route.append(location[2])
	route.append(location[1])
	return route


func location_reachable(location: Array) -> bool:
	var diner := get_parent() as Node2D
	var solids := diner.get_node("Solids") as StaticBody2D
	var feet := chef.get_node("Feet") as CollisionShape2D
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = feet.shape
	query.collision_mask = solids.collision_layer & chef.collision_mask
	if query.collision_mask == 0:
		return false
	query.margin = 0.5
	var space := get_world_2d().direct_space_state
	var route := route_to(location)
	var feet_offset := chef.global_transform.affine_inverse() * feet.global_transform
	for index in route.size():
		var pose := chef.global_transform
		pose.origin = diner.to_global(route[index])
		query.transform = pose * feet_offset
		query.motion = Vector2.ZERO
		if not space.intersect_shape(query, 1).is_empty():
			return false
		if index + 1 < route.size():
			query.motion = diner.to_global(route[index + 1]) - pose.origin
			if space.cast_motion(query)[0] < 1.0:
				return false
	return true


func scan(in_kitchen: bool) -> void:
	if in_kitchen:
		_show("Scan for dirt in the diner.", 2.0)
		return
	if Session.scanner_cooldown > 0.0:
		return
	Session.scanner_cooldown = Session.SCANNER_RECHARGE_SECONDS
	if tree == null:
		_show("No dirt detected", 2.0)
		return
	message_left = 0.0
	scan_left = 3.0
	Audio.cue("tap")
	queue_redraw()


func hint_at(point: Vector2, in_kitchen: bool, touch := false) -> String:
	if message_left > 0.0:
		return message
	if not in_kitchen and _nearby(point) >= 0:
		return "E   Clean spill"
	if tree and not in_kitchen and Session.selected_slot == Session.SCANNER_SLOT:
		if touch:
			return "Tap the scanner to reveal spills."
		return "Press [Q] to scan the diner for spills."
	return ""


func interact(point: Vector2) -> bool:
	var id := _nearby(point)
	if id < 0:
		return false
	if not tree.clean(id):
		_show("Clean the smaller spill connected to this one first.", 3.5)
		Audio.cue("error")
		return true
	wipe_position = spots[id][0]
	wipe_left = 0.32
	message_left = 0.0
	Audio.cue("topping_tap")
	var complete := tree.complete()
	var points := Session.award_cleaning_points(SPOT_POINTS + (COMPLETION_BONUS if complete else 0))
	if complete:
		tree = null
		scan_left = 0.0
		event_in = randf_range(48.0, 75.0)
		_show("Restaurant clean! +%d points" % points, 3.0)
	else:
		Session.notice.emit("Spill cleaned · +%d points" % points)
	Session.stats_changed.emit()
	queue_redraw()
	return true


func _nearby(point: Vector2) -> int:
	if not tree:
		return -1
	var nearest := -1
	var limit := CLEAN_REACH
	for id in spots.size():
		if not tree.is_dirty(id):
			continue
		var distance := point.distance_to(spots[id][1])
		if distance < limit:
			nearest = id
			limit = distance
	return nearest


func _show(value: String, seconds: float) -> void:
	message = value
	message_left = seconds


func _draw() -> void:
	if tree:
		var scanning := scan_left > 0.0
		var opacity := 1.0 if scanning else RESIDUE_OPACITY
		if scanning:
			draw_rect(Rect2(Vector2(-24, -24), Vector2(1038, 588)), SCAN_DIM)
			for id in range(1, spots.size()):
				if tree.is_dirty(id):
					draw_line(spots[id][0], spots[parents[id]][0], COLORS[tree.depth(id)], 1.5, true)
		for id in spots.size():
			if not tree.is_dirty(id):
				continue
			var point: Vector2 = spots[id][0]
			draw_circle(point, 7, Color(Color("#735148"), opacity))
			draw_circle(point + Vector2(5, -3), 4, Color(Color("#9a694f"), opacity))
			draw_circle(point + Vector2(-7, 4), 2, Color(Color("#735148"), opacity))
			if scanning:
				var depth := tree.depth(id)
				var color: Color = COLORS[depth]
				draw_arc(point, 13, 0, TAU, 24, color, 2, true)
				for mark in range(depth + 1):
					draw_circle(point + Vector2((mark - depth * 0.5) * 5, -18), 1.75, color)
	if wipe_left > 0.0:
		var progress := 1.0 - wipe_left / 0.32
		var origin := wipe_position + Vector2(lerpf(-13, 13, progress), 0)
		draw_line(origin - Vector2(4, 8), origin + Vector2(4, 8), Color(0.85, 1, 1, 1.0 - progress), 3, true)
