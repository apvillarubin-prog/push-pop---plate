extends AudioStreamPlayer

const SOUNDS := {
	"tap": "res://assets/audio/tap.wav",
	"ticket": "res://assets/audio/ticket.wav",
	"success": "res://assets/audio/success.wav",
	"error": "res://assets/audio/error.wav",
	"fry": "res://assets/audio/fry.wav",
}

var clips: Dictionary = {}
var music_bus_idx := -1


func _ready() -> void:
	for key in SOUNDS:
		clips[key] = load(SOUNDS[key])
	_ensure_music_bus()
	apply_volumes()


func _ensure_music_bus() -> void:
	music_bus_idx = AudioServer.get_bus_index("Music")
	if music_bus_idx < 0:
		AudioServer.add_bus()
		music_bus_idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(music_bus_idx, "Music")
		AudioServer.set_bus_send(music_bus_idx, "Master")


func apply_volumes() -> void:
	set_master_volume(Session.master_volume)
	set_music_volume(Session.music_volume)


func set_master_volume(pct: float) -> void:
	Session.master_volume = clampf(pct, 0.0, 100.0)
	var idx := AudioServer.get_bus_index("Master")
	if idx < 0:
		return
	if Session.master_volume <= 0.0:
		AudioServer.set_bus_mute(idx, true)
	else:
		AudioServer.set_bus_mute(idx, false)
		AudioServer.set_bus_volume_db(idx, linear_to_db(Session.master_volume / 100.0))


func set_music_volume(pct: float) -> void:
	Session.music_volume = clampf(pct, 0.0, 100.0)
	_ensure_music_bus()
	if music_bus_idx < 0:
		return
	if Session.music_volume <= 0.0:
		AudioServer.set_bus_mute(music_bus_idx, true)
	else:
		AudioServer.set_bus_mute(music_bus_idx, false)
		AudioServer.set_bus_volume_db(music_bus_idx, linear_to_db(Session.music_volume / 100.0))


func cue(which: String) -> void:
	if Session.sound_on and clips.has(which):
		stream = clips[which]
		play()
