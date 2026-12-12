extends Node

const HIT := [preload("res://assets/audio/effects/logo_drop.wav"),
	preload("res://assets/audio/effects/logo_pop.wav"),preload("res://assets/audio/effects/logo_plate.wav")]
const SWEEP := preload("res://assets/title/sweep.wav")
const SNAP := preload("res://assets/title/snap.wav")
const KITCHEN := preload("res://assets/title/kitchen.wav")
const BELL := preload("res://assets/audio/music/rush_bell.wav")
var ambience: AudioStreamPlayer


func _ready() -> void:
	var room := KITCHEN.duplicate() as AudioStreamWAV
	room.loop_mode = AudioStreamWAV.LOOP_FORWARD
	room.loop_end = roundi(room.get_length()*room.mix_rate)
	ambience = _play(room,-20.0)
	_play(preload("res://assets/audio/effects/oven_door.wav"),-16.0)


func _play(clip: AudioStream, db: float, pitch := 1.0) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = &"Effects"
	player.stream = clip
	player.volume_db = db
	player.pitch_scale = pitch
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	return player


func start_music() -> void:
	Audio.play_opening_music()


func snap() -> void:
	_play(SNAP,-3.0)


func pause_audio(paused: bool) -> void:
	for player in get_children():
		player.stream_paused = paused
	if Audio.music_key == Audio.OPENING:
		Audio.music_players[Audio.active_player].stream_paused = paused


func cue_intro(before: float, now: float) -> void:
	if before < 1.0 and now >= 1.0:
		start_music()
	if before < 2.88 and now >= 2.88:
		_play(SWEEP,-7.0,1.35)
	for i in 3:
		var beat := 3.5 + i*.5
		if before < beat and now >= beat:
			_play(HIT[i],-4.0)


func cue_exit(before: float, now: float) -> void:
	if before < .17 and now >= .17:
		_play(BELL,-5.0,1.12)
	if before < .49 and now >= .49:
		_play(SWEEP,0.0)
	ambience.volume_linear = .1*(1.0-smoothstep(0,.9,now))
