extends RefCounted

const CELL := Vector2i(32, 40)
const ATLASES := [
	preload("res://assets/characters/diner_cast/student.png"),
	preload("res://assets/characters/diner_cast/florist.png"),
	preload("res://assets/characters/diner_cast/cyclist.png"),
	preload("res://assets/characters/diner_cast/baker.png"),
	preload("res://assets/characters/diner_cast/grandparent.png"),
	preload("res://assets/characters/diner_cast/office.png"),
]
const WALK := [&"walk_down", &"walk_right", &"walk_left", &"walk_up"]

static var frames_by_texture: Dictionary = {}

static func atlas_for(customer: int) -> Texture2D:
	return ATLASES[(customer - 1) % ATLASES.size()]

static func cell_rect(index: int) -> Rect2:
	return Rect2(Vector2(index % 7, index / 7) * Vector2(CELL), Vector2(CELL))

static func animations(atlas: Texture2D) -> SpriteFrames:
	if frames_by_texture.has(atlas):
		return frames_by_texture[atlas]
	var result := SpriteFrames.new()
	for direction in WALK.size():
		var name: StringName = WALK[direction]
		result.add_animation(name)
		result.set_animation_speed(name, 9.0)
		for footfall in 4:
			result.add_frame(name, _frame(atlas, direction * 4 + footfall))
	for pair in [[&"idle", 1], [&"happy", 26], [&"angry", 27]]:
		result.add_animation(pair[0])
		result.add_frame(pair[0], _frame(atlas, pair[1]))
	frames_by_texture[atlas] = result
	return result

static func _frame(atlas: Texture2D, index: int) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = atlas
	texture.region = cell_rect(index)
	return texture
