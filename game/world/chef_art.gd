extends RefCounted

const BASE = preload("res://assets/characters/new_chef.tres")
const SHEET = preload("res://assets/characters/new_chef.png")

# The face overlay indexes the same atlas regions as the body.
static func frames(skin: Dictionary) -> SpriteFrames:
	if skin.is_empty() or not ResourceLoader.exists(skin.animations, "SpriteFrames"):
		return null
	if not ResourceLoader.exists(skin.sprite, "Texture2D"):
		return null
	var art := load(skin.animations) as SpriteFrames
	var sheet := load(skin.sprite) as Texture2D
	if not art or not sheet or sheet.get_size() != SHEET.get_size():
		return null
	if art == BASE and sheet == SHEET:
		return BASE
	for animation in BASE.get_animation_names():
		if not art.has_animation(animation) or art.get_frame_count(animation) != BASE.get_frame_count(animation):
			return null
		for i in BASE.get_frame_count(animation):
			var frame := art.get_frame_texture(animation, i) as AtlasTexture
			var reference := BASE.get_frame_texture(animation, i) as AtlasTexture
			if not frame or frame.atlas != sheet or frame.region != reference.region:
				return null
	return art


static func apply(sprite: AnimatedSprite2D, skin: Dictionary) -> void:
	var art := frames(skin)
	sprite.sprite_frames = art if art else BASE
	sprite.modulate = skin.tint if art else Color.WHITE
