extends Node

const SOUNDS := {
	"tap": "res://assets/audio/tap.wav",
	"ticket": "res://assets/audio/ticket.wav",
	"success": "res://assets/audio/success.wav",
	"error": "res://assets/audio/error.wav",
	"fry": "res://assets/audio/fry.wav",
}
const MUSIC_DIR := "res://assets/audio/music/"
const OPENING := "res://assets/title/after_hours.wav"
const SHIFT_TRACKS := ["cozy_diner", "pizza_bistro", "chicken_rush", "fryer_frenzy",
	"dinner_crowd", "final_shift"]
const RUSH_FADE := 0.75
const EFFECT_DIR := "res://assets/audio/effects/"
const SFX_POOL_SIZE := 6
const PITCH_JITTER := 0.035
const JITTER_CUES := ["tap", "topping_tap", "tile_slide"]

var clips: Dictionary = {}
var stream: AudioStream
var pitch_scale := 1.0
var music_bus_idx := -1
var effects_bus_idx := -1
var music_players: Array[AudioStreamPlayer] = []
var sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_play_seq: Array[int] = []
var _sfx_counter := 0
var bell: AudioStreamPlayer
var countdown_warning: AudioStreamPlayer
var customer_voice_player: AudioStreamPlayer
var _reaction_cursor := [0, 0]

const REACTION_LINES := [
	[
		["customer_unserved.wav", "Ugh, this\nplace stinks!"],
		["customer_unserved_02.wav", "I waited\nso long!"],
		["customer_unserved_03.wav", "I am going\nsomewhere else."],
		["customer_unserved_04.wav", "Well, that was\ndisappointing."],
		["customer_unserved_05.wav", "Come on,\nI am hungry!"],
	],
	[
		["customer_happy.wav", "The food is\ngood here!"],
		["customer_happy_02.wav", "Hey, that\nwas great!"],
		["customer_happy_03.wav", "I will\nbe back!"],
		["customer_happy_04.wav", "Oh, that hit\nthe spot."],
		["customer_happy_05.wav", "Wow, thank you!"],
	],
]
var music_fade: Tween
var active_player := 0
var music_key := ""


func _ready() -> void:
	for key in SOUNDS:
		clips[key] = load(SOUNDS[key])
	_ensure_music_bus()
	effects_bus_idx = _ensure_bus(&"Effects")
	apply_volumes()
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = &"Music"
		add_child(player)
		music_players.append(player)
	bell = AudioStreamPlayer.new()
	bell.bus = &"Effects"
	bell.stream = load(MUSIC_DIR + "rush_bell.wav")
	add_child(bell)
	countdown_warning = AudioStreamPlayer.new()
	countdown_warning.bus = &"Effects"
	countdown_warning.stream = preload("res://assets/audio/effects/last_seconds.wav")
	countdown_warning.volume_db = -6.0
	add_child(countdown_warning)
	Session.final_seconds_beat.connect(_play_countdown_pair)
	customer_voice_player = AudioStreamPlayer.new()
	customer_voice_player.bus = &"Effects"
	customer_voice_player.volume_db = -7.0
	add_child(customer_voice_player)
	for i in SFX_POOL_SIZE:
		var sfx := AudioStreamPlayer.new()
		sfx.bus = &"Effects"
		add_child(sfx)
		sfx_pool.append(sfx)
		_sfx_play_seq.append(0)


func _play_countdown_pair(phase: float) -> void:
	if Session.sound_on and phase < countdown_warning.stream.get_length() and not countdown_warning.playing:
		countdown_warning.play(phase)


func play_title_music() -> void:
	if music_key == OPENING and music_players[active_player].playing:
		return
	_play_music("title.wav")


func play_opening_music() -> void:
	_play_music(OPENING)


func play_shift_music(day: int) -> void:
	stop_music()
	_play_music(SHIFT_TRACKS[day] + ".wav")


func start_rush(day: int) -> void:
	if Session.sound_on:
		bell.play()
	var file := "Pixelland.mp3" if day == 5 else "Hyperfun.mp3"
	_crossfade_music(file)


func end_rush(day: int) -> void:
	var file: String = String(SHIFT_TRACKS[clampi(day, 0, SHIFT_TRACKS.size() - 1)]) + ".wav"
	_crossfade_music(file)


func _crossfade_music(file: String) -> void:
	var incoming_stream := _music_stream(file)
	if incoming_stream == null:
		return
	if music_fade:
		music_fade.kill()
		music_fade = null
	var outgoing := music_players[active_player]
	active_player = 1 - active_player
	var incoming := music_players[active_player]
	incoming.stream = incoming_stream
	incoming.volume_linear = 0.0
	incoming.play()
	music_key = file
	music_fade = create_tween().set_parallel()
	music_fade.tween_method(_fade_music.bind(outgoing, incoming), 0.0, 1.0, RUSH_FADE)
	music_fade.chain().tween_callback(outgoing.stop)


func _fade_music(progress: float, outgoing: AudioStreamPlayer, incoming: AudioStreamPlayer) -> void:
	outgoing.volume_linear = cos(progress * PI / 2.0)
	incoming.volume_linear = sin(progress * PI / 2.0)


func _play_music(file: String) -> void:
	if music_key == file and music_players[active_player].playing:
		return
	stop_music()
	var recording := _music_stream(file)
	if recording:
		music_players[0].stream = recording
		music_players[0].play()
		music_key = file


func _music_stream(file: String) -> AudioStream:
	var path := file if file.begins_with("res://") else MUSIC_DIR + file
	if not ResourceLoader.exists(path):
		push_warning("Missing music: " + path)
		return null
	var recording := load(path) as AudioStream
	if recording is AudioStreamWAV:
		recording.loop_mode = AudioStreamWAV.LOOP_FORWARD
		recording.loop_begin = 0
		recording.loop_end = roundi(recording.get_length() * recording.mix_rate)
	elif recording is AudioStreamMP3:
		recording.loop = true
	return recording


func stop_music() -> void:
	if music_fade:
		music_fade.kill()
		music_fade = null
	for player in music_players:
		player.stop()
		player.volume_linear = 1.0
	if bell:
		bell.stop()
	if countdown_warning:
		countdown_warning.stop()
	active_player = 0
	music_key = ""


func _ensure_music_bus() -> void:
	music_bus_idx = _ensure_bus(&"Music")


func _ensure_bus(bus_name: StringName) -> int:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")
	return idx


func apply_volumes() -> void:
	set_master_volume(Session.master_volume)
	set_music_volume(Session.music_volume)
	set_effects_volume(Session.effects_volume)


func set_effects_volume(pct: float) -> void:
	Session.effects_volume = clampf(pct, 0.0, 100.0)
	if effects_bus_idx < 0:
		return
	AudioServer.set_bus_mute(effects_bus_idx, not Session.sound_on or Session.effects_volume <= 0.0)
	if Session.effects_volume > 0.0:
		AudioServer.set_bus_volume_db(effects_bus_idx, linear_to_db(Session.effects_volume / 100.0))


func set_effects_enabled(enabled: bool) -> void:
	Session.sound_on = enabled
	set_effects_volume(Session.effects_volume)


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


func cue(which: String, pitch := 1.0) -> void:
	if not Session.sound_on:
		return
	if not clips.has(which):
		var path := EFFECT_DIR + which + ".wav"
		if not ResourceLoader.exists(path):
			return
		clips[which] = load(path)
	var final_pitch := pitch
	if is_equal_approx(pitch, 1.0) and which in JITTER_CUES:
		final_pitch = randf_range(1.0 - PITCH_JITTER, 1.0 + PITCH_JITTER)
	stream = clips[which]
	pitch_scale = final_pitch
	if sfx_pool.is_empty():
		return
	var target_idx := 0
	var oldest_seq := _sfx_play_seq[0]
	for i in sfx_pool.size():
		if not sfx_pool[i].playing:
			target_idx = i
			break
		if _sfx_play_seq[i] < oldest_seq:
			oldest_seq = _sfx_play_seq[i]
			target_idx = i
	_sfx_counter += 1
	_sfx_play_seq[target_idx] = _sfx_counter
	var target := sfx_pool[target_idx]
	target.stream = clips[which]
	target.pitch_scale = final_pitch
	target.play()


func stop() -> void:
	for player in sfx_pool:
		player.stop()
	if customer_voice_player:
		customer_voice_player.stop()


func _exit_tree() -> void:
	stop()
	stop_music()


func customer_voice(happy: bool) -> String:
	var group := int(happy)
	var lines: Array = REACTION_LINES[group]
	var index: int = _reaction_cursor[group]
	_reaction_cursor[group] = (index + 1) % lines.size()
	var line: Array = lines[index]
	if Session.sound_on and not customer_voice_player.playing:
		customer_voice_player.stream = load(EFFECT_DIR + line[0])
		customer_voice_player.play()
	return line[1]


func station_ambience(owner: Node, which: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = &"Effects"
	var path: String = SOUNDS.get(which, EFFECT_DIR + which + ".wav")
	var clip := (load(path) as AudioStreamWAV).duplicate() as AudioStreamWAV
	clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
	clip.loop_end = roundi(clip.get_length() * clip.mix_rate)
	player.stream = clip
	player.volume_db = -17.0
	owner.add_child(player)
	return player
