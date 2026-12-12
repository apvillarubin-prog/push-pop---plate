extends RefCounted

const SHEETS = preload("res://game/world/customer_sheets.gd").SHEETS
const PUNCH = preload("res://assets/characters/diner_cast/customer-14.png")
const ROWS := [
	[&"idle", 8, 8], [&"walk_up", 8, 10], [&"walk_right", 8, 10],
	[&"walk_left", 8, 10], [&"walk_down", 8, 10],
	[&"happy", 12, 9], [&"angry", 12, 9],
	[&"seat_right", 4, 4], [&"seat_left", 4, 4],
]
const HEIGHT := 60.0
const REST_ANIMATIONS := [&"idle", &"seat_right", &"seat_left"]
const BLINK_FRAMES := {
	"customer1.png": [6, 3, 3],
	"customer7.png": [3, 2, 2],
	"customer-11.png": [4, 2, 1],
}
static var frames_by_texture: Dictionary = {}
static var rest_frames_by_texture: Dictionary = {}
static var blink_random := RandomNumberGenerator.new()

static func regular_cast() -> Array:
	var cast := SHEETS.keys()
	cast.erase(PUNCH)
	cast.shuffle()
	return cast

static func assign(sprite: AnimatedSprite2D, atlas: Texture2D) -> void:
	sprite.sprite_frames = _with_spaced_blinks(atlas)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var height := atlas.get_height() / float(ROWS.size())
	sprite.scale = Vector2.ONE * HEIGHT / height
	sprite.offset.y = -height * 0.5
	if not sprite.has_meta(&"loops_before_blink"):
		sprite.animation_looped.connect(_on_animation_looped.bind(sprite))
	sprite.set_meta(&"loops_before_blink", blink_random.randi_range(2, 5))
	sprite.play(&"idle")

static func _with_spaced_blinks(atlas: Texture2D) -> SpriteFrames:
	if rest_frames_by_texture.has(atlas):
		return rest_frames_by_texture[atlas]
	var source := animations(atlas)
	var result := source.duplicate() as SpriteFrames
	var blink_frames: Array = BLINK_FRAMES.get(atlas.resource_path.get_file(), [4, 2, 2])
	for i in REST_ANIMATIONS.size():
		var rest: StringName = REST_ANIMATIONS[i]
		var blink := StringName(str(rest) + "_blink")
		var closed: int = blink_frames[i]
		result.add_animation(blink)
		result.set_animation_speed(blink, source.get_animation_speed(rest))
		for frame in source.get_frame_count(rest):
			result.add_frame(blink, source.get_frame_texture(rest, frame))
		# The quiet loop uses a neighboring open pose for the closed-eye frame.
		var open := (closed + 1) % source.get_frame_count(rest)
		result.set_frame(rest, closed, source.get_frame_texture(rest, open))
	rest_frames_by_texture[atlas] = result
	return result

static func _on_animation_looped(sprite: AnimatedSprite2D) -> void:
	var name := str(sprite.animation)
	if name.ends_with("_blink"):
		sprite.play(StringName(name.trim_suffix("_blink")))
	elif sprite.animation in REST_ANIMATIONS:
		var loops: int = sprite.get_meta(&"loops_before_blink")
		if loops > 1:
			sprite.set_meta(&"loops_before_blink", loops - 1)
		else:
			sprite.set_meta(&"loops_before_blink", blink_random.randi_range(2, 5))
			sprite.play(StringName(name + "_blink"))

static func animations(atlas: Texture2D) -> SpriteFrames:
	if frames_by_texture.has(atlas):
		return frames_by_texture[atlas]
	var result := SpriteFrames.new()
	result.remove_animation(&"default")
	var height := atlas.get_height() / float(ROWS.size())
	for row in ROWS.size():
		var anim: StringName = ROWS[row][0]
		var width := atlas.get_width() / float(SHEETS[atlas][row])
		result.add_animation(anim)
		result.set_animation_speed(anim, ROWS[row][2])
		result.set_animation_loop(anim, anim != &"happy" and anim != &"angry")
		for col in ROWS[row][1]:
			var frame := AtlasTexture.new()
			frame.atlas = atlas
			var start := Vector2(col * width, row * height).round()
			var end := Vector2((col + 1) * width, (row + 1) * height).round()
			frame.region = Rect2(start, end - start)
			frame.filter_clip = true
			result.add_frame(anim, frame)
	frames_by_texture[atlas] = result
	return result
